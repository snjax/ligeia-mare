; Minimal PE32+ for the x86-64 SDL2 build. File alignment is 512 bytes.
; The image occupies 0x2f0000..0x34ffff. Only one page of the unpacked
; scene changes from writable to executable, as on Linux.
bits 64
default rel
%define BASE 0x2f0000
%define RVA(label) (label-$$+4096)
%define SCENE 0x300000
section .header start=0 vstart=BASE
    db "MZ"
    times 60-($-$$) db 0
    dd 64
    db "PE",0,0
    dw 0x8664,2
    dd 0,0,0
    dw optEnd-opt,0x23              ; executable, fixed, large-address aware
opt:
    dw 0x20b
    db 0,0
    dd 7680,0,0x5d000
    dd entry-BASE,4096
    dq BASE
    dd 4096,512
    dw 6,0,0,0,6,0
    dd 0,0x60000,512,0
    dw 2,0x100                      ; GUI, NX compatible
    dq 0x100000,4096,0x100000,4096
    dd 0,16
    dq 0
    dd imports-BASE,40
    times 10 dq 0
    dd iat-BASE,40
    times 3 dq 0
optEnd:
    db ".text",0,0,0
    dd 7680,4096,7680,512,0,0,0,0x60000020
    db ".bss",0,0,0,0
    dd 0x5d000,12288,0,0,0,0,0,0xc0000080
decoder: db "libbrotlidec.dll",0
fn: db "BrotliDecoderDecompress",0
sdl: db "SDL2.dll",0
    times 512-($-$$) db 0

section .code follows=.header vstart=BASE+4096 align=1
align 8
iat:
exitProcess: dq RVA(exitName)
load:        dq RVA(loadName)
lookup:      dq RVA(lookupName)
protect:     dq RVA(protectName)
    dq 0
imports:
    dd 0,0,0,RVA(kernel),RVA(iat)
    times 5 dd 0
kernel:      db "KERNEL32.dll",0
exitName:    dw 0
             db "ExitProcess",0
loadName:    dw 0
             db "LoadLibraryA",0
lookupName:  dw 0
             db "GetProcAddress",0
protectName: dw 0
             db "VirtualProtect",0
entry:
    sub rsp,40
    mov r14,[lookup]
    mov ecx,decoder
    call [load]
    mov rcx,rax
    mov edx,fn
    call r14
    test rax,rax
    jz error
    mov ecx,packedEnd-packed
    mov edx,packed
    lea r8,[rsp+32]
    mov qword [r8],65536
    mov r9d,SCENE
    call rax
    dec eax
    jnz error
    mov ecx,SCENE
    mov edx,4096
    push 32
    pop r8
    lea r9,[rsp+32]
    call [protect]
    test eax,eax
    jz error
    mov ecx,sdl
    call [load]
    test rax,rax
    jz error
    mov rbp,rax
    mov eax,SCENE
    jmp rax
error:
    push 1
    pop rcx
    call [exitProcess]
packed: incbin "build/windows.br"
packedEnd:
    times 7680-($-$$) db 0
