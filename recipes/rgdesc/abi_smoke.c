#include <assert.h>
#include <rgdesc.h>
#include <stddef.h>
#include <stdint.h>

int main(void) {
  assert(rgdesc_abi_version() >= 1);
  rgdesc_soap_config_t cfg = rgdesc_soap_config_default();
  cfg.cutoff = 4.5;
  cfg.n_max = 3;
  cfg.l_max = 2;
  uint8_t *wire = NULL;
  size_t wire_len = 0;
  assert(rgdesc_soap_config_to_capnp(&cfg, &wire, &wire_len) == RGDESC_OK);
  assert(wire != NULL && wire_len > 0);
  rgdesc_plan_t *plan = NULL;
  assert(rgdesc_plan_from_capnp(wire, wire_len, &plan) == RGDESC_OK);
  assert(plan != NULL);
  rgdesc_plan_free(plan);
  rgdesc_free_bytes(wire, wire_len);
  return 0;
}
