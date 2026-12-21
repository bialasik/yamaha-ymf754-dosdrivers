route:
    pushf
    cli
    mov eax,0x8000f860
    mov dx,0xcf8
    out dx,eax
    mov dx,0xcff
    mov al,cl
    out dx,al
    mov eax,0x8002383c
    call setline
    mov eax,0x8000fa3c
    call setline
    popf
    ret
setline:
    mov dx,0xcf8
    out dx,eax
    mov dx,0xcfc
    mov al,cl
    out dx,al
    ret
