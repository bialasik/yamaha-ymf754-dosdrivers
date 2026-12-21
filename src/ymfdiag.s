# Real-mode DOS snapshot. No PCI configuration writes.
.intel_syntax noprefix
.code16
.text
start:
    cld
    smsw ax
    test al,1
    jnz fail
    cmp byte ptr [0x80],3
    jb original
    mov dx,offset retname
    cmp word ptr [0x82],0x522f
    je capture
    mov dx,offset winname
    cmp word ptr [0x82],0x572f
    je capture
    mov dx,offset f8name
    cmp word ptr [0x82],0x462f
    jne fail
capture:
    xor cx,cx
    mov ah,0x3c
    int 0x21
    jc fail
    jmp opened
original:
    mov dx,offset name
    xor cx,cx
    mov ah,0x5b
    int 0x21
    jc fail
opened:
    mov [handle],ax
    pushf
    cli
    push ds
    pop es
    mov dx,0xcf8
    in eax,dx
    push eax
    mov di,offset report
    mov ebx,0x80023800
    call dump
    mov ebx,0x8000f800
    call dump
    pop eax
    mov dx,0xcf8
    out dx,eax
    in al,0x21
    stosb
    in al,0xa1
    stosb
    mov dx,0x4d0
    in al,dx
    stosb
    inc dx
    in al,dx
    stosb
    cmp dword ptr [report+256],0x244c8086
    jne skip
    cmp word ptr [report+256+0x58],0xeec1
    jne skip
    test byte ptr [report+256+0x5c],0x10
    jz skip
    mov dx,0xeec0
    in eax,dx
    stosd
skip:
    in al,0x0f
    stosb
    mov dx,0xcf8
    in eax,dx
    push eax
    mov eax,0x8000fa3c
    out dx,eax
    mov dx,0xcfc
    in eax,dx
    stosd
    mov dx,0xcf8
    pop eax
    out dx,eax
    popf
    mov bx,[handle]
    mov dx,offset report
    mov cx,di
    sub cx,dx
    mov ah,0x40
    int 0x21
    jc fail
    cmp ax,cx
    jne fail
    mov ah,0x3e
    int 0x21
    jc fail
    mov ax,0x4c00
    int 0x21
fail:
    mov ax,0x4c01
    int 0x21
dump:
    mov cx,64
again:
    mov dx,0xcf8
    mov eax,ebx
    out dx,eax
    mov dx,0xcfc
    in eax,dx
    stosd
    add ebx,4
    loop again
    ret
name: .asciz "C:\\YMF754DS\\YMDIAG.BIN"
handle: .word 0
retname: .asciz "C:\\YMF754DS\\YMRET.BIN"
winname: .asciz "C:\\YMF754DS\\YMWIN.BIN"
f8name: .asciz "C:\\YMF754DS\\YMF8.BIN"
report: .space 525
