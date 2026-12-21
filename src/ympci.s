# Board-independent YMF754 path for a BIOS-configured, powered PCI device.
# No chipset writes, PCI resource allocation or interrupt vector changes.
.intel_syntax noprefix
.code16
.text
.equ PORTABLE,1
.macro say msg
    mov dx,offset \msg
    mov ah,9
    int 0x21
.endm
.macro read reg,target
    mov al,\reg
    call ymread
    mov [\target],eax
.endm
.macro field msg,value
    say \msg
    mov eax,[\value]
    call hex
.endm
start:
    cld
    smsw ax
    test al,1
    jnz realmode
    mov ax,0x1600
    int 0x2f
    test al,al
    jnz realmode
    mov si,0x81
    movzx cx,byte ptr [0x80]
    test cx,cx
    jz probe
args:
    lodsb
    cmp al,32
    jne option
    loop args
    jmp probe
option:
    cmp al,'/'
    jne usage
    dec cx
    mov di,si
    jcxz usage
upper:
    lodsb
    cmp al,97
    jb 1f
    and al,0xdf
1:
    mov [si-1],al
    loop upper
    mov byte ptr [si],0
    cmp dword ptr [di],0x4f464e49
    jne tryfm
    cmp byte ptr [di+4],0
    je probe
tryfm:
    cmp word ptr [di],0x4d46
    jne trysb
    cmp byte ptr [di+2],0
    jne usage
    mov byte ptr [mode],1
    jmp probe
trysb:
    cmp dword ptr [di],0x4f545541
    jne pcarg
    cmp byte ptr [di+4],0
    jne usage
    mov byte ptr [mode],3
    jmp probe
pcarg:
    cmp dword ptr [di],0x43504350
    jne usage
    cmp word ptr [di+4],0x0049
    jne usage
    mov byte ptr [mode],2
    jmp probe
usage:
    say help
    jmp fail
realmode:
    say realmsg
    jmp fail

probe:
    mov ax,0xb101
    stc
    int 0x1a
    jc nobios
    test ah,ah
    jnz nobios
    cmp edx,0x20494350
    jne nobios
    test al,1
    jz nobios
    mov [lastbus],cl
    xor si,si
    call find
    jc missing
    test ah,ah
    jnz missing
    mov [bdf],bx
    mov si,1
    call find
    jnc ambiguous
    cmp ah,0x86
    jne nobios
    movzx eax,word ptr [bdf]
    shl eax,8
    or eax,0x80000000
    mov [base],eax
    mov al,0
    call ymread
    cmp eax,0x00121073
    jne missing
    jmp report
find:
    mov ax,0xb102
    mov cx,0x0012
    mov dx,0x1073
    stc
    int 0x1a
    ret
nobios:
    say biosmsg
    jmp fail
ambiguous:
    say multimsg
    jmp fail
missing:
    say absentmsg
    jmp fail
report:
    read 0x04,cmd
    read 0x10,bar
    read 0x2c,subsys
    read 0x3c,line
    read 0x40,legacy
    read 0x48,power
    read 0x4c,clock
    read 0x54,pm
    read 0x60,ports
    say devmsg
    mov al,[bdf+1]
    call hexbyte
    mov dl,':'
    mov ah,2
    int 0x21
    mov al,[bdf]
    shr al,3
    call hexbyte
    mov dl,'.'
    mov ah,2
    int 0x21
    movzx ax,byte ptr [bdf]
    and ax,7
    call decimal
    field submsg,subsys
    field barmsg,bar
    field cmdmsg,cmd
    field pmmsg,pm
    field portmsg,ports
    field legmsg,legacy
    field linemsg,line
    field dmamsg,clock
    say irqmsg
    movzx ax,byte ptr [line]
    call decimal
    say crlf
    cmp byte ptr [mode],0
    jne enable
    test byte ptr [pm],3
    jnz info_sleep
    test byte ptr [clock],1
    jz unknown
    say ddinfo
    jmp advice
