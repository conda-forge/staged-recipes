#include <rgsaddle.h>

#include <stdio.h>

int main(void) {
    unsigned version = (unsigned)rgsaddle_abi_version();
    unsigned major = version >> 16;
    const char *name = rgsaddle_status_name(RGSADDLE_OK);
    if (major != RGSADDLE_ABI_MAJOR || name == NULL || name[0] == '\0') {
        fprintf(stderr, "abi %u name %s\n", version, name != NULL ? name : "(null)");
        return 1;
    }
    printf("%u.%u %s\n", major, version & 0xffffu, name);
    return 0;
}
