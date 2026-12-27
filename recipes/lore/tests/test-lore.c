#include <lore.h>
#include <string.h>

int main(int argc, char **argv) {
    /* lore_version() appends a build identifier to the interface version. */
    const char expected[] = LORE_INTERFACE_VERSION "+";
    return argc != 2 || strcmp(LORE_INTERFACE_VERSION, argv[1]) ||
           strncmp(lore_version(), expected, sizeof(expected) - 1);
}
