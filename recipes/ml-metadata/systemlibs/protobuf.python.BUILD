load("//bazel/toolchains:proto_lang_toolchain.bzl", "proto_lang_toolchain")

proto_lang_toolchain(
    name = "python_toolchain",
    command_line = "--python_out=$(OUT)",
    progress_message = "Generating Python proto_library %{label}",
    runtime = "//:protobuf_python",
    visibility = ["//visibility:public"],
)
