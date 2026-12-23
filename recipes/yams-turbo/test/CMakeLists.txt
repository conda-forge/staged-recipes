# The C++ package's test: an application using yams::api, as Turbo Blade Forge
# does, from the installed headers and CMake package only.
cmake_minimum_required(VERSION 3.17)
project(yams_api_consumer LANGUAGES CXX)

find_package(yams 0.2.2 CONFIG REQUIRED)

add_executable(consumer consumer.cpp)
target_link_libraries(consumer PRIVATE yams::api)
