# Self-contained 16-bit installer. No PCI access; the payload is never run here.
.intel_syntax noprefix
.code16
.text
start:
    cld
    push ds
    pop es
    mov dx,offset intro
    call print
    mov ah,1
    int 0x21
    and al,0xdf
    cmp al,'I'
    je install
    cmp al,'U'
    je remove
    mov dx,offset cancelled
    jmp done

install:
    mov dx,offset wincom
    call exists
    jc refused
    mov dx,offset shell
    call exists
    jc refused
    mov dx,offset backup
    call absent
    jc refused
    mov dx,offset temporary
    call absent
    jc refused
    mov dx,offset startup
    call exists
    jc no_old
    test cx,0x10
    jnz refused
    jmp have_old
no_old:
    cmp ax,2
    jne refused
    mov byte ptr [state],0
have_old:
    mov dx,offset folder
    mov ah,0x39
    int 0x21
    jc refused
    mov si,offset files
copy_next:
    cmp si,offset files_end
    je activate
    call put
    jc rollback
    add si,6
    jmp copy_next
activate:
    mov si,offset stage
    call put
    jc rollback
    cmp byte ptr [state],0
    je promote
    mov dx,offset startup
    mov di,offset backup
    call rename
    jc unstaged
promote:
    mov dx,offset temporary
    mov di,offset startup
    call rename
    jnc installed
    cmp byte ptr [state],0
    je unstaged
    mov dx,offset backup
    mov di,offset startup
    call rename
    jc recovery
unstaged:
    mov dx,offset temporary
    call delete
rollback:
    # SI points just past the files successfully created by this invocation.
    cmp si,offset files
    je discard
    sub si,6
    mov dx,[si]
    call delete
    jmp rollback
discard:
    call rmdir
    mov dx,offset failed
    jmp error
installed:
    mov dx,offset success
    jmp done

remove:
    mov dx,offset temporary
    call absent
    jc refused
    mov si,offset active
    call matches
    jc changed
    mov si,offset marker
    call matches
    jnc restore_old
    mov byte ptr [state],0
    call matches
    jc changed
    mov dx,offset backup
    call absent
    jc refused
    jmp deactivate
restore_old:
    mov dx,offset backup
    call exists
    jc refused
    test cx,0x10
    jnz refused
deactivate:
    mov dx,offset startup
    mov di,offset temporary
    call rename
    jc refused
    cmp byte ptr [state],0
    je clean
    mov dx,offset backup
    mov di,offset startup
    call rename
    jnc clean
    mov dx,offset temporary
    mov di,offset startup
    call rename
    jc recovery
    jmp refused
clean:
    mov dx,offset temporary
    call delete
    mov si,offset files
clean_next:
    call matches
    jc preserve
    mov dx,[si]
    call delete
preserve:
    add si,6
    cmp si,offset files_end
    jb clean_next
    call rmdir
    mov dx,offset removed
    jmp done
refused:
    mov dx,offset blocked
    jmp error
changed:
    mov dx,offset edited
    jmp error
recovery:
    mov dx,offset rescue
error:
    call print
    mov ax,0x4c01
    int 0x21
done:
    call print
    mov ax,0x4c00
    int 0x21
print:
    mov ah,9
    int 0x21
    ret
exists:
    mov ax,0x4300
    int 0x21
    ret
absent:
    call exists
    jnc bad
    cmp ax,2
    jne bad
    clc
    ret
bad:
    stc
    ret
rename:
    mov ah,0x56
    int 0x21
    ret
delete:
    mov ah,0x41
    int 0x21
    ret
rmdir:
    mov dx,offset folder
    mov ah,0x3a
    int 0x21
    ret

# Each table entry has a filename, an address and a byte count.
put:
    mov dx,[si]
    xor cx,cx
    mov ah,0x5b
    int 0x21
    jc bad
    mov bx,ax
    mov dx,[si+2]
    mov cx,[si+4]
    mov ah,0x40
    int 0x21
    jc close_bad
    cmp ax,[si+4]
    jne close_bad
    mov ah,0x3e
    int 0x21
    jc erase_bad
    call matches
    jnc verified
    jmp erase_bad
