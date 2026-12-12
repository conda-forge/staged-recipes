import numpy as np
import sparsediffpy as sd


def check(expr, value, grad, hess):
    prob = sd.Problem(expr)
    np.testing.assert_allclose(prob.objective(), value)
    np.testing.assert_allclose(prob.gradient(), grad)
    np.testing.assert_allclose(prob.hessian(obj_factor=1.0, lagrange=[]).toarray(), hess)


u = np.array([1.0, -2.0, 0.5])

scope = sd.Scope()
x = scope.Variable(u.size, 1)
scope.set_values(u)
exp_u = np.exp(u)
check(sd.sum(sd.exp(x)), exp_u.sum(), exp_u, np.diag(exp_u))

# A dense NumPy matrix exercises the linked CBLAS implementation.
P = np.array([[2.0, 1.0, 0.0], [1.0, 3.0, 0.0], [0.0, 0.0, 4.0]])
check(sd.quad_form(x, P), u @ P @ u, 2 * P @ u, 2 * P)

print("sparsediffpy smoke test passed")
