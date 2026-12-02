set -eu

# --disable-static: upstream's libtool build ships a static archive by
# default; only the shared library is needed
./configure --prefix=$PREFIX --disable-static
make
make install
