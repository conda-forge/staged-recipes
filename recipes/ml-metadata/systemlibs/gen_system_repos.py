"""Write Bazel repositories that map MLMD's external deps onto conda-forge packages.

Usage: gen_system_repos.py <outdir> <lib>...   (lib: protobuf, absl, grpc, zlib, ...)

Each repository is a directory with a WORKSPACE file, used through
`local_repository` (patches/0001-system-libs.patch). Headers come from
$PREFIX/include, which the conda Bazel toolchain already passes as -isystem,
so the cc_library targets here only carry link options, computed with
pkg-config. Starlark rules come from conda-forge's protobuf-bazel-rules and
grpc-bazel-rules, which match the libprotobuf/libgrpc versions in the env.
"""
import os
import re
import shutil
import subprocess
import sys

PREFIX = os.environ["PREFIX"]
BUILD_PREFIX = os.environ["BUILD_PREFIX"]
HERE = os.path.dirname(os.path.abspath(__file__))
# Drop libraries nothing references: pkg-config lists every transitive abseil library.
AS_NEEDED = ("-Wl,-dead_strip_dylibs" if os.environ["target_platform"].startswith("osx")
             else "-Wl,--as-needed")


def pkg_libs(*names):
    env = dict(os.environ, PKG_CONFIG_PATH=f"{PREFIX}/lib/pkgconfig")
    out = subprocess.check_output(["pkg-config", "--libs", *names], env=env, text=True)
    return [AS_NEEDED] + [f for f in out.split() if not f.startswith("-L")]


