# Validate the Tecra PCI layout before changing any resources.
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
.ifndef PORTABLE
    cmp byte ptr [offmode],0
    jne teardown
.endif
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
    jmp check_ports
active:
    check "Expected Windows D3 profile"
    cmp byte ptr [winmode],0
    jne finish
.endif
    and al,7
    check "PCI command"
    cmp al,7
    jne finish
check_ports:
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

.endif
