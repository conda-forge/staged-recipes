# SPDX-FileCopyrightText: INRIA
#
# SPDX-License-Identifier: Apache-2.0
#
# Smoke test: one 3D frictional contact, M = I, solved with NSGS.
import numpy as np
import siconos.numerics as sn

M = np.eye(3, order="F")
q = np.array([-1.0, 0.2, 0.0])
mu = np.array([0.5])
problem = sn.FrictionContactProblem(3, 1, M, q, mu)
r = np.zeros(3)
u = np.zeros(3)
options = sn.SolverOptions(sn.solver_ids.SICONOS_FRICTION_3D_NSGS)
info = problem.solve(r, u, options)
assert info == 0, info
# Sticking contact: r = (1, -0.2, 0), u = 0.
assert np.allclose(u, M @ r + q, atol=1e-10)
assert np.allclose(r, [1.0, -0.2, 0.0], atol=1e-8), r
assert np.allclose(u, 0.0, atol=1e-8), u
print("fc3d ok: r =", r)