def write(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w") as f:
        f.write(text)


def wrapper(path, exe):
    write(path, f'#!/bin/sh\nexec "{exe}" "$@"\n')
    os.chmod(path, 0o755)


def repo(out, name):
    d = os.path.join(out, name)
    if os.path.exists(d):
        shutil.rmtree(d)
    write(os.path.join(d, "WORKSPACE"), f'workspace(name = "{name}")\n')
    return d


WKT = {
    "any": [], "api": ["source_context", "type"], "descriptor": [],
    "duration": [], "empty": [], "field_mask": [], "source_context": [],
    "struct": [], "timestamp": [], "type": ["any", "source_context"],
    "wrappers": [], "cpp_features": ["descriptor"],
}


def protobuf(out):
    d = repo(out, "com_google_protobuf")
    shutil.copytree(f"{BUILD_PREFIX}/share/bazel/protobuf/bazel", f"{d}/bazel")
    # `scope` on build settings is Bazel 8; MLMD builds with Bazel 7.
    for root, _, files in os.walk(f"{d}/bazel"):
        for f in files:
            if f in ("BUILD", "BUILD.bazel"):
                p = os.path.join(root, f)
                text = open(p).read()
                write(p, re.sub(r'\n\s*scope = "[a-z]+",', "", text))
    # Bazel 7 exposes the proto fragment's suffix lists as private methods, not
    # fields; the defaults (.pb.h, .pb.cc) are what MLMD uses.
    p = f"{d}/bazel/flags/flags.bzl"
    text = open(p).read()
    old = "        return _FLAGS[flag_name].native(ctx)\n"
    assert old in text
    write(p, text.replace(old, "        value = _FLAGS[flag_name].native(ctx)\n"
                          "        return _FLAGS[flag_name].default if type(value) == \"builtin_function_or_method\" else value\n"))
    os.makedirs(f"{d}/google/protobuf/compiler")
    for p in list(WKT) + ["compiler/plugin"]:
        shutil.copy(f"{PREFIX}/include/google/protobuf/{p}.proto", f"{d}/google/protobuf/{p}.proto")
    wrapper(f"{d}/protoc.sh", f"{BUILD_PREFIX}/bin/protoc")
    shutil.copy(f"{HERE}/protobuf_deps.bzl", f"{d}/protobuf_deps.bzl")
    wkt_rules = "".join(
        f'proto_library(\n    name = "{n}_proto",\n    srcs = ["google/protobuf/{n}.proto"],\n'
        f'    deps = {[x + "_proto" for x in deps]!r},\n)\n\n'
        for n, deps in WKT.items()
    ).replace("'", '"')
    tmpl = open(f"{HERE}/protobuf.BUILD").read()
    write(f"{d}/BUILD.bazel", tmpl.replace("@@WKT_RULES@@", wkt_rules)
          .replace("@@WKT_LIST@@", repr([":" + n + "_proto" for n in WKT]).replace("'", '"'))
          .replace("@@PROTOBUF_LINKOPTS@@", repr(pkg_libs("protobuf")).replace("'", '"')))
    write(f"{d}/python/BUILD.bazel", open(f"{HERE}/protobuf.python.BUILD").read())
    # Read by the prebuilt-protoc toolchains, which are never selected here.
    write(f"{d}/toolchain/platforms.bzl", "PROTOBUF_PLATFORMS = {}\n")
    write(f"{d}/toolchain/BUILD.bazel", "")
    write(f"{d}/src/google/protobuf/compiler/BUILD.bazel",
          'alias(name = "protoc_minimal", actual = "//:protoc", visibility = ["//visibility:public"])\n')


# Every @com_google_absl label MLMD (and the other deps still built) reference,
# mapped to the pkg-config module that provides it.
ABSL = {
    "absl/algorithm:container": "absl_algorithm_container",
    "absl/base": "absl_base",
    "absl/base:core_headers": "absl_core_headers",
    "absl/container:flat_hash_map": "absl_flat_hash_map",
    "absl/container:flat_hash_set": "absl_flat_hash_set",
    "absl/container:node_hash_map": "absl_node_hash_map",
    "absl/flags:flag": "absl_flags",
    "absl/memory": "absl_memory",
    "absl/status": "absl_status",
    "absl/status:statusor": "absl_statusor",
    "absl/strings": "absl_strings",
    "absl/strings:str_format": "absl_str_format",
    "absl/time": "absl_time",
    "absl/types:optional": "absl_optional",
    "absl/types:span": "absl_span",
}


def absl(out):
    d = repo(out, "com_google_absl")
    pkgs = {}
    for label, mod in ABSL.items():
        pkg, _, name = label.partition(":")
        name = name or pkg.rsplit("/", 1)[-1]
        pkgs.setdefault(pkg, []).append((name, pkg_libs(mod)))
    for pkg, targets in pkgs.items():
        body = 'package(default_visibility = ["//visibility:public"])\n\n' + "".join(
            f'cc_library(name = "{n}", linkopts = {libs!r})\n'.replace("'", '"')
            for n, libs in targets
        )
        write(f"{d}/{pkg}/BUILD.bazel", body)


def grpc(out):
    d = repo(out, "com_github_grpc_grpc")
    shutil.copytree(f"{BUILD_PREFIX}/share/bazel/grpc/bazel", f"{d}/bazel")
    # The real ones fetch gRPC's whole dependency tree; only rules_proto is needed.
    shutil.copy(f"{HERE}/grpc_deps.bzl", f"{d}/bazel/grpc_deps.bzl")
    write(f"{d}/bazel/grpc_extra_deps.bzl", "def grpc_extra_deps(**kwargs):\n    pass\n")
    wrapper(f"{d}/grpc_cpp_plugin.sh", f"{BUILD_PREFIX}/bin/grpc_cpp_plugin")
    write(f"{d}/BUILD.bazel",
          'package(default_visibility = ["//visibility:public"])\n\n'
          f'cc_library(name = "grpc++", linkopts = {pkg_libs("grpc++")!r})\n\n'.replace("'", '"')
          + 'alias(name = "grpc++_codegen_proto", actual = ":grpc++")\n\n'
          'sh_binary(name = "grpc_cpp_plugin", srcs = ["grpc_cpp_plugin.sh"])\n')
    wrapper(f"{d}/src/compiler/grpc_python_plugin.sh", f"{BUILD_PREFIX}/bin/grpc_python_plugin")
    write(f"{d}/src/compiler/BUILD.bazel",
          'sh_binary(name = "grpc_python_plugin", srcs = ["grpc_python_plugin.sh"], '
          'visibility = ["//visibility:public"])\n')
    # grpcio comes from conda-forge at run time.
    write(f"{d}/src/python/grpcio/grpc/BUILD.bazel",
          'load("@rules_python//python:py_library.bzl", "py_library")\n\n'
          'py_library(name = "grpcio", visibility = ["//visibility:public"])\n')


def zlib(out):
    d = repo(out, "zlib")
    write(f"{d}/BUILD.bazel",
          'package(default_visibility = ["//visibility:public"])\n\n'
          f'cc_library(name = "zlib", linkopts = {pkg_libs("zlib")!r})\n'.replace("'", '"'))


def sqlite(out):
    d = repo(out, "org_sqlite")
    write(f"{d}/BUILD.bazel",
          'package(default_visibility = ["//visibility:public"])\n\n'
          f'cc_library(name = "org_sqlite", linkopts = {pkg_libs("sqlite3")!r})\n'.replace("'", '"'))


def pybind11(out):
    # MLMD includes "include/pybind11/pybind11.h", so the headers live in the repo
    # under include/, as in pybind11's source tree.
    d = repo(out, "pybind11")
    shutil.copytree(f"{PREFIX}/include/pybind11", f"{d}/include/pybind11")
    write(f"{d}/BUILD.bazel", """package(default_visibility = ["//visibility:public"])

cc_library(
    name = "pybind11",
    hdrs = glob(["include/pybind11/**/*.h"]),
    copts = ["-fexceptions"],
    includes = ["include"],
    deps = ["@local_config_python//:python_headers"],
)
""")


def glog(out):
    # glog 0.7 ships no pkg-config file; its headers require GLOG_USE_GLOG_EXPORT.
    d = repo(out, "com_google_glog")
    write(f"{d}/BUILD.bazel", """package(default_visibility = ["//visibility:public"])

cc_library(
    name = "glog",
    defines = ["GLOG_USE_GLOG_EXPORT"],
    linkopts = ["{AS_NEEDED}", "-lglog", "-lgflags"],
)
""".replace("{AS_NEEDED}", AS_NEEDED))


def postgresql(out):
    d = repo(out, "postgresql")
    write(f"{d}/BUILD.bazel",
          'package(default_visibility = ["//visibility:public"])\n\n'
          f'cc_library(name = "postgresql", linkopts = {pkg_libs("libpq")!r})\n'.replace("'", '"'))


def mysql(out):
    # mariadb-connector-c keeps its headers in include/mariadb/ (MLMD includes
    # "mysql.h") and its library in lib/mariadb/ (the recipe adds that rpath).
    d = repo(out, "libmysqlclient")
    shutil.copytree(f"{PREFIX}/include/mariadb", f"{d}/include")
    write(f"{d}/BUILD.bazel", f"""package(default_visibility = ["//visibility:public"])

cc_library(
    name = "libmysqlclient",
    hdrs = glob(["include/**/*.h"]),
    includes = ["include"],
    linkopts = ["{AS_NEEDED}", "-L{PREFIX}/lib/mariadb", "-lmariadb"],
)
""")


if __name__ == "__main__":
    out = sys.argv[1]
    for lib in sys.argv[2:]:
        globals()[lib](out)