close_bad:
    mov ah,0x3e
    int 0x21
erase_bad:
    mov dx,[si]
    call delete
    stc
verified:
    ret

# Read one extra byte so appended edits prevent deletion too.
matches:
    mov dx,[si]
    mov ax,0x3d00
    int 0x21
    jc bad
    mov bx,ax
    mov cx,[si+4]
    inc cx
    mov dx,offset buffer
    mov ah,0x3f
    int 0x21
    pushf
    push ax
    mov ah,0x3e
    int 0x21
    pop ax
    popf
    jc bad
    cmp ax,[si+4]
    jne bad
    push si
    mov cx,ax
    mov si,[si+2]
    mov di,offset buffer
    repe cmpsb
    pop si
    jne bad
    clc
    ret

intro: .ascii "Yamaha YMF754 DOS audio 1.2.0-rc.1 - Windows 98 SE. Default AUTO, optional /TECRA\r\n"
       .ascii "Setup replaces C:\\WINDOWS\\DOSSTART.BAT and saves an existing file as\r\n"
       .ascii "C:\\WINDOWS\\YM754.BAK. Use only on matching hardware. Turn volume down.\r\n"
       .ascii "[I] Install   [U] Uninstall   [Other] Cancel  $"
cancelled: .ascii "\r\nCancelled.\r\n$"
success: .ascii "\r\nInstalled. Read README.TXT before using Restart in MS-DOS mode.\r\n$"
failed: .ascii "\r\nInstall failed. Check free space and write permissions.\r\n$"
blocked: .ascii "\r\nStopped. Check C:\\WINDOWS, existing installation, YM754.BAK and YM754.TMP.\r\n$"
edited: .ascii "\r\nStopped. DOSSTART.BAT or installation marker missing or modified.\r\n$"
rescue: .ascii "\r\nRename failed. Inspect YM754.BAK and YM754.TMP in C:\\WINDOWS.\r\n$"
removed: .ascii "\r\nStartup restored. Logs and modified files may remain in C:\\YMF754DS.\r\n$"
folder: .asciz "C:\\YMF754DS"
wincom: .asciz "C:\\WINDOWS\\WIN.COM"
shell: .asciz "C:\\WINDOWS\\COMMAND.COM"
startup: .asciz "C:\\WINDOWS\\DOSSTART.BAT"
backup: .asciz "C:\\WINDOWS\\YM754.BAK"
temporary: .asciz "C:\\WINDOWS\\YM754.TMP"
marker_path: .asciz "C:\\YMF754DS\\INSTALL.DAT"
state: .ascii "YMF754DS-1.2.0-rc.1"
state_end:
hook: .incbin "src/dosstart.bat"
hook_end:
.macro payload id,name,source
\id\()_path: .asciz "C:\\YMF754DS\\\name"
\id: .incbin "\source"
\id\()_end:
.endm
payload pcidriver,YMPCI.COM,build/YMPCI.COM
payload launcher,YMSTART.BAT,src/ymstart.bat
payload on,YMFON.COM,build/YMFON.COM
payload diag,YMFDIAG.COM,build/YMFDIAG.COM
payload back,YMBACK.COM,build/YMBACK.COM
payload shellbat,YMSHELL.BAT,src/ymshell.bat
payload exitbat,YMEXIT.BAT,src/ymexit.bat
payload dosbat,YMDOS.BAT,src/ymdos.bat
.macro entry id
    .word \id\()_path,\id,\id\()_end-\id
.endm
files:
    entry pcidriver
    entry launcher
    entry on
    entry diag
    entry back
    entry shellbat
    entry exitbat
    entry dosbat
marker: .word marker_path,state,state_end-state
files_end:
stage: .word temporary,hook,hook_end-hook
active: .word startup,hook,hook_end-hook
buffer: .space 8192
