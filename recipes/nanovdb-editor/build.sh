#!/bin/bash
set -euxo pipefail

# Upstream applies these patches through CPM's PATCH_COMMAND, which CPM skips
# when a package source is given locally, so apply them here.
(cd deps/imgui && cmake -P ../../cmake/patch_imgui.cmake)
(cd deps/filewatch && cmake -P ../../cmake/patch_filewatch.cmake)

# CPM.cmake is provided as a source; get_cpm.cmake skips its download when
# ${CPM_SOURCE_CACHE}/CPM.cmake exists.
export CPM_SOURCE_CACHE="${SRC_DIR}/deps/cpm"

cd pymodule
export CMAKE_GENERATOR=Ninja
$PYTHON -m pip install \
    --no-deps \
    --no-build-isolation \
    -vv \
    -C 'skbuild.ninja.make-fallback=false' \
    -C 'cmake.define.NANOVDB_EDITOR_USE_GLFW=OFF' \
    -C 'cmake.define.NANOVDB_EDITOR_BUILD_TESTS=OFF' \
    -C 'cmake.define.NANOVDB_EDITOR_PREFER_SYSTEM_DEPS=ON' \
    -C "cmake.define.CPM_imgui_SOURCE=${SRC_DIR}/deps/imgui" \
    -C "cmake.define.CPM_ImGuiFileDialog_SOURCE=${SRC_DIR}/deps/imguifiledialog" \
    -C "cmake.define.CPM_ImGuiColorTextEdit_SOURCE=${SRC_DIR}/deps/imguicolortextedit" \
    -C "cmake.define.CPM_nanovdb_SOURCE=${SRC_DIR}/deps/nanovdb" \
    -C "cmake.define.CPM_FileWatch_SOURCE=${SRC_DIR}/deps/filewatch" \
    -C "cmake.define.CPM_zstr_SOURCE=${SRC_DIR}/deps/zstr" \
    -C "cmake.define.CPM_llhttp_SOURCE=${SRC_DIR}/deps/llhttp" \
    -C "cmake.define.CPM_restinio_SOURCE=${SRC_DIR}/deps/restinio" \
    -C "cmake.define.CPM_expected_SOURCE=${SRC_DIR}/deps/expected-lite" \
    -C 'cmake.define.FETCHCONTENT_FULLY_DISCONNECTED=ON' \
    .
