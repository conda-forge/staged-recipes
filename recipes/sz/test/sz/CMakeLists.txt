cmake_minimum_required(VERSION 3.19)
project(sz3_conda_test CXX)

find_package(SZ3 3.4 REQUIRED)

# The HDF5 filter's targets come with sz-hdf5-plugin, not with sz.
if(SZ3_hdf5sz3_FOUND OR TARGET SZ3::hdf5sz3)
  message(FATAL_ERROR "sz alone should not provide SZ3::hdf5sz3")
endif()

add_executable(test_sz3 test_sz3.cpp)
target_link_libraries(test_sz3 PRIVATE SZ3::SZ3)
