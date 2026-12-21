# Tecra 8200, BIOS 1.50. YMFTEST.COM runs a one-shot test and restores routing.
# YMFON.COM /WIN enables DOS audio until /OFF. No TSR or Windows driver.
# PIRQD is shared with USB 00:1f.2. Use only on the matching DOS boot profile.
.intel_syntax noprefix
.code16
.text

# Record the last check before cleanup overwrites the registers.
.macro check label
.ifdef ENABLE
    mov word ptr [reason],offset 9f
    mov [observed],eax
    jmp 8f
9:  .ascii "\label"
    .ascii "  EAX=$"
8:
.endif
.endm
start:
    cld
    smsw ax
    check "CPU protected mode"
    test al,1
    jnz fail
    mov ax,0x1600
    int 0x2f
    check "Windows active"
    test al,al
    jnz fail
.ifdef ENABLE
    check "Expected /ON, /WIN or /OFF"
    cmp byte ptr [0x80],5
    jb onarg
    cmp byte ptr [0x81],32
    jne fail
    cmp dword ptr [0x82],0x46464f2f
    jne winarg
    mov byte ptr [offmode],1
    jmp longarg
winarg:
    cmp dword ptr [0x82],0x4e49572f
    jne onarg
    mov byte ptr [winmode],1
longarg:
    movzx cx,byte ptr [0x80]
    sub cx,5
    mov si,0x86
    jmp spaces
onarg:
    movzx cx,byte ptr [0x80]
    cmp cx,4
    jb fail
    cmp dword ptr [0x81],0x4e4f2f20
    jne fail
    sub cx,4
    mov si,0x85
spaces:
    jcxz args_ok
1:  lodsb
    cmp al,32
    jne fail
    loop 1b
args_ok:
    cmp byte ptr [offmode],0
    jne noxms
    mov ax,0x4300
    int 0x2f
    check "XMS missing (HIMEM.SYS)"
    cmp al,0x80
    jne fail
noxms:
.else
    mov dx,offset name
    xor cx,cx
    mov ah,0x5b
    int 0x21
    jc fail
    mov bx,ax
    mov ah,0x3e
    int 0x21
    jc fail
.endif
    mov dx,0xcf8
    in eax,dx
    mov [saved],eax
    mov eax,0x8000f800
    call pci
    check "ICH2-M ID"
    cmp eax,0x244c8086
    jne finish
    mov eax,0x8000f890
    call pci
    mov [dma_cfg],ax
    check "LPC DMA expected 54F5"
    cmp ax,0x54f5
    jne finish
    mov eax,0x80023800
    call pci
    check "Yamaha PCI ID"
    cmp eax,0x00121073
    jne finish
    mov al,0x2c
    call ymread
    check "Subsystem ID"
    cmp eax,0x00031179
    jne finish
    mov al,4
    call ymread
.ifdef ENABLE
    cmp byte ptr [offmode],0
    jne teardown
    test ax,ax
    jnz active
    # Win98 Exit to DOS leaves this device in D3 with all BARs cleared.
    mov al,0x54
    call ymread
    check "Expected D3"
    cmp eax,3
    jne finish
    mov al,0x10
    call ymread
    check "D3 BAR0"
    test eax,eax
    jnz finish
    mov al,0x14
    call ymread
    check "D3 BAR1"
    cmp eax,1
    jne finish
    mov al,0x18
    call ymread
    check "D3 BAR2"
    cmp eax,1
    jne finish
    mov byte ptr [resume],1
    jmp ports
active:
    check "Expected Windows D3 profile"
    cmp byte ptr [winmode],0
    jne finish
.endif
    and al,7
    check "PCI command"
    cmp al,7
    jne finish
ports:
    mov al,0x60
    call ymread
    check "SB/FM ports"
    cmp eax,0x02200388
    jne finish
    mov al,0x40
    call ymread
.ifdef VERIFY
    cmp eax,0x80000043
    jne finish
    in al,0x21
    mov [pic],al
    test al,0x20
    jz finish
    in al,0x0f
    mov [dmamask],al
    mov dx,0x4d0
    in al,dx
    test al,0x20
    jz finish
    and al,0xdf
    mov [elcr],al
    mov eax,0x8000f860
    call pci
    mov [pirq],eax
    cmp eax,0x050b0b0b
    jne finish
