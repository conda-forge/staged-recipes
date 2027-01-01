// What PLUMED's configure probe needs: core/ModelRegistry.h, KEnRefBias.h and KEnRefBias_setup.cpp
// reachable from kenref_plumed.pc's include path, ::kenref::bootstrapModels() linking, and the
// consumer's Eigen ABI (alignment, Eigen series) matching the library's.
#include "core/KEnRef.h"
#include "core/ModelRegistry.h"
#include "core/SimdSignature.h"
#if !__has_include("KEnRefBias.h") || !__has_include("KEnRefBias_setup.cpp")
#error "kenref_plumed.pc does not expose KEnRefBias.h / KEnRefBias_setup.cpp"
#endif
#include <cstdio>
int main() {
    ::kenref::bootstrapModels();
    const auto models = ::kenref::ModelRegistry<KEnRef_Real_t>::names();
    const auto c = ::kenref::core_simd_signature();
    const auto l = ::kenref::local_simd_signature();
    std::printf("models=%zu core align=%d isa=%s local align=%d\n", models.size(), c.max_align, c.isa.c_str(), l.max_align);
    return (!models.empty() && c == l) ? 0 : 1;
}
