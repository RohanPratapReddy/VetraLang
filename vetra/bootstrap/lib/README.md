# Libraries for programs built by the bootstrap compiler

This folder holds the reusable libraries (memory, strings, vectors, maps, options, sorting, interning, string builders) written in the language levels the bootstrap compiler supports above the primitive level. They are compiled by the bootstrap compiler, never by the primitive compiler, and are imported by later compiler components. A library appears here together with its tests when the language level it needs is available; the folder holds no other files until then.
