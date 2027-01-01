// Uses a KEnRef_Real_t-dependent symbol: without KENREF_DOUBLE on the exported targets this
// compiles as float and fails to link (undefined kenref::ModelRegistry<float>::names()).
#include "core/KEnRef.h"
#include "core/ModelRegistry.h"
int main() {
    ::kenref::bootstrapModels();
    return ::kenref::ModelRegistry<KEnRef_Real_t>::names().empty() ? 1 : 0;
}
