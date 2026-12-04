ENTRY(stage_start)
SECTIONS {
  . = 0x8000;
  .entry : { KEEP(*(.entry)) }
  .text : { *(.text*) }
  .rodata : { *(.rodata*) }
  .data : { *(.data*) }
  .bss : { *(.bss*) }
  ASSERT(stage_start == 0x8000, "the entry is not the first byte")
}
