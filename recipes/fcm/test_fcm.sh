#!/usr/bin/env bash
set -euxo pipefail

# Build a hello-world Fortran program with `fcm make`.
cp -r hello work
cd work
fcm make -f fcm-make.cfg
./build/bin/hello.exe | grep -q "hello from fcm make"
