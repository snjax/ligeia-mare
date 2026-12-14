// arm64 Darwin entry. The shared, position-independent scene follows.
.text
.globl _main
_main:
    adrp x1,_dlsym@GOTPAGE
    ldr x1,[x1,_dlsym@GOTPAGEOFF]
    .incbin "build/arm/mac.bin"
