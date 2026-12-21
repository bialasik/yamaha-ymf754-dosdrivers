# Win98 runs DOSSTART in a temporary shell before the final DOS prompt.
# Queue just EXIT + Return for that prompt after successful /OFF.
# No interrupt hooks. Require the Tecra's standard empty BIOS keyboard ring.
.intel_syntax noprefix
.code16
.text
start:
    smsw ax
    test al,1
    jnz fail
    cmp byte ptr [0x80],5
    jne fail
    cmp byte ptr [0x81],32
    jne fail
    cmp dword ptr [0x82],0x3839572f   # /W98
    jne fail
    push 0x40
    pop es
    cld
    pushf
    cli
    cmp word ptr es:[0x80],0x1e
    jne skip
    cmp word ptr es:[0x82],0x3e
    jne skip
    mov di,es:[0x1c]
    cmp di,es:[0x1a]
    jne skip
    cmp di,0x1e
    jb skip
    cmp di,0x3e
    jae skip
    test di,1
    jnz skip
    mov si,offset keys
    mov cx,5
again:
    movsw
    cmp di,0x3e
    jb next
    mov di,0x1e
next:
    loop again
    mov es:[0x1c],di
    popf
    mov ax,0x4c00
    int 0x21
skip:
    popf
fail:
    mov ax,0x4c01
    int 0x21
keys: .word 0x1265,0x2d78,0x1769,0x1474,0x1c0d
