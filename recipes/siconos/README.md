<!--
SPDX-FileCopyrightText: INRIA

SPDX-License-Identifier: Apache-2.0
-->

# Development conda recipe

`recipe.yaml` (rattler-build) builds and tests the conda package of the current checkout,
with the conda-forge pinning, to catch packaging problems before a release (GitLab job
`conda:package` in `.gitlab-ci.yml`: main, tags, commits containing `[conda]`, manual
otherwise; the packages are kept as job artifacts).

Tests: python imports, one fc3d NSGS solve (`test_fc3d.py`), installed headers and CMake
config, a `find_package(siconos)` C++ project reading json through `io.hpp` (`cxx_test/`)
and the `siconos` command on the same driver.

## Local build

```bash
conda create -p /some/scratch/rattler -c conda-forge rattler-build conda-forge-pinning
R=/some/scratch/rattler
SICONOS_VERSION=$(cat VERSION) $R/bin/rattler-build build \
  --recipe ci_gitlab/conda/recipe.yaml -m $R/conda_build_config.yaml \
  --variant "python=3.12.* *_cpython" --variant "is_python_min=false" \
  --output-dir /some/scratch/conda-output
```

On macOS, use an SDK older than Xcode 27's (as conda-forge's CI does), e.g.
`export CONDA_BUILD_SYSROOT=/Library/Developer/CommandLineTools/SDKs/MacOSX15.4.sdk`
(forwarded by the recipe): with the Xcode 27 SDK and libc++ 22, `<float.h>`/`<cfloat>`
after `<math.h>` no longer defines `DBL_EPSILON`, `FLT_MAX`... in C++ (Bullet headers fail).

The source is the checkout (`path: ../..`, `.git` and files ignored by git excluded): run it from a
clean checkout or `git archive` extract, and keep `--output-dir` outside the source.
Install the result with
`conda create -p ./env -c file:///some/scratch/conda-output -c conda-forge siconos`.

## conda-forge

The conda-forge recipe (`conda-forge/siconos-feedstock`, created from a pull request to
`conda-forge/staged-recipes`) is this recipe with:

- `source:` the release tarball, `url: https://github.com/siconos/siconos/archive/refs/tags/<version>.tar.gz`
  and its `sha256`;
- `version:` written in the recipe (no `SICONOS_VERSION`);
- `extra: recipe-maintainers:` the GitHub handles of the maintainers.

Report changes of dependencies, build options or tests made here to the feedstock (at the
next version bump pull request, opened by the conda-forge bot for each new tag).

Not packaged yet: OpenCASCADE (mechanisms), MUMPS, fclib (not on conda-forge).
