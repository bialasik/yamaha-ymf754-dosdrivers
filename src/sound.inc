waitticks:
    push es
    push 0x40
    pop es
    mov dx,es:[0x6c]
tick:
    mov ax,es:[0x6c]
    sub ax,dx
    cmp ax,cx
    jb tick
    pop es
    ret
timerreset:
    mov ax,0x6004
    call opl
    mov ax,0x8004
opl:
    push cx
    mov dx,0x388
    out dx,al
    mov cx,8
1:  in al,dx
    loop 1b
    inc dx
    mov al,ah
    out dx,al
    dec dx
    mov cx,42
2:  in al,dx
    loop 2b
    pop cx
    ret
command:
    mov dx,0x22c
    mov ah,al
    mov cx,0xffff
1:  in al,dx
    test al,0x80
    jz 2f
    loop 1b
    inc byte ptr [timeouts]
    ret
2:  mov al,ah
    out dx,al
    ret
resetdsp:
    mov dx,0x226
    mov al,1
    out dx,al
    mov cx,2
    call waitticks
    mov dx,0x226
    xor al,al
    out dx,al
receive:
    mov dx,0x22e
    mov cx,0xffff
1:  in al,dx
    test al,0x80
    jnz 2f
    loop 1b
    inc byte ptr [timeouts]
    xor al,al
    ret
2:  mov dx,0x22a
    in al,dx
    ret