unknown:
    say pcinfo
    jmp advice
info_sleep:
    say inactiveinfo
advice:
    say help
    jmp ok
enable:
    # Only AUTO may select the laptop resource setup. INFO stays read-only.
    cmp byte ptr [mode],3
    jne ordinary
    cmp dword ptr [base],0x80023800
    jne ordinary
    cmp dword ptr [subsys],0x00031179
    jne ordinary
    cmp dword ptr [pm],3
    je tecra
    # Clean DOS boot with BIOS-assigned resources and shared IRQ 11.
    cmp dword ptr [pm],0
    jne ordinary
    cmp word ptr [line],0x010b
    jne ordinary
    cmp dword ptr [bar],0xf7df8000
    jne ordinary
    jmp tecra
ordinary:
    test byte ptr [pm],3
    jnz inactive
    mov eax,[bar]
    cmp eax,0x100000
    jb inactive
    test ax,0x7fff
    jnz inactive
    cmp eax,0xffff8000
    je inactive
    mov al,[cmd]
    and al,7
    mov ah,al
    and ah,3
    cmp ah,3
    jne inactive
    cmp byte ptr [mode],1
    je command_ok
    cmp al,7
    jne inactive
command_ok:
    test word ptr [legacy],0x8000
    jnz disabled
    test byte ptr [legacy],15
    jnz inuse
disabled:
    mov ax,0x4300
    int 0x2f
    cmp al,0x80
    jne noxms
    cmp byte ptr [mode],1
    je configure
    test byte ptr [clock],1
    jz pc
    cmp byte ptr [mode],3
    jne ddmaerr
    mov ax,[clock]
    cmp ax,0x100
    jb ddmaerr
    and ax,15
    cmp ax,1
    jne ddmaerr
    or dword ptr [desired],0x10000000
    say distributed
    jmp chosen
pc:
    say wired
chosen:
    cmp byte ptr [line+1],1
    jne noirq
    mov al,[line]
    xor bx,bx
lookup:
    cmp al,[irqs+bx]
    je found
    inc bx
    cmp bx,5
    jb lookup
    jmp noirq
found:
    mov [desired+1],bl
    mov cl,al
    mov ax,1
    shl ax,cl
    mov [irqmask],ax
    in al,0xa1
    mov ah,al
    in al,0x21
    test ax,[irqmask]
    jz noirq
    in al,0x0f
    test al,2
    jz busy
    call shared
    jc conflict
    jmp configure
inactive:
    say offmsg
    jmp fail
noirq:
    say irqerr
    jmp fail
ddmaerr:
    say dderr
    jmp fail
busy:
    say dmaerr
    jmp fail
conflict:
    say sharemsg
    jmp fail
inuse:
    say usedmsg
    jmp fail
noxms:
    say xmsmsg
    jmp fail

configure:
    # Keep the existing SB base untouched for FM only.
    mov eax,[ports]
    mov ax,0x388
    cmp byte ptr [mode],1
    jne both
    mov dword ptr [desired],0x80000002
    jmp program
both:
    mov eax,0x02200388
program:
    mov [wantedports],eax
    mov bl,0x60
    call ymwrite
    mov al,0x60
    call ymread
    cmp eax,[wantedports]
    jne rollback
.include "power.inc"
    mov al,0x4c
    call ymread
    cmp ax,[clock]
    jne rollback
    mov eax,[desired]
    mov bl,0x40
    call ymwrite
    mov cx,4
    call waitticks
    mov al,0x40
    call ymread
    cmp eax,[desired]
    jne rollback
    mov al,0x48
    call ymread
    test al,8
    jz rollback
    call timerreset
    mov dx,0x388
    in al,dx
    test al,0xe0
    jnz rollback
    mov ax,0xff02
    call opl
    mov ax,0x2104
    call opl
    mov cx,2
    call waitticks
    mov dx,0x388
    in al,dx
    push ax
    call timerreset
    pop ax
    and al,0xe0
    cmp al,0xc0
    jne rollback
    cmp byte ptr [mode],1
    je mix
    call resetdsp
    cmp al,0xaa
    jne rollback
    mov al,0xe1
    call command
    call receive
    cmp al,3
    jne rollback
    call receive
    cmp al,1
    jne rollback
    call dmatest
    jc dmafailed
