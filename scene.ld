SECTIONS {
    . = 0x300000;
    .text : { *(.text) }
    ASSERT(SIZEOF(.text) <= 4096, "intro code no longer fits its page")
    . = 0x301000;
    .rodata : { *(.rodata) *(.data) *(.names) *(.gl) *(.scene) }
    .bss (NOLOAD) : { *(.bss) }
    ASSERT(. <= 0x350000, "intro exceeded its workspace")
}
