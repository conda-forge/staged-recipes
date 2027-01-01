# conda-forge libprotobuf as @com_google_protobuf. Generated into place by
# gen_system_repos.py; @@...@@ markers are filled in there.
load("@rules_license//rules:license.bzl", "license")
load("@rules_python//python:py_library.bzl", "py_library")
load("//bazel:proto_library.bzl", "proto_library")
load("//bazel/toolchains:proto_lang_toolchain.bzl", "proto_lang_toolchain")

package(default_visibility = ["//visibility:public"])

license(
    name = "license",
    package_name = "protobuf",
)

sh_binary(
    name = "protoc",
    srcs = ["protoc.sh"],
)

cc_library(
    name = "protobuf",
    linkopts = @@PROTOBUF_LINKOPTS@@,
)

alias(
    name = "protobuf_headers",
    actual = ":protobuf",
)

alias(
    name = "protobuf_nowkt",
    actual = ":protobuf",
)

# The Python runtime is conda-forge's protobuf package, a run requirement.
py_library(name = "protobuf_python")

@@WKT_RULES@@proto_library(
    name = "compiler_plugin_proto",
    srcs = ["google/protobuf/compiler/plugin.proto"],
    deps = [":descriptor_proto"],
)

# The well-known types' C++ code is in libprotobuf, so no target generates it.
proto_lang_toolchain(
    name = "cc_toolchain",
    blacklisted_protos = @@WKT_LIST@@ + [":compiler_plugin_proto"],
    command_line = "--cpp_out=$(OUT)",
    runtime = ":protobuf",
)

filegroup(
    name = "well_known_type_protos",
    srcs = glob(["google/protobuf/*.proto"]),
)

alias(
    name = "cc_wkt_protos",
    actual = ":protobuf",
)
