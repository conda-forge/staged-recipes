# Renders a small scene with Cycles on the CPU. Runs both inside `blender --python` and as a
# plain `python` script that imports the `bpy` module.
import json
import os
import subprocess
import tempfile
from pathlib import Path

import bpy
import _cycles

bpy.ops.wm.read_factory_settings(use_empty=False)
scene = bpy.context.scene

cube = bpy.context.object
subdivision = cube.modifiers.new("Subdivision", "SUBSURF")
subdivision.levels = subdivision.render_levels = 1
surface = cube.evaluated_get(bpy.context.evaluated_depsgraph_get()).data
assert len(surface.polygons) == 24, len(surface.polygons)

# The default font is decoded from Blender's bundled font file; an empty text mesh means
# FreeType could not read it.
bpy.ops.object.text_add(location=(0.0, -1.5, 1.2))
text = bpy.context.object
text.data.body = "conda"
mesh = text.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
assert len(mesh.vertices) > 0, "the default font produced no geometry"
print("text vertices:", len(mesh.vertices))

scene.render.engine = "CYCLES"
assert _cycles.with_embree
assert _cycles.with_path_guiding
scene.cycles.device = "CPU"
scene.cycles.use_guiding = True
scene.cycles.guiding_training_samples = 2
scene.cycles.use_denoising = True
scene.cycles.denoiser = "OPENIMAGEDENOISE"
scene.cycles.samples = 4
scene.render.resolution_x = 64
scene.render.resolution_y = 48
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = "PNG"

with tempfile.TemporaryDirectory() as tmp:
    scene.render.filepath = os.path.join(tmp, "render.png")
    bpy.ops.render.render(write_still=True)
    image = bpy.data.images.load(scene.render.filepath)
    assert tuple(image.size) == (64, 48), tuple(image.size)
    pixels = image.pixels[:]
    # The default cube is lit grey against the world background, so a correct render
    # has many distinct values; an all-black or all-equal image would mean nothing rendered.
    distinct = len({round(value, 3) for value in pixels[0::4]})
    assert distinct > 10, f"only {distinct} distinct red values in the render"
    print("rendered", tuple(image.size), "distinct red values:", distinct)

    scene.view_layers[0].use_pass_z = True
    scene.render.image_settings.file_format = "OPEN_EXR_MULTILAYER"
    scene.render.filepath = os.path.join(tmp, "render.exr")
    bpy.ops.render.render(write_still=True)
    header = subprocess.check_output(["exrheader", scene.render.filepath], text=True)
    assert "ViewLayer.Combined.R" in header, header
    assert "ViewLayer.Depth.Z" in header, header

    scene.frame_end = 3
    scene.render.image_settings.file_format = "FFMPEG"
    scene.render.ffmpeg.format = "MPEG4"
    scene.render.ffmpeg.codec = "MPEG4"
    scene.render.filepath = os.path.join(tmp, "movie")
    bpy.ops.render.render(animation=True)
    (movie,) = Path(tmp).glob("*.mp4")
    result = subprocess.check_output([
        "ffprobe", "-v", "error", "-count_frames", "-show_entries",
        "stream=codec_name,width,height,nb_read_frames", "-of", "json", movie,
    ])
    (stream,) = json.loads(result)["streams"]
    assert stream == {"codec_name": "mpeg4", "width": 64, "height": 48, "nb_read_frames": "3"}, stream

    # Only the density grid emits light. An empty grid or a missing volume kernel stays black.
    text.hide_render = cube.hide_render = True
    scene.world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0
    bpy.ops.object.volume_add()
    volume = bpy.context.object
    modifier = volume.modifiers.new("Density", "MESH_TO_VOLUME")
    modifier.object = cube
    modifier.voxel_amount = 32
    material = bpy.data.materials.new("Fog")
    material.use_nodes = True
    volume.data.materials.append(material)
    nodes = material.node_tree.nodes
    density = nodes.new("ShaderNodeVolumeInfo")
    fog = nodes.new("ShaderNodeVolumePrincipled")
    fog.inputs["Emission Color"].default_value = (1, 0, 0, 1)
    links = material.node_tree.links
    links.new(density.outputs["Density"], fog.inputs["Emission Strength"])
    links.new(fog.outputs["Volume"], nodes["Material Output"].inputs["Volume"])
    scene.render.image_settings.file_format = "OPEN_EXR"
    scene.render.filepath = os.path.join(tmp, "fog.exr")
    bpy.ops.render.render(write_still=True)
    pixels = bpy.data.images.load(scene.render.filepath).pixels[:]
    assert max(pixels[0::4]) > max(pixels[1::4]) + 0.1, "missing red volume emission"

    volume.hide_render = True
    cube.hide_render = False
    scene.cycles.shading_system = True
    source = bpy.data.texts.new("green.osl")
    source.write("shader green(output closure color result = 0) { result = color(0,1,0) * emission(); }")
    tree = cube.active_material.node_tree
    script = tree.nodes.new("ShaderNodeScript")
    script.script = source
    tree.links.new(script.outputs["result"], tree.nodes["Material Output"].inputs["Surface"])
    scene.render.filepath = os.path.join(tmp, "shader.exr")
    bpy.ops.render.render(write_still=True)
    image = bpy.data.images.load(scene.render.filepath)
    width, height = image.size
    center = 4 * ((height // 2) * width + width // 2)
    red, green, blue = image.pixels[center:center + 3]
    assert green > 0.9 and max(red, blue) < 0.1, (red, green, blue)
