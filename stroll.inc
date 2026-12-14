; Offline, 600 frames at 30 Hz. Feed the real movement and sound code the
; same W, X, reset and jump sequence as in the interactive version.
    [section .bss]
keys:   resb 256
    [section .rodata]
tick:   dd 0.033333333
rush:   dd 0.11
angle:  dd -0.524
look:   dd 0.026
closer: dd 0.0048
inspect:dd 0.66
    [section .text]
    mov r13d,keys
    xor r14d,r14d
    mov eax,[one]
    mov [U(lens)],eax
.capture:
    cmp r14d,600
    jae quit
    mov dword [U(track)],0
    cmp r14d,195
    jae .leap
    cmp r14d,102
    setb [keys+26]
    cmp r14d,72
    jb .advance
    mov dword [U(track)],-1
    cmp r14d,112
    jb .advance
    jmp .inspect
.leap:
    jne .forward
    call reset
    mov eax,[one]
    mov [U(lens)],eax
    mov eax,[angle]
    mov [U(pitch)],eax
.forward:
    cmp r14d,312
    setb [keys+26]
    cmp r14d,247
    jne .down
    call jump
.down:
    cmp r14d,275
    jb .advance
    movss xmm0,[U(pitch)]
    subss xmm0,[look]
    maxss xmm0,[negLim]
    movss [U(pitch)],xmm0
    cmp r14d,330
    jb .advance
.inspect:
    movss xmm0,[U(lens)]
    subss xmm0,[closer]
    maxss xmm0,[inspect]
    movss [U(lens)],xmm0
.advance:
    movss xmm7,[tick]
    movaps xmm0,xmm7
    cmp r14d,410
    jb .play
    movss xmm0,[rush]
.play:
    addss xmm0,[U(time)]
    movss [U(time)],xmm0
    call move
    inc r14d
