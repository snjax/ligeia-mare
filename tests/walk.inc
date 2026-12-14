; Drive the actual movement code and capture paired views at the same time.
    [section .bss]
testKeys: resb 256
    [section .text]
    mov r13d,testKeys
    mov byte [r13+26],1             ; W
    mov r14d,8
.step:
    movss xmm7,[maxdt]
    call move
    dec r14d
    jnz .step
    cmp byte [U(nextMark)],2
    jne fail
    cmp dword [marks+12],0          ; left and right in sequence
    jge fail
    cmp dword [marks+28],0
    jle fail
    mov byte [r13+26],0
    call reset
    call jump
    mov byte [U(pause)],1
    movss xmm7,[maxdt]
    call move
    mov byte [U(pause)],0
    cmp byte [U(mode)],1
    jne fail
    mov r14d,27
.flight:
    movss xmm7,[maxdt]
    call move
    dec r14d
    cmp r14d,17                    ; at t = 1 s
    jne .advance
    cmp dword [U(alt)],__?float32?__(2.12)
    jb fail
    cmp dword [U(alt)],__?float32?__(2.13)
    ja fail
    call jump                       ; no second takeoff during the arc
    cmp byte [U(nextMark)],2
    jne fail
.advance:
    test r14d,r14d
    jnz .flight
    cmp byte [U(mode)],0
    jne fail
    cmp byte [U(nextMark)],4
    jne fail
    mov rax,[touchDown]
    cmp [U(strike)],rax
    jne fail
    ; Fresh, expired, and the corresponding two pristine references.
.capture:
    cmp r14d,4
    je quit
    cmp r14d,2
    jne .view
    call reset
.view:
    mov eax,[negLim]
    mov [U(pitch)],eax
    mov eax,[one]
    mov [U(lens)],eax
    test r14b,1
    jz .fresh
    mov eax,[lifetime]
.fresh:
    mov [U(time)],eax
    inc r14d
