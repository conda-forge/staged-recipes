# SPDX-FileCopyrightText: 2026 Jan Kleinert <jan.kleinert@dlr.de>
#
# SPDX-License-Identifier: MPL-2.0

# The libgrunk package's own test: a native plugin and a host program, built against
# the installed package the way a plugin project would. The plugin is installed into
# the test environment with its manifest, and the host loads it by name.
cmake_minimum_required(VERSION 3.20)
project(grunk_conda_consumer CXX)
set(CMAKE_CXX_STANDARD 17)

find_package(grunk REQUIRED)

add_library(conda_probe SHARED plugin.cpp)
target_link_libraries(conda_probe PRIVATE grunk::grunk)
install(TARGETS conda_probe LIBRARY DESTINATION ${CMAKE_INSTALL_LIBDIR} RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR})
grunk_add_plugin_manifest(conda_probe VERSION 1.0.0 TARGET conda_probe)

add_executable(load_probe host.cpp)
target_link_libraries(load_probe PRIVATE grunk::grunk)
