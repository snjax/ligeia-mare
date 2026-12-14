; TITAN / Ligeia Mare                                      NASM, SysV AMD64
; One fullscreen quad, no asset files. See intro.asm for the tiny build.
bits 64
default rel
global _start

; A single lookup table avoids an ELF relocation and symbol record for every
; GL and SDL call. The normal dynamic loader still loads all four libraries.
%ifndef TINY
extern dlsym
%endif
%include "ports/api.inc"

%ifdef CHECK_AUDIO
    %define W 320
    %define H 180
%else
    %define W 1280
    %define H 720
%endif
%ifdef CAPTURE
    %undef W
    %undef H
    %if (CAPTURE % 16) != 0
        %error Capture width must be a multiple of 16
    %endif
    %define W CAPTURE
    %define H (W*9/16)
%endif

section .rodata
holdTitle: db "[PAUSE]  "
title:  db "TITAN  /  Ligeia Mare",0
src:    dq shader
section .data
spec:   dd 48000
        dw 0x8120                 ; AUDIO_F32SYS
        db 2,0
        dw 1024,0
        dd 0
%ifdef WIN
        dq audioWin,0
%else
        dq synth,0
%endif
section .rodata
initial: dd -0.82,0.,1.45,0.         ; x, z, height above surface, simulation time
         dd 0.161,-0.035          ; yaw, pitch
one:    dd 1.
ms:     dd 0.001
maxdt:  dd 0.1
limit:  dd 1.563
negLim: dd -1.563
sens:   dd 0.0021
speed:  dd 2.6                    ; survey camera
boost:  dd 9.
floorY: dd 0.23
ceilY:  dd 300.
zoom:   dd 0.225
; Planetocentric latitude 77 N. Positive hour angle points west.
sinLat: dd 0.97437006
cosLat: dd 0.22495105
sdecl:  dd 0.25881905              ; summer, solar declination +15 degrees
cdecl:  dd 0.96592583
noon:   dd 1.988
rate:   dd 0.012
phase:  dd -0.30
lon:    dd 1.556
ecc:    dd 0.029
twoE:   dd 0.058
par:    dd 0.00210736              ; R_Titan / a
size:   dd 0.049322                 ; R_equator / a
front:  dd 0.075
drift:  dd 0.147
gust:   dd 0.69
swell:  dd 1.915
half:   dd 0.5
small:  dd 0.12
dry:    dd 0.72
four:   dd 4.
quiet:  dd 0.42
filt1:  dd 0.007
filt2:  dd 0.077
pitchRange: dd 54.
damp:   dd 0.966
norm:   dd 4.656612873e-10
soleDamp:  dd 0.9975
falloff:   dd 0.99963
thud:      dd 2.4
%ifdef TINY
section .scene progbits alloc noexec nowrite align=1
shader:
%ifdef CORE
    incbin "build/core.min.frag"
%else
    incbin "build/sky.frag"
%endif
        db 0
%else
packed:
%ifdef CHECK_HILLS
    incbin "build/hills.br"
%else
    %ifdef CORE
        incbin "build/core.br"
    %else
        incbin "build/sky.br"
    %endif
%endif
packedSize equ $-packed
%endif
section .names progbits alloc noexec nowrite align=1
importsStart:
%ifdef PORT
section .gl progbits alloc noexec nowrite align=1
glNames:
%endif

