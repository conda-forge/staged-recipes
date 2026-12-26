#include <libyuv.h>
#include <cstdint>

int main() {
    const uint8_t y[] = {235, 235, 235, 235};
    const uint8_t u[] = {128};
    const uint8_t v[] = {128};
    uint8_t argb[16] = {};
    if (libyuv::I420ToARGB(y, 2, u, 1, v, 1, argb, 8, 2, 2))
        return 1;
    for (auto pixel : argb)
        if (pixel < 254)
            return 1;
    return 0;
}
