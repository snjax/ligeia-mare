; Five four-second shots using the same uniforms as interactive flight.
; Each endpoint is (x, z, height, seconds, yaw, pitch, lens, enhanced view).
    [section .data]
duration: dd 120.
shots:
    dd  0.,0.,1.45,0.,           0.201,-0.035,1.,1.
    dd  0.7,2.7,1.37,4.,         0.135,-0.021,0.88,1.
    dd  2.,3.,1.12,11.,          0.012,0.009,0.282,1.
    dd  2.,5.,1.12,15.,         -0.017,0.008,0.245,1.
    dd  0.32,2.25,0.65,24.,      0.38,-0.235,1.,1.
    dd  0.90,2.80,0.51,28.,      0.36,-0.140,1.,1.
    dd  5.,6.,1.6,40.,           0.155,-0.17,1.,1.
    dd  2.,4.,1.45,44.,          0.11,-0.042,1.,1.
    dd  4.,7.,1.3,76.,           0.032,0.002,0.54,1.
    dd  3.,6.,1.52,80.,         -0.008,0.005,0.48,1.
shotsEnd:
    [section .text]
    mov r13d,shots
    xor r14d,r14d
.capture:
    cmp r13d,shotsEnd
    je quit
    cvtsi2ss xmm0,r14d
    divss xmm0,[duration]
    shufps xmm0,xmm0,0
    %rep 2
    movups xmm1,[r13]
    movups xmm2,[r13+32]
    subps xmm2,xmm1
    mulps xmm2,xmm0
    addps xmm2,xmm1
    movups [rbx],xmm2
    add r13,16
    add rbx,16
    %endrep
    sub rbx,32
    sub r13,32
    inc r14d
    cmp r14d,120
    jne .render
    xor r14d,r14d
    add r13,64
.render:
