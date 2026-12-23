"""Exercise formatting through the installed package."""

from importlib.metadata import version
import os

from esi_utils_textformat.text import commify, dec_to_roman

assert version("esi-utils-textformat") == os.environ["PKG_VERSION"]
assert commify(1234567) == "1,234,567"
assert dec_to_roman(1994) == "MCMXCIV"
