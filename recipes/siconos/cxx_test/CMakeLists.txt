# SPDX-FileCopyrightText: INRIA
#
# SPDX-License-Identifier: Apache-2.0
#
# find_package(siconos) from an installed conda package (test of recipe.yaml).
cmake_minimum_required(VERSION 3.19)
project(consumer CXX)
find_package(siconos REQUIRED)
message(STATUS "nlohmann_json found in ${nlohmann_json_DIR}")
add_executable(consumer main.cpp)
target_link_libraries(consumer PRIVATE Siconos::kernel)
