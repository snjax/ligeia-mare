; The 8 KiB edition compresses the static Titan program and its shader
; together. Only the first page contains instructions. Switch it from RW
; to RX after decompression, leaving simulation data and stack non-executable.
bits 64
default rel
global _start
extern dlsym
section .text align=1
_start:
    mov r14,[dlsym wrt ..got]
    xor edi,edi
    mov esi,decoder
    call r14
    test rax,rax
    jz .error
    push rax                     ; stack alignment
    push 65536
    mov edi,packedSize
    mov esi,packed
    mov rdx,rsp
    mov ecx,scene
    call rax
    pop rcx
    pop rdx
    dec eax
    jne .error
    mov edi,scene
    mov esi,4096
    push 5
    pop rdx
    mov al,10                    ; mprotect(RX)
    syscall
    test eax,eax
    jnz .error
    jmp rdi
.error:
    push 1
    pop rdi
    push 60
    pop rax                      ; exit
    syscall
decoder: db "BrotliDecoderDecompress",0
packed: incbin "build/demo.br"
packedSize equ $-packed
section .bss align=4096
scene: resb 0x50000
