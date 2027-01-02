package main

import sdl "vendor:sdl2"

main :: proc() {
    v: sdl.version
    sdl.GetVersion(&v)
    assert(v.major == sdl.MAJOR_VERSION)
}
