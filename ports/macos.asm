; x86-64 Mach-O, macOS 12+. The loader maps two file-backed pages. __DATA
; is zero-filled, with the scene starting one page into that segment.
bits 64
default rel
%define TEXT 0x2fe000
%define DATA 0x2ff000
%define SCENE 0x300000
%define LINKEDIT 0x350000
%define BINDINGS 0x34f000
org TEXT
    dd 0xfeedfacf,0x01000007,3,2
    dd 11,commandsEnd-commands,0x85,0     ; MH_EXECUTE, two-level namespace
commands:
%macro machoSegment 7
    dd 0x19,72
%%name: db %1
    times 16-($-%%name) db 0
    dq %2,%3,%4,%5
    dd %6,%7,0,0
%endmacro
    machoSegment "__PAGEZERO",0,TEXT,0,0,0,0
    machoSegment "__TEXT",TEXT,4096,0,4096,5,5
    machoSegment "__DATA",DATA,LINKEDIT-DATA,4096,0,7,3
    machoSegment "__LINKEDIT",LINKEDIT,4096,4096,imageEnd-$$-4096,1,1
    dd 0x0e,32,12                  ; LC_LOAD_DYLINKER
    db "/usr/lib/dyld",0
    align 8,db 0
%macro dylib 1
%%cmd:
    dd 12,%%end-%%cmd,24,0,0,0
    db %1,0
    align 8,db 0
%%end:
%endmacro
    dylib "/usr/lib/libSystem.B.dylib"
    dylib "/usr/lib/libcompression.dylib"
    dylib "/Library/Frameworks/SDL2.framework/SDL2"
    dd 0x24,16,0xc0000,0xc0000     ; LC_VERSION_MIN_MACOSX
    dd 0x80000022,48,0,0           ; LC_DYLD_INFO_ONLY
    dd binds-$$,imageEnd-binds,0,0,0,0,0,0
    dd 0x80000028,24               ; LC_MAIN
    dq entry-$$,0
commandsEnd:
entry:
    push rbp
    mov ebp,edi                    ; argc selects the initial window size
    ; Reunite the stream's tail with its first part across the zero-fill.
    mov edi,DATA
    mov esi,LINKEDIT
    mov ecx,binds-$$-4096
    rep movsb
    mov edi,SCENE
    mov esi,65536
    mov edx,packed
    mov ecx,binds-packed
    xor r8d,r8d
    mov r9d,0xb02                  ; COMPRESSION_BROTLI
    call [abs BINDINGS+8]
    test rax,rax
    jz error
    mov edi,SCENE
    mov esi,4096
    push byte 5                    ; VM_PROT_READ | VM_PROT_EXECUTE
    pop rdx
    mov eax,0x200004a
    syscall
    jc error
    mov r14,[abs BINDINGS]
    jmp rdi
error:
    push byte 1
    pop rax
    pop rbp
    ret

packed: incbin "build/macos.br"
binds:
    ; Bind libSystem.dlsym and libcompression.compression_decode_buffer.
    ; Address is __DATA + 0x50000 encoded as ULEB128.
    db 0x72,0x80,0x80,0x14,0x51
    db 0x11,0x40,"_dlsym",0,0x90
    db 0x12,0x40,"_compression_decode_buffer",0,0x90,0
imageEnd:
