/* link.ld : boot-sector image layout for the x86_16 bios kit (ld -m elf_i386 -T link.ld --oformat binary). Sector 0 = .boot + .parttab + .bootsig. */
ENTRY(_start)
SECTIONS
{
    . = 0x7c00;
    .boot : { *(.boot) }
    . = 0x7c00 + 0x1be;
    .parttab : { *(.parttab) }
    . = 0x7c00 + 0x1fe;
    .bootsig : { *(.bootsig) }
    . = 0x7e00;
    .text : { *(.text .text.*) }
    .rodata : { *(.rodata .rodata.*) }
    .data : { *(.data .data.*) }
    vt_image_end = .;
    vt_image_sectors = (vt_image_end - 0x7c00 + 511) / 512;
    /DISCARD/ : { *(.note.*) *(.comment) }
}
