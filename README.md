# Yamaha YMF754 DOS drivers for Toshiba Tecra 8200

Enable Sound Blaster Pro and AdLib audio in real-mode DOS after leaving
Windows 98 SE. The installer includes the initialization program, the
startup scripts, hardware diagnostics and automatic cleanup on EXIT.

[Download YMF754DS.ZIP](https://github.com/bialasik/yamaha-ymf754-dosdrivers/releases/latest/download/YMF754DS.ZIP) | [SHA-256](https://github.com/bialasik/yamaha-ymf754-dosdrivers/releases/latest/download/SHA256SUMS.txt) | [MIT license](LICENSE)

**Hardware-specific.** Use only on a matching Tecra 8200. The code programs
fixed PCI addresses, the AC'97 codec and interrupt routing. A resource
conflict can hang the computer. Save your work and turn the volume wheel
down before testing. The DOS mixer starts at maximum volume.

## Tested configuration

| Component | Configuration |
| --- | --- |
| Computer | Toshiba Tecra 8200, BIOS 1.50 |
| Audio | Yamaha DS-XG YMF754, 1073:0012, subsystem 1179:0003, 02:07.0 |
| Southbridge | Intel ICH2-M, 8086:244C, 00:1F.0 |
| Software | Windows 98 SE 4.10.2222 A in C:\WINDOWS |
| DOS | Restart in MS-DOS mode, current configuration, XMS, no EMM386 |
| Game | Wolfenstein 3D |

IRQ 5 and DMA 1 must be available in DOS. PIRQD also carries USB at
00:1F.2. Avoid DOS USB drivers and conflicting legacy devices. The program
checks device IDs and register values but cannot detect every conflict.
F8 boot and other laptop models remain unverified.

## Install

1. Extract YMF754DS.ZIP to a separate directory such as C:\YMINST.
   Keep the installer for removal. Use a Windows 98 MS-DOS prompt while
   Windows is running, outside an active DOS audio session.
2. Run SETUP.COM and press I. Any key other than I or U cancels.
3. Choose Start > Shut Down > Restart in MS-DOS mode. Look for the
   Yamaha ready message. Start your game and raise the volume gradually.
4. Quit the game, then type EXIT once to return to Windows.

Setup creates C:\YMF754DS and installs C:\WINDOWS\DOSSTART.BAT. It
renames an existing DOSSTART.BAT to C:\WINDOWS\YM754.BAK. Its previous
commands stay inactive until uninstall. Back up any custom startup code
you need separately. Setup refuses an existing installation directory,
backup or staging file. It leaves Windows audio drivers, AUTOEXEC.BAT,
CONFIG.SYS and the registry untouched. No TSR or DOSKEY is required.

## Game settings

| Option | Value |
| --- | --- |
| Digital audio | Sound Blaster Pro, port 220h, IRQ 5, DMA 1 |
| Music | AdLib / OPL3 at 388h |
| BLASTER | A220 I5 D1 T4 |

## Uninstall

Return to Windows, run the same SETUP.COM and press U. Setup restores the
saved DOSSTART.BAT or removes the installed one if none existed. It checks
the installed startup script and marker first. If you edited the startup
script, save your changes and restore the installed version before retrying.
Keep YM754.BAK safe. Changed runtime files and diagnostic logs are
preserved. Move the remaining C:\YMF754DS directory aside before reinstalling.

## How it works

Windows leaves the Yamaha in D3 with its PCI addresses cleared. YMFON.COM
/WIN checks the hardware profile, wakes the device, restores the three
BARs and enables PC/PCI DMA, SB Pro and FM. It unmutes the codec and
routes PIRQD to IRQ 5. YMSHELL.BAT initializes the card inside a child
COMMAND.COM. Closing that shell returns control to DOSSTART.BAT, which
runs YMEXIT.BAT automatically after successful initialization.

YMFON.COM /OFF stops playback, restores PIRQD to IRQ 11, clears the
temporary BARs and puts the chip back into D3. Windows 98 opens another DOS
prompt after DOSSTART.BAT finishes. YMBACK.COM queues EXIT and Enter
in the empty standard BIOS keyboard buffer and terminates. If the buffer
is busy or nonstandard, type EXIT at the remaining prompt. Use EXIT,
not WIN. If cleanup reports failure, save work and restart the computer.

Logs are under C:\YMF754DS. YMSHELL.TXT shows the session sequence.
YMWIN.TXT and YMRET.TXT show initialization and cleanup results. YMWIN.BIN
and YMRET.BIN capture PCI and interrupt state before and after the session.

## Build and verification

Use GNU Make, Python 3 and the i686-w64-mingw32 GCC and binutils tools.
Run **make package** to create dist/YMF754DS.ZIP and dist/SHA256SUMS.txt.
Run **make test** with DOSBox-X installed for isolated installation and
removal tests. The installer is a self-contained 16-bit DOS program.

The runtime was tested on a physical Tecra 8200 before moving it to the
standalone directory. The packaged runtime matches those files after
substitution of the fixed directory name. Installer tests use emulated
DOS drives. DOSBox-X does not validate Yamaha hardware behavior.

## References

- [Yamaha YMF754 datasheet](https://www.alsa-project.org/files/pub/manuals/yamaha/ymf754.pdf)
- [Intel ICH2 and ICH2-M datasheet](https://www.intel.com/content/dam/doc/datasheet/82801ba-i-o-controller-hub-2-82801bam-i-o-controller-hub-2-mobile-datasheet.pdf)
- [Microsoft KB 138996 - Restarting in MS-DOS mode](https://ftp.zx.net.nz/pub/mirror/ftp.microsoft.com/MISC/KB/en-us/138/996.HTM)
