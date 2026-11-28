##############################################################################
# Flag file for clang++ (conda-forge's C++ compiler on macOS). LFRic compiles
# no C++ itself; it only needs to know which C++ runtime the static libxios.a
# links against, which with clang is libc++. Copied into
# lfric_core/infrastructure/build/cxx/ by the recipe's build_lfric.sh.
##############################################################################

$(info ** Chosen Clang C++ compiler)

CXX_RUNTIME_LIBRARY=c++
