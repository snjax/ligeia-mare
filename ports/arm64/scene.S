#include "api.inc"
// Ligeia Mare, native AArch64. Both hosts enter with argc in x0 and
// dlsym in x1. All code, names, constants and GLSL are PC-relative.
// x19 = shader inputs and simulation, x20 = imports, x21 = SDL window,
// x22 = keys, x23 = scene ms, x24 = audio check, x25 = last ticks,
// x28 = 128 KiB workspace first used for RG noise, then terrain heights.
.text
.global arm_scene
arm_scene:
    mov x27,x0
    mov x26,x1
    sub sp,sp,#33,lsl #12
    add x19,sp,#64
    add x20,x19,#1536
    add x28,sp,#1,lsl #12
    mov x0,sp
1:  stp xzr,xzr,[x0],#16
    cmp x0,x28
    b.lo 1b
    adr x23,names
    mov x24,x20
    bl lookup
    call SDL_SetMainReady
    mov w0,#32
    call SDL_Init
    cbnz w0,error
#ifdef APPLE
    // OpenGL 4.1 core. Match the OpenGL profile used on Intel Macs.
    mov w0,#17
    mov w1,#4
    call SDL_GL_SetAttribute
    mov w0,#18
    mov w1,#1
    call SDL_GL_SetAttribute
    mov w0,#21
    mov w1,#1
    call SDL_GL_SetAttribute
#endif
    adr x0,title
    mov w1,#0x2fff0000
    mov w2,w1
    mov w3,#1280
    mov w4,#720
    cmp w27,#1
    b.eq 1f
    mov w3,#160
    mov w4,#90
1:  mov w5,#34
    call SDL_CreateWindow
    cbz x0,error
    mov x21,x0
    call SDL_GL_CreateContext
    cbz x0,error
    mov x26,xzr
    bl lookup
    mov x0,xzr
    call SDL_GL_SetSwapInterval