section .bss
alignb 16
; Small motion state lives within a signed byte of the uniform block.
strike:  resq 1                    ; aligned stereo pair for the audio thread
bed:     resd 1
mode:    resd 1                    ; 0 walk, 1 jumping, 2 free flight
jumpY:   resd 1
velocity:resd 1
nextMark:resd 1
padding: resd 1
mX:      resd 1
mY:      resd 1
grab:    resd 1
full:    resd 1
pause:   resd 1
elapsed: resq 1
lastPCM: resd 1
checkAt: resd 1
alignb 16
; The order of these vec4 inputs is part of the shader ABI.
state:
camX:    resd 1
camZ:    resd 1
alt:     resd 1
time:    resd 1
yaw:     resd 1
pitch:   resd 1
lens:    resd 1
aid:     resd 1
sat:     resd 4
sun:     resd 3
rain:    resd 1
cover:   resd 1
wind:    resd 1
surf:    resd 1
spare:   resd 1
screen:  resd 2
track:   resd 1
offset:  resd 1
stepPos: resd 1                    ; fractional stride since last footfall
side:    resd 1                    ; signed lateral offset of the planted boot
gait:    resd 1
impact:  resd 1
marks:   resd 64*4                 ; centre, facing, signed expiry
unCount equ ($-state)/16
ev:      resb 64
seed:    resd 1
alignb 64
voices:  resd 2*8
%ifndef TINY
shader:  resb 65536
%endif
noise:   resb 256*256*2
%ifdef CAPTURE
pixels:  resb W*H*3
%endif

; rbx holds the uniform block across library calls.
%define U(x) rbx+x-state

%macro axis 3
    movzx eax,byte [r13+%2]
    sub al,[r13+%3]
    movsx eax,al
    cvtsi2ss %1,eax
    mulss %1,xmm7
%endmacro

section .text
_start:
%ifdef PORT
    ; The platform start routine hands us the symbol lookup function in
    ; r14 and, on Windows, the SDL module in rbp.
    mov r12d,importsStart
    mov r13d,functions
%ifdef WIN
    mov r15d,winCall
%else
    lea r15,[r13+128]
%endif
.lookup:
%ifdef WIN
    mov rcx,rbp
    mov rdx,r12
    sub rsp,32
    call r14
    add rsp,32
%else
    push byte -2                  ; RTLD_DEFAULT on Darwin
    pop rdi
    mov rsi,r12
    call r14
%endif
    test rax,rax
    jz missingSymbol
    mov [r13],rax
    add r13,8
    mov rdi,r12
    or ecx,-1
    xor eax,eax
    repne scasb
    mov r12,rdi
    cmp byte [rdi],0
    jne .lookup
    invoke SDL_SetMainReady
%else
    mov r12d,importsStart
    mov r13d,functions
    lea r15,[r13+128]
.lookup:
    xor edi,edi                   ; RTLD_DEFAULT
    mov rsi,r12
%ifdef TINY
    call r14
%else
    call [dlsym wrt ..got]
%endif
    mov [r13],rax
    add r13,8
    mov rdi,r12
    xor ecx,ecx
    dec ecx
    xor eax,eax
    repne scasb
    cmp qword [r13-8],0
    je missingSymbol
    mov r12,rdi
    cmp byte [rdi],0
    jne .lookup
%endif
    mov ebx,state
    call reset
    mov edi,0x20                  ; video first, sound is optional if no device
    invoke SDL_Init
    test eax,eax
    jnz sdlError
%ifdef CORE
    mov edi,17                    ; SDL_GL_CONTEXT_MAJOR_VERSION
    mov esi,4
    invoke SDL_GL_SetAttribute
    mov edi,18
    mov esi,1
    invoke SDL_GL_SetAttribute
    mov edi,21                    ; SDL_GL_CONTEXT_PROFILE_CORE
    mov esi,1
    invoke SDL_GL_SetAttribute
%endif
    mov edi,title
    mov esi,0x2fff0000            ; SDL_WINDOWPOS_CENTERED
    mov edx,esi
    mov ecx,W
    mov r8d,H
%ifdef MAC
    ; A command-line argument selects the stationary CI preview. For
    ; walking, use the regular window so the terrain sampler has 128 rows.
    dec ebp
    jz .size
    shr ecx,3
    shr r8d,3
.size:
%endif
%ifdef CAPTURE
    mov r9d,10                    ; hidden GL window
%elifdef CHECK_AUDIO
    mov r9d,10
%else
    mov r9d,34                    ; resizable GL window
