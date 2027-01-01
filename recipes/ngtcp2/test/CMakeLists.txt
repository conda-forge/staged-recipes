cmake_minimum_required(VERSION 3.20)
project(test_ngtcp2 C)

find_package(ngtcp2 REQUIRED CONFIG)

add_executable(test_ngtcp2 test_ngtcp2.c)
target_link_libraries(test_ngtcp2 PRIVATE ngtcp2::ngtcp2 ngtcp2::ngtcp2_crypto_ossl)

enable_testing()
add_test(NAME ngtcp2 COMMAND test_ngtcp2)
