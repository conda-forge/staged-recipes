"""Reduce a small 1D diffusion model and compare it with the full model."""
import numpy as np
from skfem import Basis, BilinearForm, ElementLineP1, LinearForm, MeshLine, asm, condense, solve
from skfem.helpers import dot, grad
from skrom.rom.rom_utils import latin_hypercube_train_test_split, reconstruct_solution
from skrom.utils.reduced_basis import svd_mode_selector

basis = Basis(MeshLine(np.linspace(0.0, 1.0, 201)), ElementLineP1())
fixed = basis.get_dofs()
free = basis.complement_dofs(fixed)
stiffness = BilinearForm(lambda u, v, w: (1.0 + w["mu"] * w.x[0]) * dot(grad(u), grad(v)))
load = asm(LinearForm(lambda v, w: v), basis)


def full(mu):
    return solve(*condense(asm(stiffness, basis, mu=mu), load, D=fixed))


snapshots = np.asarray([full(mu)[free] for mu in np.linspace(0.0, 10.0, 10)])
mean = snapshots.mean(axis=0)
n, modes = svd_mode_selector(snapshots - mean, tolerance=1.0e-6)
V = modes[:, :n]
A = asm(stiffness, basis, mu=4.0)[free][:, free]
rom = reconstruct_solution(np.linalg.solve(V.T @ A @ V, V.T @ (load[free] - A @ mean)), V, mean)
error = np.linalg.norm(rom - full(4.0)[free]) / np.linalg.norm(rom)
print("modes", n, "relative error", error)
assert n < 10 and error < 1.0e-6

train, test = latin_hypercube_train_test_split(20, 0.8)
assert train.sum() == 16 and test.sum() == 4 and not (train & test).any()
