; Real seconds here, even when T speeds up weather and print erosion.
section .rodata
walkSpeed: dd 1.52, 3.08
stride:    dd 0.76, 1.12
diagonal:  dd 0.70710678
launch:    dd 1.35                ; m/s upward, also g in m/s^2
wade:      dd -0.10
stance:    dd 0.109
toeOut:    dd 0.83
lifetime:  dd 24.
easeRate:  dd 10.
kickRate:  dd 2.44
; Stereo onset, quiet toe-off and the heavier two-boot landing.
foot:      dd 0.82, 0.52
pushOff:   dd 0.46, 0.46
touchDown: dd 1.06, 1.06
section .text
stand:
    xor eax,eax
    mov [U(mode)],eax
    mov [U(gait)],rax
    mov eax,[initial+8]
    mov [U(alt)],eax
    mov eax,[half]
    mov [U(stepPos)],eax
    mov eax,[stance]
    mov [U(side)],eax
    ret

jump:
    mov eax,[U(mode)]
    or eax,[U(pause)]
    jnz .skip
    call ground
    movss xmm0,[U(bed)]
    comiss xmm0,[wade]
    jb .skip
    xorps xmm1,xmm1
    maxss xmm0,xmm1
    movss [U(jumpY)],xmm0
    mov eax,[launch]
    mov [U(velocity)],eax
    inc byte [U(mode)]
    movq xmm1,[pushOff]
    jmp pair
.skip:
    ret

; r13 = scancode array, xmm7 = elapsed seconds (capped at 100 ms).
move:
    movzx edx,byte [r13+225]      ; left Shift
    movaps xmm6,xmm7
    mov al,[r13+8]
    or al,[r13+20]                ; E or Q detaches the camera
    jz .mode
    mov byte [U(mode)],2
    mov qword [U(gait)],0
.mode:
    cmp byte [U(mode)],2
    jne .walk
    mulss xmm7,[speed]
    test edx,edx
    jz .fly
    mulss xmm7,[boost]
.fly:
    axis xmm2,8,20
    addss xmm2,[U(alt)]
    minss xmm2,[ceilY]
    maxss xmm2,[floorY]
    movss [U(alt)],xmm2
    jmp .move
.walk:
    cmp byte [U(pause)],0
    jne .done
    mulss xmm7,[walkSpeed+4*rdx]
    movss xmm8,[stride+4*rdx]
.move:
    axis xmm0,26,22               ; W/S
    axis xmm1,7,4                 ; D/A
    movd eax,xmm0
    movd edx,xmm1
    test eax,eax
    je .straight
    test edx,edx
    je .straight
    mulss xmm0,[diagonal]
    mulss xmm1,[diagonal]
.straight:
    or edx,eax                    ; nonzero for movement on either axis
    jnz .azimuth
    xorps xmm7,xmm7
.azimuth:
    movss [U(mX)],xmm0            ; reuse mouse scratch for forward/right
    movss [U(mY)],xmm1
    fld dword [U(yaw)]
    fsincos
    fld st1
    fmul dword [U(mX)]
    fld st1
    fmul dword [U(mY)]
    faddp st1,st0
    fadd dword [U(camX)]
    fstp dword [U(camX)]
    fmul dword [U(mX)]
    fxch st1
    fmul dword [U(mY)]
    fsubp st1,st0
    fadd dword [U(camZ)]
    fstp dword [U(camZ)]
    movaps xmm5,xmm7
    cmp byte [U(mode)],2
    je .done

    call ground
    ; Bring head motion smoothly in and out. Stop stepping over deep water.
    xorps xmm0,xmm0
    xorps xmm2,xmm2
    movss xmm1,[U(bed)]
    comiss xmm1,[wade]
    jb .blend
    cmp byte [U(mode)],0
    jne .blend
    comiss xmm5,xmm0
    je .blend
    movss xmm2,[one]
.blend:
    movss xmm3,[U(gait)]
    subss xmm2,xmm3
    movss xmm4,[easeRate]
    mulss xmm4,xmm6
    mulss xmm2,xmm4
    addss xmm2,xmm3
    movss [U(gait)],xmm2
    movss xmm3,[U(impact)]
    movss xmm4,[kickRate]
    mulss xmm4,xmm6
    subss xmm3,xmm4
    maxss xmm3,xmm0
    movss [U(impact)],xmm3
    cmp byte [U(mode)],1
    je .air
    comiss xmm1,[wade]
    jb .done
    divss xmm5,xmm8
    addss xmm5,[U(stepPos)]
    comiss xmm5,[one]
    jb .store
    subss xmm5,[one]
    movss [U(stepPos)],xmm5
    movq xmm1,[foot]
    cmp dword [U(side)],0
    jns .strike
    shufps xmm1,xmm1,1
.strike:
    movq [U(strike)],xmm1
    jmp plant
.store:
    movss [U(stepPos)],xmm5
.done:
    ret

.air:
    ; Exact constant-g integration. The foot height is absolute during
    ; flight, so a higher landing surface intercepts the arc earlier.
    movss xmm2,[U(velocity)]
    movss xmm3,[launch]
    mulss xmm3,xmm6
    subss xmm2,xmm3
    movss [U(velocity)],xmm2
    mulss xmm3,[half]
    addss xmm2,xmm3
    mulss xmm2,xmm6
    addss xmm2,[U(jumpY)]
    movss [U(jumpY)],xmm2
    maxss xmm1,xmm0
    subss xmm2,xmm1
    comiss xmm2,xmm0
    jbe .land
    addss xmm2,[initial+8]
    movss [U(alt)],xmm2
    ret
.land:
    call stand
    mov eax,[one]
    mov [U(impact)],eax
    movq xmm1,[touchDown]
pair:
    movq [U(strike)],xmm1
    call plant
plant:
    ; Plant at +/- 10.9 cm across the travel line, with a slight toe-out.
    xor dword [U(side)],0x80000000
    movzx eax,byte [U(nextMark)]
    inc byte [U(nextMark)]
    and eax,63
    shl eax,4
    lea edi,[marks+rax]
    fld dword [U(yaw)]
    fsincos
    fmul dword [U(side)]
    fadd dword [U(camX)]
    fstp dword [rdi]
    fmul dword [U(side)]
    fsubr dword [U(camZ)]
    fstp dword [rdi+4]
    fld dword [U(side)]
    fmul dword [toeOut]
    fadd dword [U(yaw)]
    fstp dword [rdi+8]
    movss xmm0,[U(time)]
    addss xmm0,[lifetime]
    movss [rdi+12],xmm0
    cmp dword [U(side)],0
    jns .done
    or byte [rdi+15],128
.done:
    ret
