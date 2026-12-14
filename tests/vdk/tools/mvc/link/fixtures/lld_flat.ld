ENTRY(main)
__runtime_stack_limit = 0x40f00000;
__runtime_stack_top = 0x40ff0000;
MEMORY { ram : ORIGIN = 0x40000000, LENGTH = 16M }
SECTIONS {
  .text : { KEEP(*(.runtime.init)) *(.text .text.*) } > ram
  .rodata : { *(.rodata .rodata.* .srodata .srodata.*) } > ram
  .data : { . = ALIGN(16); *(.data .data.* .sdata .sdata.*) } > ram
  .bss (NOLOAD) : { *(.sbss .sbss.* .bss .bss.*) *(COMMON) } > ram
}
