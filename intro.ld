/* Keep the small ELF header, read-only imports and non-executable stack.
   scene.ld places the expanded program at the same address as .bss. */
PHDRS {
    headers PT_PHDR PHDRS;
    interp PT_INTERP;
    code PT_LOAD FILEHDR PHDRS FLAGS(5);
    data PT_LOAD FLAGS(6);
    loader PT_DYNAMIC FLAGS(6);
    relro PT_GNU_RELRO FLAGS(4);
    stack PT_GNU_STACK FLAGS(6);
}
SECTIONS {
    . = 0x2f0000 + SIZEOF_HEADERS;
    .interp : { *(.interp) } :code :interp
    .dynsym : { *(.dynsym) } :code
    .gnu.version : { *(.gnu.version) }
    .gnu.version_r : { *(.gnu.version_r) }
    .hash : { *(.hash) }
    .dynstr : { *(.dynstr) }
    .rela.dyn : { *(.rela.dyn) }
    .text : { *(.text) }
    . += 4096;
    .dynamic : { *(.dynamic) } :data :loader :relro
    .got : { *(.got) } :data :relro
    .pad (NOLOAD) : { . = ALIGN(4096); } :data :relro
    .bss 0x300000 (NOLOAD) : { *(.bss) } :data
}
