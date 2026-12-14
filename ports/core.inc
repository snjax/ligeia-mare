; Apple exposes only core contexts above 2.1. A full-screen triangle
; generated from gl_VertexID takes the place of the compatibility quad.
    [section .rodata]
vs: dq vertex
vertex: db "#version 410 core",10,"void main(){int i=gl_VertexID;gl_Position=vec4((i&1)*4-1,(i&2)*2-1,0,1);}",0
uniformName: db "O",0
    [section .bss]
location: resd 1
    [section .text]
    mov edi,1
    mov esi,ev
    invoke glGenVertexArrays
    mov edi,[ev]
    invoke glBindVertexArray
    invoke glCreateProgram
    mov ebp,eax
    mov r13d,0x8b31
.compile:
    mov edi,r13d
    invoke glCreateShader
    mov r14d,eax
    mov edi,eax
    mov esi,1
    mov edx,src
    test r13b,1
    jz .fragment
    mov edx,vs
.fragment:
    xor ecx,ecx
    invoke glShaderSource
    mov edi,r14d
    invoke glCompileShader
    mov edi,ebp
    mov esi,r14d
    invoke glAttachShader
    dec r13d
    cmp r13d,0x8b30
    je .compile
    mov edi,ebp
    invoke glLinkProgram
    mov edi,ebp
    mov esi,uniformName
    invoke glGetUniformLocation
    mov [location],eax
    mov edi,1
    mov esi,ev
    invoke glGenTextures
    mov edi,0xde1
    mov esi,[ev]
    invoke glBindTexture
    mov eax,ebp
