#!/usr/bin/env bash
set -euxo pipefail

# ABC_USE_STDINT_H avoids compiling and running the arch_flags helper,
# which would break cross-compilation (e.g. osx-arm64).
make -j"${CPU_COUNT}" abc \
    CC="${CC}" \
    CXX="${CXX}" \
    LD="${CXX}" \
    AR="${AR}" \
    OPTFLAGS="-O2" \
    ABC_USE_STDINT_H=1 \
    ABC_READLINE_INCLUDES="-I${PREFIX}/include" \
    ABC_READLINE_LIBRARIES="-L${PREFIX}/lib -lreadline"

install -d "${PREFIX}/bin"
install -m 755 abc "${PREFIX}/bin/abc"
