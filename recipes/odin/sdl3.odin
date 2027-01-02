package main

import sdl "vendor:sdl3"

main :: proc() {
    assert(sdl.GetVersion() >= sdl.VERSION)
}