%endif
    invoke SDL_CreateWindow
    test rax,rax
    jz sdlError
    mov r12,rax
    mov rdi,rax
    invoke SDL_GL_CreateContext
    test rax,rax
    jz sdlError
%ifdef PORT
    mov r13d,glNames
    mov r14d,functions+208
.glNext:
    mov rdi,r13
    invoke SDL_GL_GetProcAddress
    test rax,rax
    jz sdlError
    mov [r14],rax
    add r14,8
    mov rdi,r13
    or ecx,-1
    xor eax,eax
    repne scasb
    mov r13,rdi
    cmp byte [rdi],0
    jne .glNext
%endif
%ifndef CAPTURE
    ; Use a monotonic frame timer independently of the display refresh.
    xor edi,edi
    invoke SDL_GL_SetSwapInterval
%endif
    %ifndef TINY
    push 0
    push 65535
    mov edi,packedSize
    mov esi,packed
    mov rdx,rsp
    mov ecx,shader
    invoke BrotliDecoderDecompress
    add rsp,16
    cmp eax,1
    jne fail

    %endif
%ifdef CORE
    %include "ports/core.inc"
%else
    mov edi,0x8b30                ; GL_FRAGMENT_SHADER
    mov esi,1
    mov edx,src
    invoke glCreateShaderProgramv
    mov ebp,eax
%endif
    mov edi,eax
    mov esi,0x8b82                ; GL_LINK_STATUS
    mov edx,ev
    invoke glGetProgramiv
    mov edi,ebp
    cmp dword [ev],0
    je shaderError
    invoke glUseProgram

    ; Two independent channels of periodic, bilinearly interpolated noise.
    mov edi,noise
    xor eax,eax
    mov ecx,256*256/2
.fill:
    imul eax,eax,1664525
    add eax,1013904223
    bswap eax
    stosd
    loop .fill
    mov edi,0xde1
    mov esi,0x2801                ; GL_TEXTURE_MIN_FILTER
    mov edx,0x2601                ; GL_LINEAR
    invoke glTexParameteri
    mov edi,0xde1
    xor esi,esi
    mov edx,0x822b                ; RG8
    mov ecx,256
    mov r8d,ecx
    xor r9d,r9d
    push 0
    push noise
    push 0x1401
    push 0x8227                   ; RG
    invoke glTexImage2D
    add rsp,32

%ifdef CAPTURE
%ifdef CHECK_WALK
    %include "tests/walk.inc"
%elifdef TOUR
    ; Optional offline trailer. This code is absent from the interactive ELF.
    %ifdef STROLL
        %include "stroll.inc"
    %else
        %include "tour.inc"
    %endif
%else
    ; Each argument is an integer time in seconds, output is bottom-up RGB.
    mov r14,[rsp]
    lea r13,[rsp+16]
.capture:
    dec r14d
    jz quit
    mov rdi,[r13]
    add r13,8
    invoke atoi
    cvtsi2ss xmm0,eax
    movss [U(time)],xmm0
%ifdef SCREENSHOT
    ; The README view, at the ordinary right-button zoom setting.
    mov dword [U(camX)],__?float32?__(-0.10)
    mov dword [U(camZ)],__?float32?__(0.72)
    mov dword [U(yaw)],__?float32?__(-0.06)
    mov dword [U(pitch)],__?float32?__(-0.004)
    mov eax,[zoom]
%else
    mov eax,[one]
%endif
    mov [U(lens)],eax
%endif
    call frame
%ifdef TOUR
    ; Record the same stereo callback, 48000 / 30 frames of sound per image.
    mov esi,shader               ; no longer needed after compilation
    mov edx,1600*8
    call synth
    mov eax,1
    mov edi,3
    mov esi,shader
    mov edx,1600*8
    syscall
