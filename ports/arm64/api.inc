// SDL functions, then context-specific GL functions. The two adjacent
// NUL-terminated string lists determine the slots in the table at x20.
.set slot,0
.macro imports groups:vararg
.irp name,\groups
    .equ slot_\name,slot
    .set slot,slot+8
    .asciz "\name"
.endr
.endm
.macro call name
    ldr x16,[x20,#slot_\name]
    blr x16
.endm
.macro axis reg,plus,minus
    ldrb w1,[x22,#\plus]
    ldrb w2,[x22,#\minus]
    sub w1,w1,w2
    scvtf s\reg,w1
.endm
.section .rodata
names:
    imports exit,puts,SDL_SetMainReady,SDL_Init
#ifdef APPLE
    imports SDL_GL_SetAttribute
#endif
    imports SDL_CreateWindow,SDL_GL_CreateContext,SDL_GL_GetProcAddress
    imports SDL_GL_SetSwapInterval,SDL_GL_SwapWindow,SDL_GL_GetDrawableSize
    imports SDL_InitSubSystem,SDL_GetKeyboardState,SDL_GetTicks,SDL_OpenAudio
    imports SDL_PauseAudio,SDL_CloseAudio,SDL_PollEvent,SDL_Delay,SDL_GetError
    imports SDL_SetRelativeMouseMode,SDL_GetRelativeMouseState,SDL_SetWindowTitle
    imports SDL_SetWindowFullscreen,SDL_Quit,SDL_sinf,SDL_cosf
    .byte 0
#ifdef APPLE
    imports glGenTextures,glBindTexture,glGetUniformLocation,glDrawArrays
    imports glGenVertexArrays,glBindVertexArray,glCreateProgram,glCreateShader
    imports glShaderSource,glCompileShader,glAttachShader,glLinkProgram
#else
    imports glCreateShaderProgramv,glRecti
#endif
    imports glGetProgramiv,glGetProgramInfoLog,glUseProgram
    imports glTexParameteri,glTexImage2D
    imports glViewport,glUniform4fv,glReadPixels
    .byte 0
#ifdef APPLE
uniform: .asciz "O"
#endif
paused_title: .ascii "[PAUSE]  "
title: .asciz "TITAN  /  Ligeia Mare"
#ifdef APPLE
vertex: .asciz "#version 410 core\nvoid main(){int i=gl_VertexID;gl_Position=vec4((i&1)*4-1,(i&2)*2-1,0,1);}"
fragment: .incbin "build/core.min.frag"
#else
fragment: .incbin "build/sky.frag"
#endif
    .byte 0

// Offsets 0..1135 match v[71] in scene.frag. Private state follows.
.equ strike,1136
.equ seed,1144
.equ last_pcm,1148
.equ location,1152
.equ grab,1156
.equ full,1160
.equ pause,1164
.equ mode,1168
.equ jump,1172
.equ jump_y,1176
.equ velocity,1180
.equ cursor,1184
.equ origin,1192
.equ event,1200
.equ voices,1264
