// ARM64 ELF. Two 64 KiB-aligned load segments also work on 4/16 KiB
// kernels. A writable GOT and the scene have separate pages.
.text
.equ base,0x400000
.equ data,0x410000
.equ scene,0x420000
image:
    .byte 0x7f,69,76,70,2,1,1,0
    .quad 0
    .short 2,183
    .word 1
    .quad base+startup-image,64,0
    .word 0
    .short 64,56,5,0,0,0
    .word 3,4
    .quad interp-image,base+interp-image,0,interpEnd-interp,interpEnd-interp,1
    .word 1,5
    .quad 0,base,0,split-image,split-image,65536
    .word 1,6
    .quad split-image,data+split-image,0,endImage-split,131072-(split-image),65536
    .word 2,6
    .quad dynamic-image,data+dynamic-image,0,endImage-dynamic,endImage-dynamic,8
    .word 0x6474e551,6
    .quad 0,0,0,0,0,16
interp: .asciz "/lib/ld-linux-aarch64.so.1"
interpEnd:
strings: .byte 0
libc: .asciz "libc.so.6"
sdl: .asciz "libSDL2-2.0.so.0"
brotli: .asciz "libbrotlidec.so.1"
symbol: .asciz "dlsym"
stringsEnd:
decoder: .asciz "BrotliDecoderDecompress"
.balign 4
hash: .word 1,2,1,0,0
.balign 8
symbols:
    .quad 0,0,0
    .word symbol-strings,18
    .quad 0,0
relocation:
    .quad data+split-image,0x100000401,0       // R_AARCH64_GLOB_DAT
got: .quad data+split-image
startup:
    ldr x19,got
    ldr x19,[x19]
    mov x0,xzr
    adr x1,decoder
    blr x19
    cbz x0,failed
    mov x16,x0
    mov x0,#(payloadEnd-payload)
    adr x1,payload
    mov x4,#65536
    str x4,[sp,#-16]!
    mov x2,sp
    mov x3,#scene
    blr x16
    cmp w0,#1
    b.ne failed
    mov x0,#scene
    mov x1,#65536
    mov x2,#5
    mov x8,#226                   // mprotect: readable and executable
    svc #0
    cbnz x0,failed
    ldr x0,[sp,#16]
    mov x1,x19
    mov x2,#scene
    br x2
failed:
    mov w0,#1
    mov w8,#93
    svc #0
payload:
    .incbin "build/arm/scene.br"
payloadEnd:
.balign 8
split:
    .quad 0
dynamic:
    .quad 1,libc-strings
    .quad 1,sdl-strings
    .quad 1,brotli-strings
    .quad 4,base+hash-image
    .quad 5,base+strings-image
    .quad 6,base+symbols-image
    .quad 7,base+relocation-image
    .quad 8,24
    .quad 9,24
    .quad 10,stringsEnd-strings
    .quad 11,24
    .quad 0,0
endImage:
