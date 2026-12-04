ENTRY(start)
SECTIONS {
  . = 0x100000;
  .boot : { *(.boot) }
  .text : { *(.text*) }
  .rodata : { *(.rodata*) }
  .data : { *(.data*) }
  .bss : { *(.bss*) }
  image_end = .;
  device_base = 0x40000000;
}
