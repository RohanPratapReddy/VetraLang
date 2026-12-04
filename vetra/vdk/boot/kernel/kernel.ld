/* the first kernel: linked at the top two GiB, three loaded segments (run, read, read and write), each on pages of its own */
ENTRY(kernel_start)
PHDRS {
  code PT_LOAD FLAGS(5);
  constant PT_LOAD FLAGS(4);
  data PT_LOAD FLAGS(6);
}
SECTIONS {
  . = 0xFFFFFFFF80000000;
  .text : { KEEP(*(.entry)) *(.text*) } :code
  . = ALIGN(4096);
  .rodata : { *(.rodata*) } :constant
  . = ALIGN(4096);
  .data : { *(.data*) } :data
  .bss : { *(.bss*) *(COMMON) } :data
  /DISCARD/ : { *(.comment) *(.note*) *(.eh_frame) }
  ASSERT(kernel_start == 0xFFFFFFFF80000000, "the entry is not the first byte")
}
