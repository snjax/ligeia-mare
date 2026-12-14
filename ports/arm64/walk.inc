// s8 = camera time step. Hold movement and yaw across occasional GL calls
// in the low 64 bits of the callee-saved vector registers.
move:
    mov x27,x30
    ldr s0,[x19,#16]
    bl trig
    fmov s9,s0
    fmov s10,s1
    ldrb w4,[x22,#225]
    axis 2,8,20
    cbz w1,1f
    mov w0,#2
    str w0,[x19,#mode]
    str xzr,[x19,#104]
1:  ldr w26,[x19,#mode]
    cmp w26,#2
    b.ne 2f
    ldr s3,fly
    cbz w4,1f
    fmov s4,#9.0
    fmul s3,s3,s4
1:  fmul s3,s8,s3
    ldr s4,[x19,#8]
    fmadd s2,s2,s3,s4
    ldr s4,floor_y
    fmax s2,s2,s4
    ldr s4,ceiling
    fmin s2,s2,s4
    str s2,[x19,#8]
    b 3f
2:  ldr w0,[x19,#pause]
    cbnz w0,move_done
    adr x0,pace
    add x0,x0,x4,lsl #3
    ldp s3,s12,[x0]
    fmul s3,s3,s8
3:  axis 0,26,22
    axis 1,7,4
    fmul s4,s0,s0
    fmadd s4,s1,s1,s4
    fsqrt s4,s4
    fmov s5,#1.0
    fmin s11,s4,s5
    fmax s4,s4,s5
    fmul s11,s11,s3
    fdiv s3,s3,s4
    fmul s4,s1,s9
    fmadd s4,s0,s10,s4
    fmul s5,s0,s9
    fmsub s5,s1,s10,s5
    ldp s6,s7,[x19]
    fmadd s4,s4,s3,s6
    fmadd s5,s5,s3,s7
    stp s4,s5,[x19]
    cmp w26,#2
    b.eq move_done

    // Cache the same 16 m square, 1/8 m grid as ground.inc on x86.
    ldr d0,[x19]
    ldr d1,[x19,#origin]
    fsub v1.2s,v0.2s,v1.2s
    fmov v2.2s,#8.0
    fmul v1.2s,v1.2s,v2.2s
    fcvtns v1.2s,v1.2s
    movi v2.2s,#64
    add v1.2s,v1.2s,v2.2s
    fmov w0,s1
    umov w1,v1.s[1]
    orr w2,w0,w1
    cmp w2,#128
    b.lo cached
    str d0,[x19,#origin]
    ldr s0,[x19,#8]
    fneg s13,s0
    str s13,[x19,#8]
    mov w2,#128
    mov w3,#128
    bl draw
    fneg s13,s13
    str s13,[x19,#8]
    mov w0,wzr
    mov w1,wzr
    mov w2,#128
    mov w3,#128
    mov w4,#0x1908
    mov w5,#0x1401
    mov x6,x28
    call glReadPixels
    mov w0,#64
    mov w1,#64
cached:
    add w0,w0,w1,lsl #7
    add x0,x28,x0,lsl #2
    ldrsh w0,[x0]
    scvtf s13,w0,#9
    ldr w0,[x19,#jump]
    str wzr,[x19,#jump]
    fmov s0,wzr
    fmax s14,s13,s0
    ldr s1,depth_limit
    fcmp s13,s1
    cset w1,ge
    cmp w1,#0
    csel w0,w0,wzr,ne
    cbnz w26,in_air
    cbz w0,walking
    str s14,[x19,#jump_y]
    ldr s1,gravity
    str s1,[x19,#velocity]
    mov w26,#1
    str w26,[x19,#mode]
    ldr d0,push_off
    bl pair
    b in_air
walking:
    cbnz w1,1f
    fmov s11,wzr
1:  ldr s0,[x19,#96]
    fdiv s2,s11,s12
    fadd s0,s0,s2
    fmov s1,#1.0
    fcmp s0,s1
    b.lt 2f
    fsub s0,s0,s1
    ldr d1,foot
    ldr w0,[x19,#100]
    tbz w0,#31,3f
    rev64 v1.2s,v1.2s
3:  str d1,[x19,#strike]
    bl plant
2:  str s0,[x19,#96]
    b blend
in_air:
    fmov s11,wzr
    ldr s1,[x19,#velocity]
    ldr s2,gravity
    fmul s2,s2,s8
    fsub s1,s1,s2
    str s1,[x19,#velocity]
    fmov s3,#0.5
    fmadd s1,s2,s3,s1
    ldr s0,[x19,#jump_y]
    fmadd s0,s1,s8,s0
    str s0,[x19,#jump_y]
    fsub s0,s0,s14
    fcmp s0,#0.0
    b.le land
    ldr s1,eye
    fadd s0,s0,s1
    str s0,[x19,#8]
blend:
    fmov s0,#1.0
    fmov s1,wzr
    fcmp s11,#0.0
    fcsel s0,s0,s1,gt
    ldp s2,s3,[x19,#104]
    fsub s0,s0,s2
    fmov s4,#10.0
    fmul s4,s4,s8
    fmadd s2,s0,s4,s2
    ldr s4,kick
    fmsub s3,s4,s8,s3
    fmax s3,s3,s1
    stp s2,s3,[x19,#104]
move_done:
    ret x27
land:
    bl stand
    fmov s1,#1.0
    str s1,[x19,#108]
    ldr d0,landing
    mov x30,x27
pair:
    str d0,[x19,#strike]
    mov x15,x30
    bl plant
    mov x30,x15
plant:
    ldr w0,[x19,#cursor]
    add w1,w0,#1
    str w1,[x19,#cursor]
    and w0,w0,#63
    add x0,x19,x0,lsl #4
    ldp s1,s2,[x19]
    ldr s3,[x19,#100]
    fneg s3,s3
    str s3,[x19,#100]
    fmadd s1,s9,s3,s1
    fmsub s2,s10,s3,s2
    stp s1,s2,[x0,#112]
    ldr s1,[x19,#16]
    ldr s2,toe_out
    fmadd s1,s3,s2,s1
    ldr s2,[x19,#12]
    fmov s4,#24.0
    fadd s2,s2,s4
    fcmp s3,#0.0
    fneg s3,s2
    fcsel s2,s2,s3,gt
    stp s1,s2,[x0,#120]
    ret

pace:        .float 1.52,0.76,3.08,1.12
fly:         .float 2.6
floor_y:     .float 0.23
ceiling:     .float 300
gravity:     .float 1.35
depth_limit: .float -0.10
stance:      .float 0.109
toe_out:     .float 0.83
kick:        .float 2.44
foot:        .float 0.82,0.52
push_off:    .float 0.46,0.46
landing:     .float 1.06,1.06
