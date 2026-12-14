ENTRY(main)
__runtime_stack_limit = 0x20010000;
__runtime_stack_top = 0x20020000;
MEMORY { ram : ORIGIN = 0x20000000, LENGTH = 64K }
SECTIONS {
  /DISCARD/ : { *(.ARM.exidx .ARM.exidx.*) }
  .text : { KEEP(*(.runtime.init)) *(.text .text.*) } > ram
  .rodata : { *(.rodata .rodata.*) } > ram
  .data : { *(.data .data.*) } > ram
  .bss (NOLOAD) : { *(.bss .bss.*) *(COMMON) } > ram
}
