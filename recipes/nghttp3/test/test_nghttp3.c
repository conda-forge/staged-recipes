#include <stdio.h>
#include <string.h>

#include <nghttp3/nghttp3.h>

int main(void) {
  const nghttp3_info *info = nghttp3_version(0);
  nghttp3_qpack_encoder *encoder;

  if (!info || strcmp(info->version_str, NGHTTP3_VERSION) != 0) {
    fprintf(stderr, "header and library versions differ\n");
    return 1;
  }
  if (nghttp3_qpack_encoder_new(&encoder, 4096, nghttp3_mem_default()) != 0) {
    fprintf(stderr, "cannot create a QPACK encoder\n");
    return 1;
  }
  nghttp3_qpack_encoder_del(encoder);
  printf("nghttp3 %s\n", info->version_str);
  return 0;
}
