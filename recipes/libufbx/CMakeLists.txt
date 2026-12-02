cmake_minimum_required(VERSION 3.18)

# Upstream ships only ufbx.c and ufbx.h, so this recipe provides the build.
# The version comes from ufbx.h, so a version bump needs no change here.
file(STRINGS "${CMAKE_CURRENT_SOURCE_DIR}/ufbx.h" ufbx_version_line
  REGEX "^#define UFBX_HEADER_VERSION ufbx_pack_version\\(")
if(NOT ufbx_version_line MATCHES "\\(([0-9]+), *([0-9]+), *([0-9]+)\\)")
  message(FATAL_ERROR "Cannot read UFBX_HEADER_VERSION from ufbx.h")
endif()
project(ufbx
  VERSION ${CMAKE_MATCH_1}.${CMAKE_MATCH_2}.${CMAKE_MATCH_3}
  LANGUAGES C)

include(GNUInstallDirs)
include(CMakePackageConfigHelpers)

add_library(ufbx ufbx.c)
target_include_directories(ufbx PUBLIC
  "$<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}>"
  "$<INSTALL_INTERFACE:${CMAKE_INSTALL_INCLUDEDIR}>")

# Patch releases keep the ABI, while 0.y releases can break it:
# https://github.com/ufbx/ufbx/blob/v0.23.1/README.md#versioning
set_target_properties(ufbx PROPERTIES
  VERSION ${PROJECT_VERSION}
  SOVERSION ${PROJECT_VERSION_MAJOR}.${PROJECT_VERSION_MINOR})

if(UNIX AND NOT APPLE)
  target_link_libraries(ufbx PRIVATE m)
endif()

if(WIN32 AND BUILD_SHARED_LIBS)
  # ufbx.h leaves the linkage of its API to the user (ufbx_abi for functions,
  # ufbx_abi_data for data such as ufbx_identity_matrix). Export both from the
  # DLL, and import both in code that links ufbx::ufbx: data symbols are only
  # reachable through __declspec(dllimport).
  target_compile_definitions(ufbx
    PRIVATE
      "ufbx_abi=__declspec(dllexport)"
      "ufbx_abi_data=extern __declspec(dllexport)"
    INTERFACE
      "ufbx_abi=__declspec(dllimport)"
      "ufbx_abi_data=extern __declspec(dllimport)")
endif()

install(TARGETS ufbx EXPORT ufbxTargets)
install(FILES ufbx.h DESTINATION ${CMAKE_INSTALL_INCLUDEDIR})

set(ufbx_cmake_dir ${CMAKE_INSTALL_LIBDIR}/cmake/ufbx)
install(EXPORT ufbxTargets
  NAMESPACE ufbx::
  FILE ufbxConfig.cmake
  DESTINATION ${ufbx_cmake_dir})
write_basic_package_version_file(
  "${CMAKE_CURRENT_BINARY_DIR}/ufbxConfigVersion.cmake"
  COMPATIBILITY SameMinorVersion)
install(FILES "${CMAKE_CURRENT_BINARY_DIR}/ufbxConfigVersion.cmake"
  DESTINATION ${ufbx_cmake_dir})

# No pkg-config file on Windows: consumers there also need the dllimport
# definitions above, which the CMake package provides.
if(NOT WIN32)
  file(CONFIGURE OUTPUT ufbx.pc CONTENT [=[
prefix=@CMAKE_INSTALL_PREFIX@
libdir=${prefix}/@CMAKE_INSTALL_LIBDIR@
includedir=${prefix}/@CMAKE_INSTALL_INCLUDEDIR@

Name: ufbx
Description: Single source file FBX loader
URL: https://github.com/ufbx/ufbx
Version: @PROJECT_VERSION@
Libs: -L${libdir} -lufbx
Cflags: -I${includedir}
]=] @ONLY)
  install(FILES "${CMAKE_CURRENT_BINARY_DIR}/ufbx.pc"
    DESTINATION ${CMAKE_INSTALL_LIBDIR}/pkgconfig)
endif()
