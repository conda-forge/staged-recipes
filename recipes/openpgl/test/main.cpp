#include <openpgl/openpgl.h>

int main() {
    PGLDevice device = pglNewDevice(PGL_DEVICE_TYPE_CPU_4, 1);
    if (!device) {
        return 1;
    }
    pglReleaseDevice(device);
    return 0;
}
