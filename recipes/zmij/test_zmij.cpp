#include <string>
#include <zmij.h>
#include <zmij-to-chars.h>

int main() {
  char buf[zmij::double_buffer_size];
  auto end = zmij::write(buf, sizeof(buf), 1.25);
  if (std::string(buf, end) != "1.25") return 1;
  auto result = zmij::to_chars(buf, buf + sizeof(buf), 1.25);
  return result.ec != std::errc() || std::string(buf, result.ptr) != "1.25";
}
