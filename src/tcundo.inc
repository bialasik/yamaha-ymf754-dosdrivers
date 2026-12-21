shutdown:
    mov eax,0x1800bf80
    mov bl,0x40
    call ymwrite
    mov eax,0xff000000
    mov bl,0x48
    call ymwrite
    mov cx,2
    call waitticks
    mov eax,0x1fff0000
    mov bl,0x4c
    call ymwrite
    mov eax,0xff050000
    mov bl,0x48
    call ymwrite
unroute:
    mov cl,11
    call route
    mov dx,0x4d0
    mov al,[elcr]
    out dx,al
.ifdef ENABLE
    cmp byte ptr [resume],0
    je finish
asleep:
    xor eax,eax
    mov bl,4
    call ymwrite
    mov bl,0x10
    call ymwrite
    mov bl,0x14
    call ymwrite
    mov bl,0x18
    call ymwrite
    mov eax,0x8002383c
    xor cl,cl
    call setline
    mov bl,0x54
    mov eax,3
    call ymwrite
.endif
