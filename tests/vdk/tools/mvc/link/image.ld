ENTRY(reset)
SECTIONS {
  . = 0x100000;
  .vectors : { KEEP(*(.vectors)) }
  .boot : { *(.boot) }
  .text : { *(.text*) }
  .rodata : { *(.rodata*) }
  .data : { *(.data*) }
  .bss : { *(.bss*) }
}