%endif
    xor edi,edi
    xor esi,esi
    mov edx,W
    mov ecx,H
    mov r8d,0x1907
    mov r9d,0x1401
    push 0
    push pixels
    invoke glReadPixels
    add rsp,16
    mov eax,1
    mov edi,eax
    mov esi,pixels
    mov edx,W*H*3
.write:
    syscall
    test eax,eax
    jle fail
    add rsi,rax
    sub edx,eax
    mov eax,1
    jnz .write
    jmp .capture
%else
    ; Some drivers finish shader compilation on their first draw. Present
    ; the initial view before starting the simulation or the sound clock.
    mov eax,[one]
    mov [U(lens)],eax
    call frame
    mov rdi,r12
    invoke SDL_GL_SwapWindow
    mov edi,0x10                  ; audio
    invoke SDL_InitSubSystem
    xor edi,edi
    invoke SDL_GetKeyboardState
    mov r13,rax
    invoke SDL_GetTicks
    mov r14d,eax
.openAudio:
    mov [U(checkAt)],r14d
    mov edi,spec
    xor esi,esi
    invoke SDL_OpenAudio
    test eax,eax
    jns .audio
%ifndef WIN
    invoke SDL_GetError
    mov rdi,rax
    invoke puts
%endif
    mov dword [U(lastPCM)],-1
    jmp .poll
.audio:
    mov dword [U(lastPCM)],0
    xor edi,edi
    invoke SDL_PauseAudio
.poll:
    ; Bound the event drain so a continuous stream of pointer/resize events
    ; cannot starve the simulation.
    mov ebp,96
.events:
    dec ebp
    jz .animate
    mov edi,ev
    invoke SDL_PollEvent
    test eax,eax
    jz .animate
    mov eax,[ev]
    cmp eax,0x100                 ; quit
    je quit
    cmp eax,0x1100                ; SDL_AUDIODEVICEADDED
    jne .button
    cmp dword [U(lastPCM)],-1
    jne .events
    cmp byte [ev+12],0
    je .openAudio
    jmp .events
.button:
    cmp eax,0x401                 ; mouse button
    jne .key
    cmp byte [ev+16],1
    jne .events
    xor byte [U(grab)],1
    mov edi,[U(grab)]
    invoke SDL_SetRelativeMouseMode
    jmp .events
.key:
    cmp eax,0x300
    jne .events
    cmp byte [ev+13],0            ; ignore auto-repeat
    jne .events
    mov eax,[ev+16]
    cmp eax,256
    jae .events
    cmp al,41                     ; Escape
    je quit
    cmp al,21                     ; R
    jne .view
    call reset
    jmp .title
.view:
    cmp al,43                     ; Tab: same inlet at another longitude
    jne .haze
    xor dword [U(offset)],__?float32?__(0.212)
.haze:
    cmp al,25                     ; V
    jne .hold
    xor dword [U(aid)],0x3f800000
.hold:
    cmp al,44                     ; Space
    jne .ground
    call jump
    jmp .events
.ground:
    cmp al,10                     ; G: return from the survey camera
    jne .pause
    cmp byte [U(mode)],2
    jne .events
    call stand
    jmp .events
.pause:
    cmp al,19                     ; P
    jne .fullscreen
    xor byte [U(pause)],1
.title:
    mov rdi,r12
    mov esi,title
    cmp byte [U(pause)],0
    je .setTitle
    mov esi,holdTitle
.setTitle:
    invoke SDL_SetWindowTitle
    jmp .events
.fullscreen:
    cmp al,9                      ; F
    jne .events
    xor dword [U(full)],0x1001
    mov esi,[U(full)]
    mov rdi,r12
    invoke SDL_SetWindowFullscreen
    jmp .events

.animate:
    mov al,[r13+29]
    sub al,[r13+27]               ; X: look back at the trail
    movsx eax,al
    mov [U(track)],eax
    mov edi,mX
    mov esi,mY
    invoke SDL_GetRelativeMouseState
    test al,4                     ; right mouse or Z: telephoto
    jnz .tele
    cmp byte [U(track)],0
    jg .tele
    mov eax,[one]
    jmp .store
