; Cache the shader's own land() on a 16 m patch. The offscreen pass is
; needed only on first contact or after leaving that patch. Red and green
; carry the signed height in units of 1/512 m. No per-frame GPU readback.
section .rodata
align 16
grid: dd 8.,8.,0.,0.
unit: dd 0.001953125
section .data
origin: dd 1.0e9,0.
section .bss
patch: resd 128*128
section .text
ground:
    movq xmm0,[rbx]
    movq xmm1,[origin]
    subps xmm0,xmm1
    mulps xmm0,[grid]
    cvtps2dq xmm0,xmm0
    movq rax,xmm0
    mov ecx,eax
    shr rax,32
    add eax,64
    add ecx,64
    mov edx,eax
    or edx,ecx
    cmp edx,128
    jae .refresh
    shl eax,7
    add eax,ecx
.height:
    movsx eax,word [patch+rax*4]
    cvtsi2ss xmm1,eax
    mulss xmm1,[unit]
    movss [U(bed)],xmm1
    ret
.refresh:
    ; Called from move or jump with aligned stack. Preserve live motion
    ; registers across GL. The regular pass redraws the entire back buffer.
    sub rsp,512
    fxsave [rsp]
    mov rax,[rbx]
    mov [origin],rax
    xor byte [U(alt)+3],128
    mov edx,128
    mov ecx,edx
    call draw
    xor byte [U(alt)+3],128
    xor edi,edi
    xor esi,esi
    mov edx,128
    mov ecx,edx
    mov r8d,0x1908
    mov r9d,0x1401
    push 0
    push patch
    invoke glReadPixels
    add rsp,16
    fxrstor [rsp]
    add rsp,512
    mov eax,64*128+64
    jmp .height
