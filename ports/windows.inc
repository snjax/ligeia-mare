; Internal calls use the same register layout as System V. Supply the four
; Win64 register arguments, home space, and up to five stack arguments.
winCall:
    movsx rax,al
    sub rsp,88
    mov [rsp+32],r8
    mov [rsp+40],r9
    movups xmm0,[rsp+96]
    movups [rsp+48],xmm0
    mov r10,[rsp+112]
    mov [rsp+64],r10
    mov r8,rdx
    mov r9,rcx
    mov rcx,rdi
    mov rdx,rsi
    call [functions+128+8*rax]
    add rsp,88
    ret

; SDL invokes this on its audio thread. Preserve Win64 nonvolatile state.
audioWin:
    push rdi
    push rsi
    sub rsp,56
    movaps [rsp],xmm6
    movaps [rsp+16],xmm7
    movaps [rsp+32],xmm8
    mov rsi,rdx
    mov edx,r8d
    call synth
    movaps xmm6,[rsp]
    movaps xmm7,[rsp+16]
    movaps xmm8,[rsp+32]
    add rsp,56
    pop rsi
    pop rdi
    ret