.else
    check "Legacy expected 1800BF80"
    cmp eax,0x1800bf80
    jne finish
    mov al,0x48
    call ymread
    check "Power expected FF050000"
    cmp eax,0xff050000
    jne finish
    mov al,0x4c
    call ymread
    check "Clock expected 1FFF0000"
    cmp eax,0x1fff0000
    jne finish
    in al,0x21
    mov [pic],al
    check "PIC IRQ5 unmasked"
    test al,0x20
    jz finish
    mov dx,0x4d0
    in al,dx
    check "ELCR IRQ5 level"
    test al,0x20
    jnz finish
    in al,0x0f
    mov [dmamask],al
    check "DMA1 unmasked"
    test al,2
    jz finish
    mov eax,0x8000f860
    call pci
    check "PIRQ routing"
    cmp eax,0x0b0b0b0b
    jne finish
    mov eax,0x8002383c
    call pci
.ifdef ENABLE
    cmp byte ptr [resume],0
    je normalirq
    check "D3 IRQ"
    cmp ax,0x0100
    jne finish
    jmp usb
normalirq:
.endif
    check "Yamaha IRQ"
    cmp ax,0x010b
    jne finish
usb:
    mov eax,0x8000fa3c
    call pci
    check "USB IRQ"
    cmp ax,0x040b
    jne finish
.ifdef ENABLE
    cmp byte ptr [resume],0
    je routing
    mov eax,0x8000f020
    call pci
    check "PCI bridge memory window"
    cmp eax,0xf7d0f7d0
    jne finish
    mov eax,0x8000f01c
    call pci
    check "PCI bridge IO window"
    cmp ax,0xd0d0
    jne finish
    mov bl,0x54
    xor eax,eax
    call ymwrite
    mov cx,3
    call waitticks
    mov al,0x54
    call ymread
    check "D0 readback"
    test al,3
    jnz asleep
    # Restore the BIOS resources captured before Windows loaded.
.macro restorebar reg,value
    mov bl,\reg
    mov eax,\value
    call ymwrite
    mov al,\reg
    call ymread
    check "BAR readback"
    cmp eax,\value
    jne asleep
.endm
    restorebar 0x10,0xf7df8000
    restorebar 0x14,0xdf41
    restorebar 0x18,0xdf3d
    mov bl,4
    mov eax,7
    call ymwrite
    mov al,4
    call ymread
    check "PCI enable"
    cmp ax,7
    jne asleep
routing:
.endif
    mov dx,0x4d0
    in al,dx
    mov [elcr],al
    or al,0x20
    out dx,al
    mov cl,5
    call route
    mov eax,0x8000f860
    call pci
    mov [pirq],eax
    check "PIRQD readback"
    cmp eax,0x050b0b0b
    jne unroute
    mov byte ptr [stage],1

    # Release clock gates, cold-reset AC97, use PC/PCI DMA1 and PCI INTA via PIRQD.
    mov eax,0xff000001
    mov bl,0x48
    call ymwrite
    mov cx,2
    call waitticks
    xor eax,eax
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
    mov eax,0x80000043
    mov bl,0x40
    call ymwrite
    mov cx,4
    call waitticks
.endif
    mov al,0x48
    call ymread
    mov [power],eax
    mov al,0x40
    call ymread
    mov [legacy],eax
    check "Legacy readback"
    cmp eax,0x80000043
    jne shutdown
    mov byte ptr [stage],2
    # AdLib timer 1 signature.
    call timerreset
    mov dx,0x388
    in al,dx
    mov [fm0],al
    mov ax,0xff02
    call opl
    mov ax,0x2104
    call opl
    mov cx,2
    call waitticks
    mov dx,0x388
    in al,dx
    mov [fm1],al
    call timerreset
    call resetdsp
    mov [reset],al
    check "DSP reset"
    cmp al,0xaa
    jne shutdown
    mov byte ptr [stage],3
    mov al,0xe1
    call command
    call receive
    mov [major],al
    call receive
    mov [minor],al
    check "DSP version"
    cmp byte ptr [major],3
    jne shutdown
    cmp byte ptr [minor],1
    jne shutdown
    cmp byte ptr [timeouts],0
    jne shutdown
    mov eax,[power]
    check "Codec ready bit"
    test byte ptr [power],8
    jz shutdown
    .ifndef VERIFY
    check "AC97 mixer"
    call mixer
    movzx eax,byte ptr [mixerr]
    check "AC97 access"
    cmp byte ptr [mixerr],0
    jne shutdown
    movzx eax,word ptr [codec1+6]
    check "Master volume"
    cmp word ptr [codec1+6],0x0000
    jne shutdown
    movzx eax,word ptr [codec1+10]
    check "PCM volume"
    cmp word ptr [codec1+10],0x0000
    jne shutdown
    .endif
    mov dx,0x224
    mov al,0x22
    out dx,al
    inc dx
    mov al,0xee
    out dx,al
    dec dx
    mov al,4
    out dx,al
    inc dx
    mov al,0xee
    out dx,al
    dec dx
    mov al,0x26
    out dx,al
    inc dx
    mov al,0xee
    out dx,al