.tele:
    mov eax,[zoom]
.store:
    mov [U(lens)],eax
    invoke SDL_GetTicks
    mov edx,eax
    sub eax,r14d
    mov r14d,edx
    ; Limit camera displacement only. Weather advances by the actual
    ; interval (including slow frames); keep the accumulator in integer ms.
    cvtsi2ss xmm7,rax
    mulss xmm7,[ms]
    minss xmm7,[maxdt]
    cmp byte [U(pause)],0
    jne .camera
    cmp byte [r13+23],0           ; T
    je .clock
    imul rax,rax,9
.clock:
    add [U(elapsed)],rax
    cvtsi2ss xmm0,qword [U(elapsed)]
    mulss xmm0,[ms]
    movss [U(time)],xmm0

.camera:
    axis xmm0,79,80
    axis xmm1,82,81
    cmp byte [U(grab)],0
    je .turn
    cvtsi2ss xmm2,[U(mX)]
    cvtsi2ss xmm3,[U(mY)]
    mulss xmm2,[sens]
    mulss xmm3,[sens]
    addss xmm0,xmm2
    subss xmm1,xmm3
.turn:
    mulss xmm0,[U(lens)]
    mulss xmm1,[U(lens)]
    addss xmm0,[U(yaw)]
    addss xmm1,[U(pitch)]
    minss xmm1,[limit]
    maxss xmm1,[negLim]
    movss [U(yaw)],xmm0
    movss [U(pitch)],xmm1

    call move
    call frame
    mov rdi,r12
    invoke SDL_GL_SwapWindow
    invoke SDL_GetTicks
    sub eax,r14d
    mov edi,11                    ; cap the queue at about 90 frames/s
    sub edi,eax
    jle .checkAudio
    invoke SDL_Delay
.checkAudio:
%ifdef CHECK_AUDIO
    %include "tests/stall.inc"
%endif
    ; If the output disappeared or stopped requesting PCM, reconnect.
    ; The callback publishes one new PRNG state per buffer, even on pause.
    mov eax,r14d
    sub eax,[U(checkAt)]
    cmp eax,2000
    jb .poll
    mov [U(checkAt)],r14d
    cmp dword [U(lastPCM)],-1
    je .poll
    mov eax,[seed]
    cmp eax,[U(lastPCM)]
    mov [U(lastPCM)],eax
    jne .poll
    invoke SDL_CloseAudio
    jmp .openAudio
%endif

missingSymbol:
%ifdef PORT
    mov edi,1
    jmp finish
%else
    mov rdx,rdi
    sub rdx,r12
    dec edx
    mov rsi,r12
    mov edi,2
    mov eax,1
    syscall
    mov eax,60
    syscall
%endif

reset:
    mov dword [U(aid)],0x3f800000
    xor edx,edx
    mov [U(offset)],edx
    mov [U(pause)],edx
    mov [U(elapsed)],rdx
    mov [U(strike)],rdx
    mov [U(nextMark)],edx
    mov edi,marks
    xor eax,eax
    mov ecx,64*4
    rep stosd
    mov esi,initial
    mov rdi,rbx
    mov cl,6
    rep movsd
    jmp stand

sdlError:
    invoke SDL_GetError
    mov rdi,rax
    jmp logError
shaderError:
    mov esi,65536
    xor edx,edx
    mov ecx,noise
    invoke glGetProgramInfoLog
    mov edi,noise
logError:
%ifdef WIN
    mov rdx,rdi
    mov esi,title
    mov edi,16
    xor ecx,ecx
    invoke SDL_ShowSimpleMessageBox
%else
    invoke puts
%endif
fail:
    mov ebp,1
    jmp leaveDemo
quit:
    xor ebp,ebp
leaveDemo:
    invoke SDL_Quit
    mov edi,ebp
finish:
%ifdef WIN
    mov ecx,edi
    sub rsp,32
    call [abs WINDOWS_EXIT]
