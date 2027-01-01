"""Replaces gRPC's grpc_deps(): the library is conda-forge's libgrpc."""

load("@bazel_tools//tools/build_defs/repo:http.bzl", "http_archive")

def grpc_deps():
    if not native.existing_rule("rules_proto"):
        http_archive(
            name = "rules_proto",
            sha256 = "0e5c64a2599a6e26c6a03d6162242d231ecc0de219534c38cb4402171def21e8",
            strip_prefix = "rules_proto-7.0.2",
            urls = ["https://github.com/bazelbuild/rules_proto/archive/refs/tags/7.0.2.tar.gz"],
        )