.ifdef ENABLE
    mov dx,0xcf8
    mov eax,[saved]
    out dx,eax
    mov dx,offset ready
    mov ah,9
    int 0x21
    mov ax,0x4c00
    int 0x21
.else
    mov si,offset tone
    mov cx,(toneend-tone)/2
play:
    lodsw
    call opl
    loop play
    mov cx,17
    call waitticks
    mov ax,0x12b0
    call opl
    mov byte ptr [stage],4
    test byte ptr [dmamask],2
    jz shutdown
    # Single-cycle DMA, byte count 4096. Select a buffer within a 64 KiB page.
    mov ax,ds
    movzx eax,ax
    shl eax,4
    add eax,offset buf
    mov di,offset buf
    cmp ax,0xf000
    jbe fits
    add eax,4096
    add di,4096
fits:
    mov [address],eax
    push ds
    pop es
    mov cx,256
fill:
    push cx
    mov ax,0xa0a0
    mov cx,4
    rep stosw
    mov ax,0x6060
    mov cx,4
    rep stosw
    pop cx
    loop fill
    # Save the IRQ vector and masked DMA channel's current address and count.
    mov ax,0x350d
    int 0x21
    mov [vector],bx
    mov [vector+2],es
    mov dx,offset irq5
    mov ax,0x250d
    int 0x21
    pushf
    cli
    in al,0x83
    mov [page],al
    out 0x0c,al
    in al,2
    mov [addr0],al
    in al,2
    mov [addr0+1],al
    call count
    mov [cnt0],ax
    mov al,0x49
    out 0x0b,al
    mov ax,[address]
    out 0x0c,al
    out 2,al
    mov al,ah
    out 2,al
    mov al,[address+2]
    out 0x83,al
    mov al,0xff
    out 3,al
    mov al,0x0f
    out 3,al
    call count
    mov [before],ax
    mov al,[pic]
    and al,0xdf
    out 0x21,al
    mov al,1
    out 0x0a,al
    popf
    mov al,0xd1
    call command
    mov al,0x40
    call command
    mov al,131
    call command
    mov al,0x14
    call command
    mov al,0xff
    call command
    mov al,0x0f
    call command
    mov cx,15
    call waitticks
    pushf
    cli
    mov al,[pic]
    out 0x21,al
    mov al,5
    out 0x0a,al
    call count
    mov [after],ax
    in al,2
    mov [endaddr],al
    in al,2
    mov [endaddr+1],al
    mov ax,[addr0]
    out 2,al
    mov al,ah
    out 2,al
    mov al,[page]
    out 0x83,al
    mov ax,[cnt0]
    out 3,al
    mov al,ah
    out 3,al
    popf
    call resetdsp
    push ds
    lds dx,[vector]
    mov ax,0x250d
    int 0x21
    pop ds
    mov byte ptr [stage],5
.endif
.ifdef ENABLE
# Only undo the known Exit-to-DOS configuration, never a generic PCI device.
teardown:
    check "Unexpected PCI command"
    cmp ax,7
    jne finish
    mov al,0x40
    call ymread
    check "Not in SB mode"
    cmp eax,0x80000043
    jne finish
    mov eax,0x8000f860
    call pci
    check "PIRQD changed"
    cmp eax,0x050b0b0b
    jne finish
    mov eax,0x8002383c
    call pci
    check "Yamaha IRQ changed"
    cmp ax,0x0105
    jne finish
    mov eax,0x8000fa3c
    call pci
    check "USB IRQ changed"
    cmp ax,0x0405
    jne finish
    mov byte ptr [resume],1
    pushf
    cli
    in al,0x21
    or al,0x20
    out 0x21,al
    mov al,5
    out 0x0a,al
    mov dx,0x4d0
    in al,dx
    and al,0xdf
    mov [elcr],al
    popf
    call resetdsp
    call timerreset
