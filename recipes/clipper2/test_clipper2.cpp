#include <clipper2/clipper.h>

int main() {
  using namespace Clipper2Lib;
  const Paths64 a{MakePath({0, 0, 10, 0, 10, 10, 0, 10})};
  const Paths64 b{MakePath({5, 5, 15, 5, 15, 15, 5, 15})};
  return Area(Intersect(a, b, FillRule::NonZero)) == 25.0 ? 0 : 1;
}