%else
    invoke exit
%endif

; Hot constants fit in signed 8-bit displacements about the orbital rate.
%define K(x) rdi+(x)-rate
frame:
    push rbp
    mov edi,rate
    ; Eccentric orbit, first order in e. M increases by .012 rad/s.
    fld dword [U(time)]
    fmul dword [K(rate)]
    fld st0
    fadd dword [K(phase)]
    fsincos
    fmul dword [K(ecc)]
    fsubr dword [K(one)]
    fld dword [K(size)]
    fdiv st0,st1
    fstp dword [U(sat)+12]
    fdivr dword [K(par)]
    fxch st1
    fmul dword [K(twoE)]
    fsubr dword [K(lon)]
    fadd dword [U(offset)]
    fsincos
    fstp dword [U(sat)]
    fstp dword [U(sat)+8]
    fld dword [U(sat)]
    fmul dword [K(cosLat)]
    fsubrp st1,st0                ; altitude incl. topocentric parallax
    fstp dword [U(sat)+4]
    fld dword [U(sat)]
    fmul dword [K(sinLat)]
    fchs
    fstp dword [U(sat)]
    ; Local basis +x north, +y zenith, +z west.
    fadd dword [K(noon)]
    fadd dword [U(offset)]
    fsincos
    fmul dword [K(cdecl)]
    fld st0
    fmul dword [K(sinLat)]
    fld dword [K(sdecl)]
    fmul dword [K(cosLat)]
    fsubrp st1,st0
    fstp dword [U(sun)]
    fmul dword [K(cosLat)]
    fld dword [K(sdecl)]
    fmul dword [K(sinLat)]
    faddp st1,st0
    fstp dword [U(sun)+4]
    fmul dword [K(cdecl)]
    fstp dword [U(sun)+8]

    ; Meteorology. Slow frontal passage, variable gusts and shore wash.
%macro cycle 2
    fld dword [U(time)]
    fmul dword [K(%1)]
    %2
%endmacro
    cycle front,fcos
    fmul dword [K(half)]
    fsubr dword [K(half)]
    cycle drift,fsin
    fmul dword [K(small)]
    faddp st1,st0
    fst dword [U(cover)]
    fld st0
    fsub dword [K(dry)]
    fmul dword [K(four)]
    fstp dword [U(spare)]
    movss xmm0,[U(spare)]
    xorps xmm1,xmm1
    maxss xmm0,xmm1
    minss xmm0,[K(one)]
    movss [U(rain)],xmm0
    cycle gust,fsin
    fmul dword [K(small)]
    faddp st1,st0
    fadd dword [K(quiet)]
    fstp dword [U(wind)]
    cycle swell,fsin
    fadd dword [K(one)]
    fmul dword [K(small)]
    fstp dword [U(surf)]

    mov rdi,r12
    mov esi,screen
    mov edx,screen+4
    invoke SDL_GL_GetDrawableSize
    mov edx,[U(screen)]
    mov ecx,[U(screen)+4]
    cvtdq2ps xmm0,[U(screen)]
    movq [U(screen)],xmm0
    pxor xmm0,xmm0
    cvtsi2ss xmm0,[U(track)]
    movss [U(track)],xmm0
    pop rbp
draw:
    push rbp
    xor edi,edi
    xor esi,esi
    invoke glViewport
%ifdef CORE
    mov edi,[location]
%else
    xor edi,edi
%endif
    mov esi,unCount
    mov rdx,rbx
    invoke glUniform4fv
%ifdef CORE
    mov edi,4
    xor esi,esi
    mov edx,3
    invoke glDrawArrays
%else
    or edi,-1
    mov esi,edi
    mov edx,1
    mov ecx,edx
    invoke glRecti
%endif
    pop rbp
    ret