.endif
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
    cmp byte ptr [offmode],0
    je finish
    mov cx,2
    call waitticks
    mov al,0x54
    call ymread
    check "D3 restore"
    and al,3
    cmp al,3
    jne finish
    mov eax,0x8000f860
    call pci
    check "PIRQD restore"
    cmp eax,0x0b0b0b0b
    jne finish
    mov dx,0xcf8
    mov eax,[saved]
    out dx,eax
    mov dx,offset restored
    mov ah,9
    int 0x21
    mov ax,0x4c00
    int 0x21
.endif
finish:
    mov dx,0xcf8
    mov eax,[saved]
    out dx,eax
.ifndef ENABLE
    mov dx,offset name
    mov ax,0x3d01
    int 0x21
    jc fail
    mov bx,ax
    mov dx,offset report
    mov cx,reportend-report
    mov ah,0x40
    int 0x21
    jc fail
    cmp ax,cx
    jne fail
    mov ah,0x3e
    int 0x21
    jc fail
    cmp byte ptr [stage],5
    jne fail
    cmp word ptr [before],0x0fff
    jne fail
    cmp word ptr [after],0xffff
    jne fail
    cmp word ptr [irqs],1
    jne fail
    cmp byte ptr [timeouts],0
    jne fail
    mov ax,0x4c00
    int 0x21
.endif
fail:
.ifdef ENABLE
    mov dx,[reason]
    mov ah,9
    int 0x21
    mov eax,[observed]
    mov di,offset digits
    mov cx,8
1:  rol eax,4
    mov bl,al
    and bl,15
    cmp bl,10
    jb 2f
    add bl,7
2:  add bl,48
    mov [di],bl
    inc di
    loop 1b
    mov dx,offset digits
    mov ah,9
    int 0x21
.endif
    mov ax,0x4c01
    int 0x21
.ifndef ENABLE
irq5:
    push ax
    push dx
    mov dx,0x22e
    in al,dx
    inc word ptr cs:[irqs]
    in al,0x21
    or al,0x20
    out 0x21,al
    mov al,0x20
    out 0x20,al
    pop dx
    pop ax
    iret
.endif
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
count:
    out 0x0c,al
    in al,3
    mov ah,al
    in al,3
    xchg al,ah
    ret
ymread:
    movzx eax,al
    or eax,0x80023800
pci:
    mov dx,0xcf8
    out dx,eax
    mov dx,0xcfc
    in eax,dx
    ret
ymwrite:
    pushf
    cli
    push eax
    movzx eax,bl
    or eax,0x80023800
    mov dx,0xcf8
    out dx,eax
    pop eax
    mov dx,0xcfc
    out dx,eax
    popf
    ret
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
.include "ymfmix.inc"
tone:
    .word 0x0120,0x0123,0x3040,0x1443,0xf260,0xf263
    .word 0x7580,0x7583,0x00c0,0x44a0,0x32b0
toneend:
.ifdef VERIFY
name: .asciz "C:\\YMF754DS\\YMCHECK.BIN"
.else
name: .asciz "C:\\YMF754DS\\YMPIRQ.BIN"
.endif
report:
stage: .byte 0
pic: .byte 0
dma_cfg: .word 0
dmamask: .byte 0
power: .long 0
legacy: .long 0
fm0: .byte 0
fm1: .byte 0
reset: .byte 0
major: .byte 0
minor: .byte 0
timeouts: .byte 0
before: .word 0
after: .word 0
irqs: .word 0
mixerr: .byte 0
oldvol: .long 0
newvol: .long 0
codec0: .space 12
codec1: .space 12
endaddr: .word 0
address: .long 0
pirq: .long 0
elcr: .byte 0
reportend:
saved: .long 0
vector: .long 0
page: .byte 0
addr0: .word 0
cnt0: .word 0
.ifndef ENABLE
buf: .space 8192
.endif

.ifdef ENABLE
offmode: .byte 0
winmode: .byte 0
restored: .ascii "Yamaha D3 and PIRQD 11 restored.\r\n$"
resume: .byte 0
reason: .word 0
observed: .long 0
digits: .ascii "00000000\r\n$"
ready: .ascii "Yamaha SB Pro 220h IRQ 5 DMA 1 and FM 388h ready. Volume 100%.\r\n$"
.endif
