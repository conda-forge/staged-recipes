"""Smoke test: drop a cube onto a plane and check it falls, lands and stays above the plane.

Runs the real native solver for both precisions (SUPERDEX_PRECISION=fp64 selects the FP64
payload from superdex-physics-fp64).
"""
import os

import numpy as np

import superdex.physics as sdp

expect_fp64 = os.environ.get("SUPERDEX_PRECISION", "fp32").lower() in ("fp64", "double")
assert sdp.uses_double_precision() == expect_fp64, (sdp.uses_double_precision(), expect_fp64)


def cube_shape(size):
    h = size / 2.0
    coordinates = np.array(
        [[-h, -h, -h], [h, -h, -h], [h, h, -h], [-h, h, -h],
         [-h, -h, h], [h, -h, h], [h, h, h], [-h, h, h]],
        dtype=np.float32,
    ).flatten()
    connectivity = np.array(
        [[0, 2, 1], [0, 3, 2], [4, 5, 6], [4, 6, 7], [0, 4, 7], [0, 7, 3],
         [1, 2, 6], [1, 6, 5], [0, 1, 5], [0, 5, 4], [3, 7, 6], [3, 6, 2]],
        dtype=np.uint32,
    ).flatten()
    return sdp.create_tri_mesh_shape(coordinates=coordinates, connectivity=connectivity)


def height(actor):
    return float(actor.get_center_of_mass_transform().translation[1])


sdp.initialize(num_worker_threads=0)
scene = sdp.create_scene("conda-smoke")
scene.set_gravity([0, -9.8, 0])
ground = scene.create_rigid_actor(
    name="ground", shape=sdp.create_plane_shape(normal=[0, 1, 0], distance=0.0), is_static=True
)
cube = scene.create_rigid_actor(
    name="cube",
    shape=cube_shape(0.2),
    is_static=False,
    density=1000.0,
    world_from_local=sdp.TransformRT(translation=[0.0, 1.0, 0.0]),
    collider_type=sdp.ColliderType.BOX,
)

y0 = height(cube)
for _ in range(10):
    scene.step(1.0 / 60.0)
y_falling = height(cube)
for _ in range(290):
    scene.step(1.0 / 60.0)
y_rest = height(cube)
print(f"cube height: start={y0:.4f} after10steps={y_falling:.4f} after5s={y_rest:.4f}")

assert abs(y0 - 1.0) < 1e-6, y0
# Free fall for 1/6 s: 0.136 m analytically, 0.150 m with semi-implicit Euler.
assert 0.80 < y_falling < 0.89, f"unexpected free-fall height {y_falling}"
# Resting on the plane: centre about half the edge (0.1) above y=0, never below it.
assert 0.05 < y_rest < 0.2, f"cube did not come to rest on the plane (y={y_rest})"

scene.destroy_actor(cube)
scene.destroy_actor(ground)
sdp.destroy_scene(scene)
sdp.shutdown()
print("physics smoke OK", "fp64" if expect_fp64 else "fp32")
