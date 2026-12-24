// SPDX-FileCopyrightText: INRIA
//
// SPDX-License-Identifier: Apache-2.0
//
// Reads a vector from json through the public header io.hpp (nlohmann_json).
#include <iostream>

#include "SiconosVector.hpp"
#include "io.hpp"
int main() {
  nlohmann::json j = {1.0, 2.0, 3.0};
  siconos::algebra::SiconosVector v = siconos::algebra::io::readVectorFromJson(j);
  std::cout << "size " << v.size() << " v(2) " << v(2) << std::endl;
  return (v.size() == 3 && v(2) == 3.0) ? 0 : 1;
}
