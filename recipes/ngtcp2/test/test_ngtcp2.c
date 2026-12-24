#include <stdio.h>
#include <string.h>

#include <openssl/ssl.h>

#include <ngtcp2/ngtcp2.h>
#include <ngtcp2/ngtcp2_crypto.h>
#include <ngtcp2/ngtcp2_crypto_ossl.h>

int main(void) {
  const ngtcp2_info *info = ngtcp2_version(0);
  SSL_CTX *ssl_ctx;
  SSL *ssl;

  if (!info || strcmp(info->version_str, NGTCP2_VERSION) != 0) {
    fprintf(stderr, "header and library versions differ\n");
    return 1;
  }
  if (ngtcp2_crypto_ossl_init() != 0) {
    fprintf(stderr, "cannot initialise the OpenSSL crypto helper\n");
    return 1;
  }
  /* Fails if the OpenSSL found at runtime was built without QUIC support. */
  ssl_ctx = SSL_CTX_new(TLS_client_method());
  ssl = SSL_new(ssl_ctx);
  if (!ssl || ngtcp2_crypto_ossl_configure_client_session(ssl) != 0) {
    fprintf(stderr, "cannot configure a QUIC client session\n");
    return 1;
  }
  SSL_free(ssl);
  SSL_CTX_free(ssl_ctx);
  printf("ngtcp2 %s with %s\n", info->version_str,
         OpenSSL_version(OPENSSL_VERSION));
  return 0;
}
