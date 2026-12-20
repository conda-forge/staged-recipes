#include <cstddef>
#include <string_view>

#include <proxy/proxy.h>

PRO_DEF_MEM_DISPATCH(MemSize, size);

struct Sized : pro::facade_builder
    ::add_convention<MemSize, std::size_t() const>
    ::build {};

int main() {
  const std::string_view text = "proxy";
  pro::proxy<Sized> value = &text;
  return value->size() == 5 ? 0 : 1;
}
