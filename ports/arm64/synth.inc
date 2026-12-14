// SDL float stereo callback. NEON lanes are left and right. x0 points at
// the uniform block (userdata). Keep v8..v15 clear for the platform ABI.
synth:
    lsr w2,w2,#3
    cbz w2,silent
    add x3,x0,#voices
    ldp d16,d17,[x3]
    ldp d18,d19,[x3,#16]
    ldp d20,d21,[x3,#32]
    ldp d22,d23,[x3,#48]
    ldr w4,[x0,#seed]
    ldr w5,mult
    ldr w6,increment
    ldr s0,[x0,#68]
    ldr s1,quiet
    fmax s24,s0,s1
    ldr s25,[x0,#60]
    fmov w7,s25
    cbnz w7,1f
    movi v18.2s,#0
    movi v19.2s,#0
1:  ldr s26,fine
    fmul s25,s25,s26
    ldr s1,[x0,#72]
    fmadd s27,s1,s24,s25
    ldr s28,slow
    ldr s29,fast
    ldr s30,damping
    ldr s31,heel_damp
    ldr s5,falloff
    ldr s6,thud
    ldr s7,pitch_range
    add x7,x0,#strike
1:  ldxr x8,[x7]
    stxr w9,xzr,[x7]
    cbnz w9,1b
    cbz x8,sample
    fmov d21,x8
    ldr s23,limit
    fneg s23,s23
    dup v23.2s,v23.s[0]

sample:
    madd w4,w4,w5,w6
    fmov s0,w4
    madd w4,w4,w5,w6
    mov v0.s[1],w4
    scvtf v1.2s,v0.2s,#31
    fsub v2.2s,v1.2s,v16.2s
    fmla v16.2s,v2.2s,v28.s[0]
    fsub v2.2s,v1.2s,v17.2s
    fmla v17.2s,v2.2s,v29.s[0]
    fmul v2.2s,v16.2s,v24.s[0]
    fmla v2.2s,v17.2s,v27.s[0]

    // Rare impacts tune the pitch of the two damped resonators.
    movi v3.2s,#192,lsl #16
    cmhs v3.2s,v3.2s,v0.2s
    dup v4.2s,v29.s[0]
    fmla v4.2s,v1.2s,v7.s[0]
    bit v20.8b,v4.8b,v3.8b
    dup v4.2s,v25.s[0]
    and v4.8b,v4.8b,v3.8b
    fadd v18.2s,v18.2s,v4.2s
    fmls v19.2s,v18.2s,v20.2s
    fmul v19.2s,v19.2s,v30.s[0]
    fmla v18.2s,v19.2s,v20.2s
    fadd v2.2s,v2.2s,v18.2s

    // The low heel pulse is independent of rain and wind.
    ldr s3,millis
    fcmp s21,s3
    b.lt 2f
    fmls v23.2s,v22.2s,v28.s[0]
    fmul v23.2s,v23.2s,v31.s[0]
    fmla v22.2s,v23.2s,v28.s[0]
    fmul v21.2s,v21.2s,v5.s[0]
    fmul v4.2s,v16.2s,v6.s[0]
    fmla v4.2s,v22.2s,v26.s[0]
    fmla v2.2s,v4.2s,v21.2s
2:  str d2,[x1],#8
    subs w2,w2,#1
    b.ne sample
    stp d16,d17,[x3]
    stp d18,d19,[x3,#16]
    stp d20,d21,[x3,#32]
    stp d22,d23,[x3,#48]
    str w4,[x0,#seed]
silent:
    ret
slow:        .float 0.007
fast:        .float 0.077
pitch_range: .float 54
damping:     .float 0.966
heel_damp:   .float 0.9975
falloff:     .float 0.99963
thud:        .float 2.4
