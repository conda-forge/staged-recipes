#!/usr/bin/env bash
set -euo pipefail

export top_srcdir="${PWD}/package-tests"
export srcdir="${top_srcdir}/tests"
export builddir="${top_srcdir}/helpers"
export PATH="${PREFIX}/bin:${PREFIX}/libexec/fre-nctools:${PATH}"
export MPIRUN="" RUN_EXPENSIVE_TESTS=no RUN_VERY_EXPENSIVE_TESTS=no
cp test-support/init.sh "${srcdir}/init.sh"
ln -s "${PREFIX}/lib" "${top_srcdir}/lib"

# The split cases expect the wrapper and its Fortran helper in the same directory.
mkdir "${builddir}/src"
ln -s "${PREFIX}/bin/list_ncvars.sh" "${PREFIX}/libexec/fre-nctools/list_ncvars" "${builddir}/src/"

passed=0
skipped=0
failed=0
while IFS= read -r test_case; do
    workdir="${PWD}/test-work/${test_case}"
    logfile="${workdir}.log"
    mkdir -p "${workdir}"
    if (
        cd "${workdir}" || exit 1
        if [[ "${test_case}" == split_ncvars/* ]]; then
            export PKGLIBEXECDIR="${builddir}/src"
        fi
        bash "${srcdir}/${test_case}"
    ) > "${logfile}" 2>&1; then
        printf 'PASS: %s\n' "${test_case}"
        passed=$((passed + 1))
    elif [[ "$?" == 77 ]]; then
        printf 'SKIP: %s\n' "${test_case}"
        cat "${logfile}"
        skipped=$((skipped + 1))
    else
        printf 'FAIL: %s\n' "${test_case}" >&2
        cat "${logfile}" >&2
        failed=$((failed + 1))
    fi
done < "${top_srcdir}/test-list"

printf 'Upstream suite: %s passed, %s skipped, %s failed\n' "${passed}" "${skipped}" "${failed}"
(( passed > 0 && failed == 0 ))
