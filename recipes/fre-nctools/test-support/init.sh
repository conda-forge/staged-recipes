#!/bin/sh

fail_() {
    printf 'FAIL: %s\n' "$*" >&2
    exit 1
}

framework_failure_() {
    printf 'Test setup failed: %s\n' "$*" >&2
    exit 99
}

skip_() {
    printf 'SKIP: %s\n' "$*"
    exit 77
}

Exit() {
    exit "${1:-0}"
}

path_prepend_() {
    export PATH="$1:${PATH}"
}

# shellcheck source=/dev/null
. "${srcdir:?}/init.cfg"
