/* the first user program: linked into the user region of the first kernel (kernel/space.vtra), its parts on pages of their own */
ENTRY(_start)
PHDRS {
    code PT_LOAD FLAGS(5);
    constant PT_LOAD FLAGS(4);
    data PT_LOAD FLAGS(6);
}
SECTIONS {
    . = 0x00007F8000000000;
    .text : ALIGN(4096) { *(.text .text.*) } :code
    .rodata : ALIGN(4096) { *(.rodata .rodata.*) *(.rdata .rdata.*) } :constant
    .data : ALIGN(4096) { *(.data .data.*) } :data
    .bss : ALIGN(16) { *(.bss .bss.*) *(COMMON) } :data
    /DISCARD/ : { *(.note.GNU-stack) *(.comment) *(.eh_frame) }
}