mix:
    call mixer
    cmp byte ptr [mixerr],0
    jne rollback
    cmp word ptr [codec1+6],0
    jne rollback
    cmp word ptr [codec1+10],0
    jne rollback
    cmp byte ptr [mode],1
    je fmon
.include "sbvol.inc"
    cmp byte ptr [resume],0
    je plain
    say resumed
    # Tell YMSTART that this IRQ 5 session requires D3 cleanup on EXIT.
    mov ax,0x4c0f
    int 0x21
plain:
    say blaster
    movzx ax,byte ptr [line]
    call decimal
    say suffix
    mov al,[line]
    mov ah,0x4c
    int 0x21
fmon:
    say fmmsg
ok:
    mov ax,0x4c00
    int 0x21
dmafailed:
    say probeerr
rollback:
    cmp byte ptr [stage],0
    jne shutdown
    mov eax,[legacy]
    mov bl,0x40
    call ymwrite
    mov eax,[ports]
    mov bl,0x60
    call ymwrite
    mov eax,[clock]
    mov bl,0x4c
    call ymwrite
    mov eax,[power]
    mov bl,0x48
    call ymwrite
    say initerr
fail:
    mov ax,0x4c01
    int 0x21

# Scan enabled PCI functions on buses reported by the PCI BIOS.
shared:
    xor bx,bx
scan:
    cmp bx,[bdf]
    je advance
    cmp byte ptr [stage],0
    je inspect
    cmp bx,0x00fa
    je advance
inspect:
    movzx eax,bx
    shl eax,8
    or eax,0x80000000
    mov esi,eax
    call pci
    cmp ax,0xffff
    je advance
    mov eax,esi
    mov al,4
    call pci
    test al,7
    jz advance
    mov eax,esi
    mov al,0x3c
    call pci
    test ah,ah
    jz advance
    cmp al,[line]
    je collision
advance:
    inc bx
    jz free
    cmp bh,[lastbus]
    jbe scan
free:
    clc
    ret
collision:
    stc
    ret

# Only configuration mechanism 1. Keep CF8 and IF intact on each access.
ymread:
    movzx eax,al
    or eax,[base]
pci:
    pushf
    cli
    push ecx
    mov ecx,eax
    mov dx,0xcf8
    in eax,dx
    xchg eax,ecx
    out dx,eax
    mov dx,0xcfc
    in eax,dx
    xchg eax,ecx
    mov dx,0xcf8
    out dx,eax
    mov eax,ecx
    pop ecx
    popf
    ret
ymwrite:
    push eax
    pushf
    cli
    push eax
    mov dx,0xcf8
    in eax,dx
    push eax
    movzx eax,bl
    or eax,[base]
    out dx,eax
    pop ecx
    pop eax
    mov dx,0xcfc
    out dx,eax
    mov dx,0xcf8
    mov eax,ecx
    out dx,eax
    popf
    pop eax
    ret

# Test a short silent block with the PIC line still masked. A completed
# DMA count alone does not demonstrate that the interrupt reached the PIC.
pending:
    mov al,0x0a
    out 0x20,al
    out 0xa0,al
    in al,0xa0
    mov ah,al
    in al,0x20
    test ax,[irqmask]
    ret
dmatest:
    call pending
    jnz dmafail
    mov ax,ds
    movzx eax,ax
    shl eax,4
    add eax,offset buf
    cmp ax,0xff00
    jbe fits
    add eax,256
