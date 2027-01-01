cmake_minimum_required(VERSION 3.20)
project(rgsaddle_abi_smoke LANGUAGES C)

if(NOT DEFINED EXPECTED_VERSION OR EXPECTED_VERSION STREQUAL "")
  message(FATAL_ERROR "EXPECTED_VERSION is required")
endif()

find_package(PkgConfig REQUIRED)
pkg_check_modules(RGSADDLE REQUIRED IMPORTED_TARGET "rgsaddle=${EXPECTED_VERSION}")

add_executable(abi_smoke abi_smoke.c)
target_link_libraries(abi_smoke PRIVATE PkgConfig::RGSADDLE)
