# Renders a small scene with Cycles on the CPU. Runs both inside `blender --python` and as a
# plain `python` script that imports the `bpy` module.
import os
import tempfile

import bpy

bpy.ops.wm.read_factory_settings(use_empty=False)
scene = bpy.context.scene

# The default font is decoded from Blender's bundled font file; an empty text mesh means
# FreeType could not read it.
bpy.ops.object.text_add(location=(0.0, -1.5, 1.2))
text = bpy.context.object
text.data.body = "conda"
mesh = text.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
assert len(mesh.vertices) > 0, "the default font produced no geometry"
print("text vertices:", len(mesh.vertices))

scene.render.engine = "CYCLES"
scene.cycles.device = "CPU"
scene.cycles.use_denoising = False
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
