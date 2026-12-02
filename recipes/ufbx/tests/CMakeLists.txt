cmake_minimum_required(VERSION 3.18)
project(ufbx_consumer LANGUAGES C CXX)

find_package(ufbx CONFIG REQUIRED)
if(NOT ufbx_VERSION VERSION_EQUAL UFBX_EXPECTED_VERSION)
  message(FATAL_ERROR "Found ufbx ${ufbx_VERSION}, expected ${UFBX_EXPECTED_VERSION}")
endif()

# The version file accepts any release from the same minor series.
string(REGEX MATCH "^[0-9]+\\.[0-9]+" ufbx_minor_series "${UFBX_EXPECTED_VERSION}")
find_package(ufbx ${ufbx_minor_series} CONFIG REQUIRED)

get_target_property(ufbx_type ufbx::ufbx TYPE)
if(NOT ufbx_type STREQUAL "SHARED_LIBRARY")
  message(FATAL_ERROR "ufbx::ufbx is a ${ufbx_type}, expected a SHARED_LIBRARY")
endif()

add_executable(load_fbx_c load_fbx.c)
target_link_libraries(load_fbx_c PRIVATE ufbx::ufbx)

add_executable(load_fbx_cxx load_fbx.cpp)
target_link_libraries(load_fbx_cxx PRIVATE ufbx::ufbx)

enable_testing()
foreach(exe IN ITEMS load_fbx_c load_fbx_cxx)
  foreach(fbx IN ITEMS maya_cube_7500_ascii maya_cube_7500_binary)
    add_test(NAME ${exe}_${fbx}
      COMMAND ${exe} "${CMAKE_CURRENT_SOURCE_DIR}/../data/${fbx}.fbx")
  endforeach()
endforeach()