fits:
    mov [addr],eax
    pushf
    cli
    in al,0x83
    mov [page],al
    out 0x0c,al
    in al,2
    mov [orig],al
    in al,2
    mov [orig+1],al
    in al,3
    mov [orig+2],al
    in al,3
    mov [orig+3],al
    mov al,0x49
    out 0x0b,al
    mov ax,[addr]
    out 2,al
    mov al,ah
    out 2,al
    mov al,[addr+2]
    out 0x83,al
    mov al,255
    out 3,al
    xor al,al
    out 3,al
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
    mov al,255
    call command
    xor al,al
    call command
    mov cx,5
    call waitticks
    pushf
    cli
    mov al,5
    out 0x0a,al
    out 0x0c,al
    in al,3
    mov [final],al
    in al,3
    mov [final+1],al
    in al,2
    mov [endaddr],al
    in al,2
    mov [endaddr+1],al
    mov al,[page]
    out 0x83,al
    mov ax,[orig]
    out 2,al
    mov al,ah
    out 2,al
    mov ax,[orig+2]
    out 3,al
    mov al,ah
    out 3,al
    call pending
    setnz [seen]
    popf
    call resetdsp
    cmp al,0xaa
    jne dmafail
    cmp byte ptr [timeouts],0
    jne dmafail
    cmp byte ptr [seen],1
    jne dmafail
    cmp word ptr [final],0xffff
    jne dmafail
    mov ax,[addr]
    add ax,256
    cmp ax,[endaddr]
    jne dmafail
    clc
    ret
dmafail:
    stc
    ret
decimal:
    xor dx,dx
    mov bx,10
    div bx
    push dx
    test ax,ax
    jz digit
    call decimal
digit:
    pop dx
    add dl,'0'
    mov ah,2
    int 0x21
    ret
hexbyte:
    movzx eax,al
    shl eax,24
    mov cx,2
    jmp nextdigit
hex:
    mov cx,8
nextdigit:
    rol eax,4
    push eax
    and al,15
    cmp al,10
    jb number
    add al,7
number:
    add al,'0'
    mov dl,al
    mov ah,2
    int 0x21
    pop eax
    loop nextdigit
    ret
.include "sound.inc"
.include "ymfmix.inc"
help: .ascii "YMPCI /INFO (read only), /FM (OPL), /AUTO (SB Pro + OPL), /PCPCI\r\n$"
ddinfo: .ascii "D-DMA slave enabled. Host routing still needs a transfer test.\r\n$"
pcinfo: .ascii "D-DMA slave disabled. PC/PCI wiring cannot be inferred from PCI IDs.\r\n$"
inactiveinfo: .ascii "Device is not in D0. No automatic wake-up on unknown hardware.\r\n$"
realmsg: .ascii "Use real DOS without Windows or EMM386.\r\n$"
biosmsg: .ascii "PCI BIOS with configuration mechanism 1 required.\r\n$"
multimsg: .ascii "Multiple YMF754 devices. No card selected.\r\n$"
absentmsg: .ascii "YMF754 1073:0012 not found.\r\n$"
devmsg: .ascii "YMF754 1073:0012 PCI=$"
submsg: .ascii " SUBSYS=$"
barmsg: .ascii "\r\nBAR0=$"
cmdmsg: .ascii " STATUS:CMD=$"
pmmsg: .ascii " PM=$"
portmsg: .ascii "\r\nSB:FM=$"
legmsg: .ascii " LEGACY=$"
linemsg: .ascii " INT=$"
irqmsg: .ascii "\r\nPCI IRQ (0/255 unassigned): $"
crlf: .ascii "\r\n$"
dmamsg: .ascii "\r\nPOWER2:DDMA=$"
wired: .ascii "Testing PC/PCI DMA 1.\r\n$"
distributed: .ascii "Testing firmware-enabled D-DMA 1.\r\n$"
dderr: .ascii "D-DMA already enabled. Need /AUTO and valid slave base.\r\n$"
offmsg: .ascii "Need D0, BAR0, IO and memory decoding, plus bus master for SB.\r\n$"
irqerr: .ascii "Need masked PCI INTA on IRQ 5,7,9,10 or 11. Try /FM alone.\r\n$"
dmaerr: .ascii "DMA 1 is unmasked. Try /FM alone.\r\n$"
sharemsg: .ascii "Another enabled PCI function shares this IRQ. Try /FM alone.\r\n$"
usedmsg: .ascii "Legacy audio already enabled. Start from a clean DOS boot.\r\n$"
xmsmsg: .ascii "XMS required. Load HIMEM.SYS.\r\n$"
probeerr: .ascii "DMA/IRQ test failed. Check the motherboard DMA path and DMA 1 routing.\r\n$"
initerr: .ascii "Initialization failed. Reboot before retrying.\r\n$"
fmmsg: .ascii "OPL timer OK. FM enabled at 388h. Reboot before Windows.\r\n$"
blaster: .ascii "DSP, FM timer and DMA/IRQ checks passed. Reboot before Windows.\r\nSET BLASTER=A220 I$"
suffix: .ascii " D1 T4\r\n$"
mode: .byte 0
lastbus: .byte 0
bdf: .word 0
base: .long 0
bar: .long 0
cmd: .long 0
subsys: .long 0
ports: .long 0
wantedports: .long 0
legacy: .long 0
power: .long 0
clock: .long 0
pm: .long 0
line: .long 0
desired: .long 0x80000043
irqs: .byte 5,7,9,10,11
irqmask: .word 0
timeouts: .byte 0
seen: .byte 0
page: .byte 0
orig: .long 0
addr: .long 0
final: .word 0
endaddr: .word 0
mixerr: .byte 0
oldvol: .long 0
newvol: .long 0
codec0: .space 12
codec1: .space 12
buf: .fill 512,1,0x80

