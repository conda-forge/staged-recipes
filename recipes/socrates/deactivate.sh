#!/bin/sh
# conda restores PATH on deactivation only for the variables it manages itself,
# so take the entries added by activate.sh out again.
_socrates_strip() {
  _out=""
  _old_ifs="${IFS}"
  IFS=:
  for _p in $1; do
    case "${_p}" in
      "${RAD_BIN}"|"${RAD_SCRIPT}"|"${RAD_DIR}/man"|"${RAD_DIR}/python") ;;
      *) _out="${_out:+${_out}:}${_p}" ;;
    esac
  done
  IFS="${_old_ifs}"
  printf '%s' "${_out}"
}
PATH="$(_socrates_strip "${PATH}")"
MANPATH="$(_socrates_strip "${MANPATH:-}")"
PYTHONPATH="$(_socrates_strip "${PYTHONPATH:-}")"
export PATH MANPATH PYTHONPATH
[ -n "${MANPATH}" ] || unset MANPATH
[ -n "${PYTHONPATH}" ] || unset PYTHONPATH
unset -f _socrates_strip 2>/dev/null || true
unset _out _old_ifs _p RAD_DIR RAD_BIN RAD_DATA RAD_SCRIPT LOCK_FILE
