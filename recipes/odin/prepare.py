"""Extract only source files and install Odin's library collections."""

import os
import shutil
import tarfile
from pathlib import Path, PurePosixPath

release = os.environ["ODIN_RELEASE"]
windows = os.environ["target_platform"] == "win-64"
prefix = Path(os.environ["LIBRARY_PREFIX" if windows else "PREFIX"])
root = prefix / "libexec/odin"
(prefix / "bin").mkdir(parents=True, exist_ok=True)


def include(member, dest):
    path = PurePosixPath(member.name).relative_to(f"Odin-dev-{release}")
    if not member.isfile():
        return None
    if path.parts[0] == "vendor":
        if path.parent.as_posix() not in ("vendor/sdl2", "vendor/sdl3"):
            return None
        if path.name.endswith("_vulkan.odin") or not (path.suffix == ".odin" or path.name == "LICENSE.txt"):
            return None
    elif path.parts[0] not in ("LICENSE", "src", "base", "core", "build_odin.sh"):
        return None
    elif path.is_relative_to("src/utf8proc") or path.is_relative_to("src/llvm-c"):
        return None
    return tarfile.data_filter(member.replace(name=str(path)), dest)


with tarfile.open(f"odin-{release}.tar.gz") as archive:
    archive.extractall(filter=include)


def replace(file, old, new):
    path = Path(file)
    text = path.read_text(encoding="utf-8")
    if old not in text:
        raise ValueError(f"Expected {old!r} in {file}")
    path.write_text(text.replace(old, new), encoding="utf-8")


# LibTomMath uses Odin's arena allocator; utf8proc has a public shared ABI.
replace("src/unicode.cpp", '"utf8proc/utf8proc.c"', '<utf8proc.h>')
if windows:
    for file in ("src/build_settings.cpp", "src/llvm_backend.hpp"):
        replace(file, "llvm-c/Config/llvm-config.h", "llvm/Config/llvm-config.h")
    replace("src/build_settings.cpp", '"dev-unknown-unknown"', f'"dev-{release}"')
    # Use Visual Studio's linker rather than the bundled radlink.exe.
    replace("src/build_settings.cpp", "char const *radlink_lacks = nullptr;",
            "if (bc->linker_choice == Linker_Default) bc->linker_choice = Linker_msvc;\n"
            "\t\tchar const *radlink_lacks = nullptr;")
    # Windows installs a real executable in Library/bin instead of a symlink.
    replace("src/build_settings.cpp", "\tglobal_module_path = path;\n\tglobal_module_path_set = true;\n\n\n\tarray_free(&path_buf);",
            '\tpath = concatenate_strings(permanent_allocator(), path, str_lit("../libexec/odin/"));\n'
            "\tglobal_module_path = path;\n\tglobal_module_path_set = true;\n\n\n\tarray_free(&path_buf);")
else:
    replace("build_odin.sh", 'GIT_DATE=$(date +"%Y-%m")', f'GIT_DATE={release}')

for collection in ("base", "core"):
    shutil.copytree(collection, root / collection)

for binding in ("sdl2", "sdl3"):
    dest = root / "vendor" / binding
    dest.mkdir(parents=True)
    if not windows:
        template = Path(__file__).with_name("conda.odin.in").read_text()
        (dest / "conda.odin").write_text(template.replace("@binding@", binding))
    for source in (Path("vendor") / binding).glob("*.odin"):
        text = source.read_text(encoding="utf-8")
        if windows:
            # Resolve import libraries relative to the binding, not the build prefix.
            lib = binding.upper() + ".lib"
            text = text.replace(f'"{lib}"', f'"../../../../lib/{lib}"')
        elif binding == "sdl2":
            text = text.replace("@(ignore_duplicates)", "@(ignore_duplicates, extra_linker_flags=conda_flags)")
        else:
            text = text.replace('@(export) foreign import lib { "system:SDL3" }',
                                '@(export, extra_linker_flags=conda_flags) foreign import lib { "system:SDL3" }')
        (dest / source.name).write_text(text, encoding="utf-8")