#ifdef APPLE
    mov w0,#1
    add x1,x19,#event
    call glGenVertexArrays
    ldr w0,[x19,#event]
    call glBindVertexArray
    call glCreateProgram
    mov w25,w0
    adr x0,fragment
    adr x1,vertex
    stp x0,x1,[sp,#16]
    mov w26,#1
1:  mov w0,#0x8b30
    add w0,w0,w26
    call glCreateShader
    mov w27,w0
    mov w1,#1
    add x2,sp,#16
    add x2,x2,x26,lsl #3
    mov x3,xzr
    call glShaderSource
    mov w0,w27
    call glCompileShader
    mov w0,w25
    mov w1,w27
    call glAttachShader
    subs w26,w26,#1
    b.ge 1b
    mov w0,w25
    call glLinkProgram
    mov w0,w25
#else
    mov w0,#0x8b30
    mov w1,#1
    adr x2,fragment
    str x2,[sp,#16]
    add x2,sp,#16
    call glCreateShaderProgramv
    mov w25,w0
#endif
    mov w1,#0x8b82
    add x2,x19,#event
    call glGetProgramiv
    ldr w0,[x19,#event]
    cbnz w0,1f
    mov w0,w25
    mov w1,#65536
    mov x2,xzr
    mov x3,x28
    call glGetProgramInfoLog
    mov x0,x28
    b report
1:  mov w0,w25
#ifdef APPLE
    adr x1,uniform
    call glGetUniformLocation
    str w0,[x19,#location]
#endif
    mov w0,w25
    call glUseProgram
#ifdef APPLE
    mov w0,#1
    add x1,x19,#event
    call glGenTextures
    mov w0,#0xde1
    ldr w1,[x19,#event]
    call glBindTexture
#endif
    mov w0,#0xde1
    mov w1,#0x2801
    mov w2,#0x2601
    call glTexParameteri
    ldr w1,mult
    ldr w2,increment
    mov w0,wzr
    mov w3,#32768
    mov x4,x28
1:  madd w0,w0,w1,w2
    rev w0,w0
    str w0,[x4],#4
    subs w3,w3,#1
    b.ne 1b
    mov w0,#0xde1
    mov w1,wzr
    mov w2,#0x822b
    mov w3,#256
    mov w4,w3
    mov w5,wzr
    mov w6,#0x8227
    mov w7,#0x1401
    str x28,[sp]
    call glTexImage2D

    bl reset
    bl frame
    mov w0,#16
    call SDL_InitSubSystem
    mov x0,xzr
    call SDL_GetKeyboardState
    mov x22,x0
    call SDL_GetTicks
    mov w25,w0
open_audio:
    mov w24,w25
    ldr x0,audio_format
    mov w1,#1024
    adr x2,synth
    stp x0,x1,[sp,#16]
    stp x2,x19,[sp,#32]
    add x0,sp,#16
    mov x1,xzr
    call SDL_OpenAudio
    cbnz w0,poll
    mov w0,wzr
    call SDL_PauseAudio
poll:
    mov w26,#96
events:
    subs w26,w26,#1
    b.eq animate
    add x0,x19,#event
    call SDL_PollEvent
    cbz w0,animate
    ldr w0,[x19,#event]
    cmp w0,#0x100
    b.eq quit
    cmp w0,#0x401
    b.ne 1f
    ldrb w0,[x19,#event+16]
    cmp w0,#1
    b.ne events
    ldr w0,[x19,#grab]
    eor w0,w0,#1
    str w0,[x19,#grab]
    call SDL_SetRelativeMouseMode
    b events
1:  cmp w0,#0x300
    b.ne events
    ldrb w0,[x19,#event+13]
    cbnz w0,events
    ldr w0,[x19,#event+16]
    cmp w0,#41
    b.eq quit
    cmp w0,#44
    b.ne 1f
    ldr w1,[x19,#mode]
    ldr w2,[x19,#pause]
    orr w1,w1,w2
    cbnz w1,events
    str w0,[x19,#jump]
    b events
1:  cmp w0,#10
    b.ne 1f
    ldr w1,[x19,#mode]
    cmp w1,#2
    b.ne events
    bl stand
    b events
1:  cmp w0,#21
    b.ne 1f
    bl reset
    b set_title
1:  cmp w0,#19
    b.ne 1f
    ldr w0,[x19,#pause]
    eor w0,w0,#1
    str w0,[x19,#pause]
set_title:
    ldr w0,[x19,#pause]
    adr x1,title
    adr x2,paused_title
    cmp w0,#0
    csel x1,x1,x2,eq
    mov x0,x21
    call SDL_SetWindowTitle
    b events
1:  cmp w0,#25
    b.ne 1f
    ldr w0,[x19,#28]
    mov w1,#0x3f800000
    eor w0,w0,w1
    str w0,[x19,#28]
    b events
1:  cmp w0,#43
    b.ne 1f
    ldr w0,[x19,#92]
    ldr w1,longitude2
    eor w0,w0,w1
    str w0,[x19,#92]
    b events
1:  cmp w0,#9
    b.ne events
    ldr w1,[x19,#full]
    mov w0,#0x1001
    eor w1,w1,w0
    str w1,[x19,#full]
    mov x0,x21
    call SDL_SetWindowFullscreen
    b events

animate:
    add x0,x19,#event
    add x1,x0,#4
    call SDL_GetRelativeMouseState
    axis 1,29,27
    str s1,[x19,#88]
    fmov s2,#1.0
    ldr s3,zoom
    and w0,w0,#4
    ldrb w1,[x22,#29]
    orr w0,w0,w1
    cmp w0,#0
    fcsel s2,s2,s3,eq
    str s2,[x19,#24]
    call SDL_GetTicks
    sub w1,w0,w25
    mov w25,w0
    ucvtf s8,w1
    ldr s0,millis
    ldr s2,max_dt
    fmul s8,s8,s0
    fmin s8,s8,s2
    ldr w0,[x19,#pause]
    cbnz w0,1f
    ldrb w0,[x22,#23]
    cbz w0,2f
    add x1,x1,x1,lsl #3
2:  add x23,x23,x1
    ucvtf s1,x23
    fmul s1,s1,s0
    str s1,[x19,#12]
1:  axis 0,79,80
    axis 1,82,81
    fmul s0,s0,s8
    fmul s1,s1,s8
    ldr w0,[x19,#grab]
    cbz w0,1f
    ldr d2,[x19,#event]
    scvtf v2.2s,v2.2s
    ldr s3,sensitivity
    fmadd s0,s2,s3,s0
    mov s2,v2.s[1]
    fmsub s1,s2,s3,s1
1:  ldp s2,s3,[x19,#16]
    ldr s4,[x19,#24]
    fmadd s0,s0,s4,s2
    fmadd s1,s1,s4,s3
    ldr s4,limit
    fmin s1,s1,s4
    fneg s4,s4
    fmax s1,s1,s4
    stp s0,s1,[x19,#16]
    bl move
    bl frame
    call SDL_GetTicks
    sub w0,w0,w25
    mov w1,#11
    subs w0,w1,w0
    b.le 1f
    call SDL_Delay
1:  sub w0,w25,w24
    cmp w0,#2000
    b.lo poll
    mov w24,w25
    ldr w0,[x19,#seed]
    ldr w1,[x19,#last_pcm]
    str w0,[x19,#last_pcm]
    cmp w0,w1
    b.ne poll
    call SDL_CloseAudio
    b open_audio

// SDL is linked normally. Use the context to resolve all GL functions.
lookup:
    mov x25,x30
1:  cbz x26,2f
#ifdef APPLE
    mov x0,#-2
#else
    mov x0,xzr
#endif
    mov x1,x23
    blr x26
    b 3f
2:  mov x0,x23
    call SDL_GL_GetProcAddress
3:  cbnz x0,4f
    mov x0,x23
    b report
4:  str x0,[x24],#8
5:  ldrb w0,[x23],#1
    cbnz w0,5b
    ldrb w0,[x23]
    cbnz w0,1b
    add x23,x23,#1
    ret x25
error:
    call SDL_GetError
report:
    call puts
    mov w26,#1
    b finish
quit:
    mov w26,wzr
finish:
    call SDL_Quit
    mov w0,w26
    call exit

reset:
    mov x23,xzr
    mov x0,x19
1:  stp xzr,xzr,[x0],#16
    sub x1,x0,x19
    cmp x1,#1136
    b.lo 1b
    str xzr,[x19,#strike]
    str wzr,[x19,#pause]
    str wzr,[x19,#jump]
    str wzr,[x19,#cursor]
    ldr d0,initial
    str d0,[x19]
    ldr d0,initial_yaw
    str d0,[x19,#16]
    fmov s0,#1.0
    stp s0,s0,[x19,#24]
    mov w1,#0x4e800000
    str w1,[x19,#origin]
stand:
    str wzr,[x19,#mode]
    str xzr,[x19,#104]
    ldr s0,eye
    str s0,[x19,#8]
    fmov s0,#0.5
    ldr s1,stance
    stp s0,s1,[x19,#96]
    ret

// s0 in radians. Return cosine in s0 and sine in s1.
trig:
    str x30,[sp,#48]
    str s0,[sp,#56]
    call SDL_sinf
    str s0,[sp,#60]
    ldr s0,[sp,#56]
    call SDL_cosf
    ldr s1,[sp,#60]
    ldr x30,[sp,#48]
    ret

// Eccentric orbit, observer parallax and Sun at summer declination.
frame:
    mov x27,x30
    ldr s8,[x19,#12]
    ldr s0,rate
    fmul s9,s8,s0
    ldr s0,phase
    fadd s0,s9,s0
    bl trig
    fmov s2,#1.0
    ldr s3,ecc
    fmsub s2,s0,s3,s2
    ldr s3,radius
    fdiv s3,s3,s2
    str s3,[x19,#44]
    ldr s3,parallax
    fdiv s10,s3,s2
    ldr s0,longitude
    ldr s11,[x19,#92]
    fadd s0,s0,s11
    ldr s2,twice_ecc
    fmsub s0,s1,s2,s0
    bl trig
    ldr s12,cos_lat
    ldr s13,sin_lat
    fneg s2,s13
    fmul s2,s2,s0
    fnmsub s3,s0,s12,s10
    stp s2,s3,[x19,#32]
    str s1,[x19,#40]
    ldr s0,noon
    fadd s0,s0,s9
    fadd s0,s0,s11
    bl trig
    ldr s2,cos_dec
    ldr s3,sin_dec
    fmul s0,s0,s2
    fmul s1,s1,s2
    fmul s4,s12,s3
    fmsub s4,s0,s13,s4
    fmul s5,s13,s3
    fmadd s5,s0,s12,s5
    stp s4,s5,[x19,#48]
    str s1,[x19,#56]

    ldr s0,front
    fmul s0,s8,s0
    call SDL_cosf
    fmov s9,#0.5
    fmsub s9,s0,s9,s9
    ldr s0,drift
    fmul s0,s8,s0
    call SDL_sinf
    ldr s10,fine
    fmadd s9,s0,s10,s9
    str s9,[x19,#64]
    ldr s1,dry
    fsub s1,s9,s1
    fmov s2,#4.0
    fmul s1,s1,s2
    fmov s2,#1.0
    fmin s1,s1,s2
    fmov s2,wzr
    fmax s1,s1,s2
    str s1,[x19,#60]
    ldr s0,gust
    fmul s0,s8,s0
    call SDL_sinf
    fmadd s0,s0,s10,s9
    ldr s1,quiet
    fadd s0,s0,s1
    str s0,[x19,#68]
    ldr s0,swell
    fmul s0,s8,s0
    call SDL_sinf
    fmadd s0,s0,s10,s10
    str s0,[x19,#72]

    mov x0,x21
    add x1,x19,#80
    add x2,x1,#4
    call SDL_GL_GetDrawableSize
    ldp w2,w3,[x19,#80]
    ldr d0,[x19,#80]
    scvtf v0.2s,v0.2s
    str d0,[x19,#80]
    bl draw
    mov x0,x21
    mov x30,x27
    ldr x16,[x20,#slot_SDL_GL_SwapWindow]
    br x16
draw:
    str x30,[sp,#8]
    mov w0,wzr
    mov w1,wzr
    call glViewport
    ldr w0,[x19,#location]
    mov w1,#71
    mov x2,x19
    call glUniform4fv
#ifdef APPLE
    mov w0,#4
    mov w1,wzr
    mov w2,#3
    ldr x30,[sp,#8]
    ldr x16,[x20,#slot_glDrawArrays]
#else
    mov w0,#-1
    mov w1,#-1
    mov w2,#1
    mov w3,#1
    ldr x30,[sp,#8]
    ldr x16,[x20,#slot_glRecti]
#endif
    br x16

#include "walk.inc"
#include "synth.inc"

.balign 8
audio_format: .word 48000,0x28120
mult:         .word 1664525
increment:    .word 1013904223
initial:      .float -0.82,0
initial_yaw:  .float 0.161,-0.035
eye:          .float 1.45
millis:       .float 0.001
max_dt:       .float 0.1
limit:        .float 1.563
sensitivity:  .float 0.0021
zoom:         .float 0.225
sin_lat:      .float 0.97437006
cos_lat:      .float 0.22495105
sin_dec:      .float 0.25881905
cos_dec:      .float 0.96592583
noon:         .float 1.988
rate:         .float 0.012
phase:        .float -0.30
longitude:    .float 1.556
longitude2:   .float 0.212
ecc:          .float 0.029
twice_ecc:    .float 0.058
parallax:     .float 0.00210736
radius:       .float 0.049322
front:        .float 0.075
drift:        .float 0.147
gust:         .float 0.69
swell:        .float 1.915
fine:         .float 0.12
dry:          .float 0.72
quiet:        .float 0.42
