cmake_minimum_required(VERSION 3.20)
project(easi-python LANGUAGES C CXX)

find_package(Python REQUIRED COMPONENTS Interpreter Development.Module)
find_package(pybind11 CONFIG REQUIRED)
find_package(easi CONFIG REQUIRED)

pybind11_add_module(easi "${EASI_SOURCE_DIR}/python_bindings/easi_wrapper.cpp")
target_compile_features(easi PRIVATE cxx_std_17)
target_compile_definitions(easi PRIVATE EASI_VERSION="${easi_VERSION}")
target_link_libraries(easi PRIVATE easi::easi)
install(TARGETS easi LIBRARY DESTINATION "${PYTHON_SITE_PACKAGES}")
