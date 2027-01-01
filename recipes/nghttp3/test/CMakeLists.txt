cmake_minimum_required(VERSION 3.20)
project(test_nghttp3 C)

find_package(nghttp3 REQUIRED CONFIG)

add_executable(test_nghttp3 test_nghttp3.c)
target_link_libraries(test_nghttp3 PRIVATE nghttp3::nghttp3)

enable_testing()
add_test(NAME nghttp3 COMMAND test_nghttp3)
