"""Smoke test: parse a two-link URDF (tinyxml2), build the bot, bake its SDF colliders
(tinyobjloader mesh), and simulate a pendulum swinging under gravity.
"""
import math
import os
import pathlib
import tempfile

import numpy as np

import superdex.physics as sdp
import superdex.robotics as sdr

expect_fp64 = os.environ.get("SUPERDEX_PRECISION", "fp32").lower() in ("fp64", "double")
assert sdp.uses_double_precision() == expect_fp64

CUBE_OBJ = """\
v -0.05 -0.05 -0.05
v 0.05 -0.05 -0.05
v 0.05 0.05 -0.05
v -0.05 0.05 -0.05
v -0.05 -0.05 0.05
v 0.05 -0.05 0.05
v 0.05 0.05 0.05
v -0.05 0.05 0.05
f 1 3 2
f 1 4 3
f 5 6 7
f 5 7 8
f 1 5 8
f 1 8 4
f 2 3 7
f 2 7 6
f 1 2 6
f 1 6 5
f 4 8 7
f 4 7 3
"""

URDF = """\
<?xml version="1.0"?>
<robot name="pendulum">
  <link name="base">
    <inertial><mass value="1.0"/>
      <inertia ixx="0.002" iyy="0.002" izz="0.002" ixy="0" ixz="0" iyz="0"/></inertial>
    <collision><geometry><mesh filename="cube.obj"/></geometry></collision>
  </link>
  <link name="arm">
    <inertial><origin xyz="0 0.25 0"/><mass value="0.5"/>
      <inertia ixx="0.01" iyy="0.001" izz="0.01" ixy="0" ixz="0" iyz="0"/></inertial>
    <collision><origin xyz="0 0.25 0"/><geometry><mesh filename="cube.obj"/></geometry></collision>
  </link>
  <joint name="hinge" type="revolute">
    <origin xyz="0 0 1.0"/>
    <parent link="base"/><child link="arm"/><axis xyz="1 0 0"/>
    <limit lower="-3.1" upper="3.1" effort="100" velocity="100"/>
  </joint>
</robot>
"""

with tempfile.TemporaryDirectory() as tmp:
    tmp = pathlib.Path(tmp)
    (tmp / "cube.obj").write_text(CUBE_OBJ)
    (tmp / "pendulum.urdf").write_text(URDF)

    sdp.initialize(num_worker_threads=0)
    scene = sdp.create_scene("conda-robotics-smoke")
    scene.set_gravity([0, 0, -9.81])  # SuperDex Robotics is Z-up.

    prefab = sdr.load_bot_prefab_from_urdf_file(str(tmp / "pendulum.urdf"))
    link_names = [link.name for link in prefab.links]
    print("links:", link_names, "joints:", len(prefab.joints))
    assert any(name.endswith("arm") for name in link_names), link_names
    assert len(prefab.joints) >= 2, "expected the free world joint plus the hinge"
    prefab.joints[0].type = sdp.ArticulatedJointType.HARD  # weld the base to the world

    context = sdr.create_context()
    bot = sdr.create_bot(scene, prefab, context)
    actor = bot.get_articulated_actor()

    real = np.float64 if expect_fp64 else np.float32
    num_dofs = actor.get_num_dofs()
    assert num_dofs >= 1, num_dofs
    pose0 = np.zeros(num_dofs, dtype=real)
    actor.get_articulated_pose(pose0)
    for _ in range(60):
        scene.step(1.0 / 120.0)
    pose1 = np.zeros(num_dofs, dtype=real)
    actor.get_articulated_pose(pose1)
    print("articulated pose before:", np.round(pose0, 4))
    print("articulated pose after: ", np.round(pose1, 4))
    assert np.all(np.isfinite(pose1))
    # The arm starts horizontal (+Y) and must swing down about the X hinge.
    assert np.max(np.abs(pose1 - pose0)) > math.radians(5), "pendulum did not swing"

    sdp.destroy_scene(scene)
    sdp.shutdown()
print("robotics smoke OK", "fp64" if expect_fp64 else "fp32")
