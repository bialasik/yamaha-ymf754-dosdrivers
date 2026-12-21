# Access only the first 4 KiB of Yamaha BAR0. Real-mode 386, XMS A20 handling.
# Load FS with the MMIO base briefly, restore it before enabling interrupts.
# Yamaha offsets follow ALSA ymfpci.h. All polling is bounded.
mixer:
    mov al,0x10
    call ymread
.ifdef PORTABLE
    cmp eax,[bar]
    jne mixfail
    mov [gdt+10],ax
    shr eax,16
    mov [gdt+12],al
    mov [gdt+15],ah
.else
    cmp eax,0xf7df8000
    jne mixfail
.endif
    mov ax,0x4300
    int 0x2f
    cmp al,0x80
    jne mixfail
    mov ax,0x4310
    int 0x2f
    mov [xms],bx
    mov [xms+2],es
    mov ah,5
    lcall [xms]
    cmp ax,1
    jne mixfail
    pushf
    cli
    push fs
    data32 sgdt [oldgdt]
    mov ax,cs
    movzx eax,ax
    shl eax,4
    add eax,offset gdt
    mov [gdtr+2],eax
    data32 lgdt [gdtr]
    mov eax,cr0
    mov edx,eax
    or al,1
    mov cr0,eax
    mov ax,8
    mov fs,ax
    mov cr0,edx
    data32 lgdt [oldgdt]
    mov eax,fs:[0x80]
    mov [oldvol],eax
    mov di,offset codec0
    call getmix
    cmp word ptr [codec0],0xffff
.ifdef PORTABLE
    je mixinvalid
    cmp word ptr [codec0],0
    je mixinvalid
.else
    je mixexit
.endif
    mov eax,0x00260000
    call acwrite
    mov eax,0x00180000
    call acwrite
    mov eax,0x00020000
    call acwrite
    mov eax,0x00040000
    call acwrite
    mov dword ptr fs:[0x80],0x3fff3fff
    mov eax,fs:[0x80]
    mov [newvol],eax
    mov di,offset codec1
    call getmix
.ifdef PORTABLE
    jmp mixexit
mixinvalid:
    inc byte ptr [mixerr]
.endif
mixexit:
    pop fs
    popf
    mov ah,6
    lcall [xms]
    ret
mixfail:
    mov byte ptr [mixerr],1
    ret
acwait:
    mov cx,0x4000
1:  test word ptr fs:[0x66],0x8000
    jz 2f
    loop 1b
    inc byte ptr [mixerr]
    stc
    ret
2:  clc
    ret
acwrite:
    call acwait
    jc 1f
    mov fs:[0x60],eax
    call acwait
1:  ret
getmix:
    mov si,offset regs
    mov bx,6
1:  call acwait
    jc 2f
    lodsw
    mov fs:[0x62],ax
    call acwait
    jc 2f
    mov ax,fs:[0x64]
    mov [di],ax
    add di,2
    dec bx
    jnz 1b
2:  ret
regs: .word 0x807c,0x807e,0x8026,0x8002,0x8004,0x8018
xms: .long 0
oldgdt: .space 6
gdtr: .word 15
    .long 0
gdt: .quad 0
    .word 0xffff,0x8000
    .byte 0xdf,0x93,0,0xf7