; Stereo PCM callback. Two one-poles split the gusts from the liquid hiss.
; Random impulses excite a damped oscillator on each channel in a shower.
synth:
    ; Count complete float samples. A zero-length callback must return
    ; before touching the stream; a partial final word cannot wrap the loop.
    shr edx,2
    jz .done
    mov edi,rate
    mov eax,[seed]
    movss xmm4,[wind]
    maxss xmm4,[K(quiet)]            ; keep a soft bed under the calm troughs
    movss xmm5,[rain]
    ; A dry resonator has no input. Clear its inaudible tail before it
    ; decays into slow subnormal arithmetic on the real-time thread.
    movd ecx,xmm5
    test ecx,ecx
    jnz .wet
    mov [voices+8],rcx
    mov [voices+40],rcx
.wet:
    movss xmm6,[surf]
    mulss xmm6,xmm4
    movss xmm7,[K(small)]
    mulss xmm7,xmm5
    addss xmm6,xmm7
    mov ecx,voices
    ; Consume a left/right pair exactly once. The event loop publishes it
    ; with one aligned store, and neither thread has to wait for the other.
    xor r8d,r8d
    xchg r8,[strike]
    test r8,r8
    jz .loop
    mov [rcx+20],r8d
    shr r8,32
    mov [rcx+52],r8d
    mov r8d,[K(negLim)]
    mov [rcx+28],r8d
    mov [rcx+60],r8d
.loop:
    imul eax,eax,1664525
    add eax,1013904223
    cvtsi2ss xmm0,eax
    mulss xmm0,[K(norm)]
%macro filter 3
    movaps %1,xmm0
    subss %1,[rcx+%2]
    mulss %1,[K(%3)]
    addss %1,[rcx+%2]
    movss [rcx+%2],%1
%endmacro
    filter xmm1,0,filt1
    filter xmm2,4,filt2
    mulss xmm1,xmm4
    mulss xmm2,xmm6
    addss xmm1,xmm2
    movss xmm2,[rcx+8]
    movss xmm3,[rcx+12]
    cmp eax,0x00c00000
    ja .ring
    mulss xmm0,[K(pitchRange)]       ; pitch depends on the incoming drop
    addss xmm0,[K(filt2)]
    movss [rcx+16],xmm0
    addss xmm2,xmm7
.ring:
    movaps xmm0,xmm2
    mulss xmm0,[rcx+16]
    subss xmm3,xmm0
    mulss xmm3,[K(damp)]
    movaps xmm0,xmm3
    mulss xmm0,[rcx+16]
    addss xmm2,xmm0
    movss [rcx+8],xmm2
    movss [rcx+12],xmm3
    addss xmm1,xmm2
    ; Short, heavily damped heel pulse and soft low-frequency noise.
    movss xmm8,[rcx+20]
    comiss xmm8,[K(ms)]
    jb .mix
    movss xmm2,[rcx+24]
    movss xmm3,[rcx+28]
    movaps xmm0,xmm2
    mulss xmm0,[K(filt1)]
    subss xmm3,xmm0
    mulss xmm3,[K(soleDamp)]
    movss [rcx+28],xmm3
    mulss xmm3,[K(filt1)]
    addss xmm2,xmm3
    movss [rcx+24],xmm2
    mulss xmm8,[K(falloff)]
    movss [rcx+20],xmm8
    mulss xmm2,[K(small)]
    movss xmm0,[rcx]
    mulss xmm0,[K(thud)]
    addss xmm2,xmm0
    mulss xmm2,xmm8
    addss xmm1,xmm2
.mix:
    movss [rsi],xmm1
    xor ecx,32
    add rsi,4
    dec edx
    jnz .loop
    mov [seed],eax
.done:
    ret

%include "ground.inc"
%include "walk.inc"

%ifdef WIN
%include "ports/windows.inc"
%endif
section .bss
alignb 8
%ifdef PORT
    %if imports > 26
        %error SDL import table overlaps GL
    %endif
functions: resq 26+glslots
section .gl
    db 0
%else
functions: resq imports
%endif
section .names
    db 0
