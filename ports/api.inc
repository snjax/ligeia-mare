; NASM emits the name lists in the order calls are first seen. On Windows
; and macOS, resolve GL only once a context is current.
%assign imports 0
%assign glslots 0
%ifdef WIN
    %define PORT 1
%endif
%ifdef MAC
    %define PORT 1
    %define CORE 1
%endif

%macro invoke 1
%ifndef import_%1
    %defstr fname %1
    %substr group fname 1,2
    %ifidn group,'gl'
        %ifdef PORT
            %define gl_entry 1
        %endif
    %endif
    %ifdef gl_entry
        %assign import_%1 (glslots*8+80)
        %assign glslots glslots+1
        [section .gl]
        %undef gl_entry
    %else
        %assign import_%1 (imports*8-128)
        %assign imports imports+1
        [section .names]
    %endif
    db fname,0
    __?SECT?__
%endif
%ifdef WIN
    mov al,(import_%1)//8
    call r15
%else
    call [r15+import_%1]
%endif
%endmacro
