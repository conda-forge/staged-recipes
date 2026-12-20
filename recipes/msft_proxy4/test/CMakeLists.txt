cmake_minimum_required(VERSION 3.28)
project(proxy_consumer LANGUAGES CXX)

find_package(msft_proxy4 CONFIG REQUIRED)
add_executable(proxy_consumer main.cpp)
target_link_libraries(proxy_consumer PRIVATE msft_proxy4::proxy)

enable_testing()
add_test(NAME proxy_size COMMAND proxy_consumer)
