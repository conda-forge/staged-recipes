#!/usr/bin/env bash
set -euxo pipefail

# Build a hello-world Fortran program with `fcm make`.
cp -r hello work
cd work

# Run in the background with a deadline so a stuck FCM job fails fast and
# shows what it was waiting for, instead of running until the CI timeout.
fcm make -v -v -f fcm-make.cfg > make.log 2>&1 &
pid=$!
for _ in $(seq 1 60); do
  kill -0 "$pid" 2> /dev/null || break
  sleep 2
done
if kill -0 "$pid" 2> /dev/null; then
  echo "fcm make still running after 120 s"
  tail -n 40 make.log
  ps -ef | grep -E "fcm|perl|rsync|cpp|make" | grep -v grep || true
  pkill -P "$pid" || true
  kill "$pid" || true
  exit 1
fi
wait "$pid" || { cat make.log; exit 1; }
tail -n 5 make.log
./build/bin/hello.exe | grep -q "hello from fcm make"
