ENTRY(start)
MEMORY {
  code : ORIGIN = 0, LENGTH = 0x10000
  xdata : ORIGIN = 0, LENGTH = 0x800
}
SECTIONS {
  .text : { *(.text .text.*) } > code
  .code.table : { *(.code.table) } > code
  .xbss (NOLOAD) : { *(.bss .bss.*) } > xdata
}
