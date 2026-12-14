// Deterministic AArch64 checks. This entry point needs no device or
// libraries. A flat height cache and heading zero make contacts exact.
#include "../ports/arm64/scene.S"
.text
.global test_start
test_start:
    sub sp,sp,#18,lsl #12
    add x19,sp,#64
    add x20,x19,#1536
    add x22,x20,#1024
    add x28,sp,#4096
    mov x0,sp
    add x1,x28,#16,lsl #12
1:  stp xzr,xzr,[x0],#16
    cmp x0,x1
    b.lo 1b
    adr x0,zero
    adr x1,one
    str x0,[x20,#slot_SDL_sinf]
    str x1,[x20,#slot_SDL_cosf]
    bl flat
    mov w0,#1
    strb w0,[x22,#26]
    mov w24,#8
1:  bl move
    subs w24,w24,#1
    b.ne 1b
    mov w25,#1
    ldr w0,[x19,#cursor]
    cmp w0,#2
    b.ne failed
    ldr w0,[x19,#124]
    tbz w0,#31,failed
    ldr w0,[x19,#140]
    tbnz w0,#31,failed
    ldr s0,[x19,#4]
    fmov s1,#1.0
    fcmp s0,s1
    b.lt failed
    strb wzr,[x22,#26]

    bl flat
    mov w25,#2
    str w25,[x19,#jump]
    mov w24,#10
1:  bl move
    subs w24,w24,#1
    b.ne 1b
    ldr s0,[x19,#8]
    fmov s1,#2.125
    fsub s0,s0,s1
    fabs s0,s0
    ldr s1,millis
    fcmp s0,s1
    b.gt failed
    str w25,[x19,#jump]             // no second takeoff in the air
    mov w24,#17
1:  bl move
    subs w24,w24,#1
    b.ne 1b
    mov w25,#3
    ldr w0,[x19,#mode]
    cbnz w0,failed
    ldr w0,[x19,#cursor]
    cmp w0,#4
    b.ne failed
    ldr x0,[x19,#strike]
    ldr x1,landing
    cmp x0,x1
    b.ne failed

    // Mix a landing with a shower. Both channels must remain finite
    // throughout the buffer and the strike must be consumed exactly once.
    mov w25,#4
    fmov s0,#1.0
    str s0,[x19,#60]
    mov x0,x19
    mov x1,x28
    mov w2,#65536
    bl synth
    ldr x0,[x19,#strike]
    cbnz x0,failed
    ldr w0,[x19,#seed]
    cbz w0,failed
    mov w1,#8192
    mov w2,wzr
1:  ldp w3,w4,[x28],#8
    eor w5,w3,w4
    orr w2,w2,w5
    orr w6,wzr,#0x7f800000
    and w3,w3,w6
    and w4,w4,w6
    cmp w3,w6
    b.eq failed
    cmp w4,w6
    b.eq failed
    subs w1,w1,#1
    b.ne 1b
    cbz w2,failed
    mov w25,wzr
failed:
    mov w0,w25
    mov w8,#93
    svc #0
flat:
    mov x14,x30
    bl reset
    str xzr,[x19,#origin]
    str wzr,[x19,#16]
    ldr s8,max_dt
    ret x14
zero:
    fmov s0,wzr
    ret
one:
    fmov s0,#1.0
    ret
