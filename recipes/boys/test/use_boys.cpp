// Compares F_0(x) with sqrt(pi / x) / 2 * erf(sqrt(x)), and F_n(0) with 1 / (2n + 1).
#include <boys/boys.hpp>
#include <cmath>
#include <cstdio>

int main() {
    const double pi = std::acos(-1.0);
    int wrong = 0;

    for (const double x : {0.5, 1.5, 10.0, 40.0, 200.0})
    {
        double f[5];
        boys::AllOrders<4>(x, f);
        const double exact = 0.5 * std::sqrt(pi / x) * std::erf(std::sqrt(x));
        wrong += std::fabs(f[0] / exact - 1.0) > 5e-14;
    }

    double f[33];
    boys::AllOrders<32>(0.0, f);

    for (int n = 0; n <= 32; ++n)
    {
        wrong += std::fabs(f[n] * (2 * n + 1) - 1.0) > 5e-14;
    }

    std::printf("%d wrong values\n", wrong);
    return wrong;
}
