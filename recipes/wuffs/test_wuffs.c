#define WUFFS_IMPLEMENTATION
#define WUFFS_CONFIG__MODULES
#define WUFFS_CONFIG__MODULE__BASE
#define WUFFS_CONFIG__MODULE__GIF
#define WUFFS_CONFIG__MODULE__LZW
#include <wuffs/wuffs-v0.3.c>

int main(void) {
    uint8_t gif[] = {
        'G', 'I', 'F', '8', '9', 'a', 1, 0, 1, 0, 0x80, 0, 0,
        0, 0, 0, 255, 255, 255,
        0x2c, 0, 0, 0, 0, 1, 0, 1, 0, 0,
        2, 2, 0x44, 1, 0, 0x3b
    };
    wuffs_base__io_buffer src = wuffs_base__ptr_u8__reader(gif, sizeof(gif), true);
    wuffs_base__image_config config;
    wuffs_gif__decoder *decoder = wuffs_gif__decoder__alloc();
    if (!decoder) return 1;
    wuffs_base__status status = wuffs_gif__decoder__decode_image_config(decoder, &config, &src);
    free(decoder);
    return status.repr != NULL ||
           wuffs_base__pixel_config__width(&config.pixcfg) != 1 ||
           wuffs_base__pixel_config__height(&config.pixcfg) != 1;
}
