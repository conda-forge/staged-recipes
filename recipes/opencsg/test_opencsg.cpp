#include <opencsg.h>

int main() {
  OpenCSG::setOption(OpenCSG::AlgorithmSetting, OpenCSG::Automatic);
  return OpenCSG::getOption(OpenCSG::AlgorithmSetting) == OpenCSG::Automatic ? 0 : 1;
}
