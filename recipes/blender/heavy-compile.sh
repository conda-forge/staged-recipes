#!/bin/bash
# Two simultaneous OpenVDB compiles can exceed the Linux CI worker's memory.
case "$*" in
  *"/blenkernel/intern/volume.cc"*|*"/blenkernel/intern/volume_grid.cc"*|*"/blenkernel/intern/volume_to_mesh.cc"*)
    exec flock "${SRC_DIR}/heavy-compile.lock" "$@" ;;
esac
exec "$@"