# Use the same guarded resource preparation and undo as manual /TECRA.
# Only the preparation is board-specific. Continue through the normal
# timer, DSP, DMA/IRQ and AC97 tests, without running a second initializer.
.equ ENABLE,1
.macro check label
    mov word ptr [why],offset 9f
    jmp 8f
9:  .ascii "\label\r\n$"
8:
.endm
tecra:
    mov dx,0xcf8
    in eax,dx
    mov [saved],eax
    mov ax,0x4300
    int 0x2f
    cmp al,0x80
    jne noxms
    mov eax,0x8000f000
    call pci
    cmp eax,0x24488086
    jne ordinary
    mov eax,0x8000fa00
    call pci
    cmp eax,0x24428086
    jne ordinary
    say tcmsg
.include "tcinit.inc"
    mov dx,0xcf8
    mov eax,[saved]
    out dx,eax
    read 0x10,bar
    cmp eax,0xf7df8000
    jne shutdown
    read 0x3c,line
    cmp ax,0x0105
    jne shutdown
    mov word ptr [irqmask],0x20
    # Only the known USB companion may follow PIRQD to IRQ 5.
    check "IRQ 5 conflict"
    call shared
    jc shutdown
    check "audio test"
    say tcroute
    jmp configure
.include "tcroute.inc"
.include "tcundo.inc"
finish:
    mov dx,0xcf8
    mov eax,[saved]
    out dx,eax
    say tcerror
    mov dx,[why]
    mov ah,9
    int 0x21
    jmp fail
tcmsg: .ascii "AUTO: checking Tecra 8200 resources.\r\n$"
tcroute: .ascii "AUTO: Tecra PCI resources ready. Testing PC/PCI DMA 1 and IRQ 5.\r\n$"
resumed: .ascii "AUTO: Tecra D3 resume, DSP, FM timer and DMA/IRQ checks passed.\r\nSET BLASTER=A220 I5 D1 T4\r\n$"
tcerror: .ascii "Tecra AUTO failed: $"
why: .word 0
saved: .long 0
stage: .byte 0
resume: .byte 0
winmode: .byte 0
pic: .byte 0
elcr: .byte 0
dmamask: .byte 0
dma_cfg: .word 0
pirq: .long 0
