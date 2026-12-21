    mov eax,0xff000001
    mov bl,0x48
    call ymwrite
    mov cx,2
    call waitticks
    xor eax,eax
.ifdef PORTABLE
    # Lower half is the existing D-DMA channel and address, not a clock gate.
    mov ax,[clock]
.endif
    mov bl,0x4c
    call ymwrite
    mov cx,2
    call waitticks
    mov eax,1
    mov bl,0x48
    call ymwrite
    mov cx,1
    call waitticks
    xor eax,eax
    call ymwrite
    mov cx,4
    call waitticks
