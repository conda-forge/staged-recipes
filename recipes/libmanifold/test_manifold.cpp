#include <cmath>
#include <manifold/cross_section.h>
#include <manifold/manifold.h>

int main() {
  using namespace manifold;
  const Manifold a = Manifold::Cube({2, 2, 2});
  const Manifold b = Manifold::Cube({1, 1, 1});
  if (std::abs((a - b).Volume() - 7.0) > 1e-9) return 1;
  return std::abs(CrossSection::Square({2, 3}).Area() - 6.0) > 1e-9;
}
