#!/usr/bin/env bash
set -euxo pipefail

# SOCRATES has no install step. `./build_code` flattens the sources into bin/,
# generates the dependencies with mkdep, and runs make there. Compiler, flags and
# netCDF paths come from make/Mk_cmd, which the patches point at the conda
# toolchain (FC, FFLAGS, LDFLAGS, AR and PREFIX from the environment).
#
# The only C code (sbin/Cinc_field, Cscale_field) is built by sbin/Makefile with
# a hard-coded `cc`, which conda's compiler package does not provide, so CC is
# overridden on make's command line through MAKEFLAGS. FFLAGS and LDFLAGS from
# the conda toolchain carry -fopenmp, which corr_k needs.
#
# Microarch level 4 cannot use the x86_64-microarch-level helper (see
# recipe.yaml); it passes the flag itself. Levels 2 and 3 get theirs from the
# helper's activation, which appends -march=x86-64-v<N> to FFLAGS.
if [[ "${microarch_level:-1}" == "4" ]]; then
  export FFLAGS="${FFLAGS} -march=x86-64-v4"
fi
export FC="${FC}"
#
# The make is serial on purpose: mkdep does not see the module that the fixed-form
# seaalbedo.f uses, so seaalbedo_driver.o can start before spline_evaluate_mod.mod
# exists and a parallel build fails at random. build_code also exits 0 when make
# fails, so success is checked from its own message.
export MAKEFLAGS="CC=${CC}"

./build_code 2>&1 | tee build_code.log
grep -q "All compiled OK" build_code.log

# Layout follows upstream's RAD_DIR (set_rad_env): RAD_BIN=$RAD_DIR/bin,
# RAD_SCRIPT=$RAD_DIR/sbin, RAD_DATA=$RAD_DIR/data (the socrates-data package),
# and python/ and man/ under it. Upstream's executable names are generic (merge,
# tidy_90, ...), so they stay out of $PREFIX/bin and activate.d puts RAD_DIR's
# directories on PATH instead, as upstream's set_rad_env does.
rad="${PREFIX}/libexec/socrates"
mkdir -p "${rad}/bin" "${rad}/sbin" "${rad}/python" "${rad}/man"
mkdir -p "${PREFIX}/include/socrates" "${PREFIX}/lib/socrates"

# Programs: every executable build_code leaves in bin/, except the build helpers
# it copies there (mkdep, set_prog_env*, Mk_*) and the bash/perl scripts.
find bin -maxdepth 1 -type f -perm -u+x ! -name 'mkdep' ! -name 'set_prog_env*' ! -name 'Mk_*' -print0 \
  | xargs -0 -n1 install -m 755 -t "${rad}/bin"

# Sources the wrappers read at run time: sbin/set_param_mod greps the parameter
# values (rad_pcf.f90, ...) out of $RAD_BIN.
install -m 644 bin/*_pcf.f90 bin/dimensions_spec_ucf.f90 "${rad}/bin"

# Wrappers and C utilities.
find sbin -maxdepth 1 -type f -perm -u+x -print0 | xargs -0 -n1 install -m 755 -t "${rad}/sbin"
cp -R python/. "${rad}/python/"
cp -R man/. "${rad}/man/"

# Modules (the interface_core API: socrates_runes etc.) and the static libraries.
install -m 644 bin/*.mod "${PREFIX}/include/socrates/"
install -m 644 bin/*.a "${PREFIX}/lib/socrates/"

# Activation.
mkdir -p "${PREFIX}/etc/conda/activate.d" "${PREFIX}/etc/conda/deactivate.d"
cp "${RECIPE_DIR}/activate.sh" "${PREFIX}/etc/conda/activate.d/socrates.sh"
cp "${RECIPE_DIR}/deactivate.sh" "${PREFIX}/etc/conda/deactivate.d/socrates.sh"
