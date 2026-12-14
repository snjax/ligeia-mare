; Deliberately stop the dummy audio device after it has supplied PCM.
; The regular event loop must keep drawing and recover without user input.
    [section .bss]
    .frozenSeed: resd 1
    .frozenTime: resd 1
    [section .text]
    cmp dword [U(lastPCM)],-1
    je fail
    cmp dword [.frozenSeed],0
    jne .monitor
    cmp dword [seed],0
    je .normal
    mov edi,1
    invoke SDL_PauseAudio
    mov eax,[seed]
    mov [.frozenSeed],eax
    mov eax,[U(time)]
    mov [.frozenTime],eax
    jmp .normal
.monitor:
    mov eax,[seed]
    cmp eax,[.frozenSeed]
    je .normal
    mov eax,[U(time)]
    cmp eax,[.frozenTime]          ; positive float bits sort like integers
    jbe fail
    jmp quit
.normal:
