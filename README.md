# Yamaha YMF754 DOS drivers

Sound Blaster Pro and AdLib / OPL3 audio on Yamaha DS-XG YMF754 PCI
controllers (1073:0012). Both packages use the same portable
`YMPCI /AUTO` by default, including on Toshiba hardware. The Tecra 8200
profile requires an explicit `YMSTART /TECRA`. No automatic fallback occurs.

**1.2.0 release candidate.** On the tested Tecra 8200 after leaving
Windows 98 SE, AUTO found 02:07.0 (subsystem 1179:0003) in D3 with BAR0
and IRQ both zero. It refused initialization before changing any audio
registers. This result applies to Restart in MS-DOS mode. The original
Tecra driver previously played Wolfenstein 3D on this laptop. The new
manual switch has been tested with simulated driver results only.

| Download | Intended use | Validation |
| --- | --- | --- |
| [YMPCI.ZIP](https://github.com/bialasik/yamaha-ymf754-dosdrivers/releases/download/v1.2.0-rc.1/YMPCI.ZIP) | BIOS-configured YMF754, clean real-mode DOS | Experimental, emulated device tests |
| [YMF754DS.ZIP](https://github.com/bialasik/yamaha-ymf754-dosdrivers/releases/download/v1.2.0-rc.1/YMF754DS.ZIP) | Toshiba Tecra 8200, BIOS 1.50, Windows 98 SE, Restart in MS-DOS mode | AUTO detection tested, manual switch pending hardware confirmation |

[SHA-256 checksums](https://github.com/bialasik/yamaha-ymf754-dosdrivers/releases/download/v1.2.0-rc.1/SHA256SUMS.txt) | [MIT license](LICENSE)

Save your work. Turn down the physical volume control before enabling
audio. Both programs set the mixer to maximum. Conflicting hardware
resources can hang the system. Use one package at a time.

## Portable DOS package (experimental)

Extract YMPCI.ZIP into a directory of your choice. Start real-mode DOS
with HIMEM.SYS or equivalent XMS support, without EMM386 or Windows.
Change to the extracted directory. No installation, TSR or startup file
change is required.

1. Run `YMPCI /INFO` first. It reads configuration without changing device
   registers. Check the PCI bus:device.function, subsystem, BAR0, power
   state, legacy registers and assigned IRQ. Use `YMPCI /INFO > CARD.TXT`
   to save a report. A PCI IRQ of 0 or 255 means unassigned.
2. For digital audio and music, verify that ports 220h and 388h and DMA 1
   are free and your board supports PC/PCI or has configured D-DMA.
   Run `YMSTART`. It calls `YMPCI /AUTO` and sets BLASTER only on success.
   Choose Sound Blaster Pro in the game and use the printed IRQ.
   On a matching Tecra 8200 with the original BIOS resources still
   assigned, `YMSTART /TECRA` selects the legacy `YMFON /ON` path
   instead. That path is unverified at the F8 prompt.
3. For FM music alone, run `YMPCI /FM` on a fresh boot with 388h free.
   This path skips the DSP, DMA and IRQ tests. Choose AdLib in the game.
4. Reboot before starting Windows, changing modes or retrying failed
   initialization. The portable package is for a dedicated DOS session.
   The automatic Windows return described below is specific to the Tecra.

### What gets detected

The PCI BIOS identifies a single YMF754 regardless of OEM subsystem ID
or PCI slot. YMPCI uses the assigned 32-bit memory BAR and PCI INTA
line. It never writes motherboard routing registers or assigns BARs.
It requires PCI BIOS configuration mechanism 1, D0 power, a valid BAR0
and enabled memory and I/O decoding. Digital audio needs bus mastering.

For Sound Blaster Pro the program accepts IRQ 5, 7, 9, 10 or 11.
It rejects an unmasked IRQ, a line shared with another enabled PCI
function, and an unmasked DMA 1. It cannot rule out every ISA conflict.
Some games only accept IRQ 5 or 7. A BIOS slot assignment may help.
An IRQ reported by PCI does not prove that the board routes DMA.

- **PC/PCI** requires motherboard support and sometimes a physical
  SB-Link cable. AUTO tries this protocol if D-DMA is disabled. The
  optional `YMPCI /PCPCI` command refuses an enabled D-DMA channel.
- **Distributed DMA** requires a firmware-enabled D-DMA slave base and
  matching host routing for DMA 1. AUTO preserves the existing address.
  Configuring a new D-DMA window requires chipset-specific support.
- **Verification** checks the FM timer, DSP 3.01, a silent 256-byte DMA
  transfer and a pending IRQ at the masked PIC before reporting SB success.
  An IRQ indication is not proof of playback in a particular game.
  A failed probe attempts to restore the saved Yamaha PCI settings.
  A codec reset and DMA programming can still affect hardware until reboot.

Direct YMPCI calls print settings. They cannot change the parent shell
environment. Return codes are 0 for INFO or FM success, 1 for an error
and the actual IRQ for SB success. Use YMSTART for automatic BLASTER.

### Reporting hardware results

Include CARD.TXT, machine and BIOS model, chipset, DOS version, PC/PCI
cable or D-DMA details, command output and whether FM and digital playback
worked separately. A device in D3 with cleared BARs needs a board-specific
resume procedure. Do not apply Tecra addresses to another system.

## Windows 98 SE package for Tecra 8200

The following installer instructions apply only to YMF754DS.ZIP.
This setup starts AUTO in a DOS shell. The optional /TECRA profile
includes automatic cleanup on EXIT for Windows 98 SE.

**Hardware-specific.** Use only on a matching Tecra 8200. The optional profile programs
fixed PCI addresses, the AC'97 codec and interrupt routing. A resource
conflict can hang the computer. Save your work and turn the volume wheel
down before testing. The DOS mixer starts at maximum volume.

### Tested configuration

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

### Install

1. Extract YMF754DS.ZIP to a separate directory such as C:\YMINST.
   Keep the installer for removal. Use a Windows 98 MS-DOS prompt while
   Windows is running, outside an active DOS audio session.
2. Run SETUP.COM and press I. Any key other than I or U cancels.
3. Choose Start > Shut Down > Restart in MS-DOS mode. AUTO runs once.
   Read the result in C:\YMF754DS\YMAUTO.TXT. When AUTO succeeds, use
   the reported IRQ and reboot before Windows, as in the portable package.
4. If AUTO reports "Need D0" on the matching Tecra, type
   `YMSTART /tecra` in the same shell. The full command is
   `C:\YMF754DS\YMSTART.BAT /tecra`. Look for "ready" before playing.
   The AUTO log is kept separate. Avoid switching after a failed DMA
   transfer or partial initialization. Restart instead.
5. After /TECRA or an inactive session, type EXIT once to return to Windows.
   No Tecra teardown is attempted if the profile was never activated.

When upgrading, run the old uninstaller first and move any remaining
diagnostic directory aside. Keep a copy of the previous installer.

Setup creates C:\YMF754DS and installs C:\WINDOWS\DOSSTART.BAT. It
renames an existing DOSSTART.BAT to C:\WINDOWS\YM754.BAK. Its previous
commands stay inactive until uninstall. Back up any custom startup code
you need separately. Setup refuses an existing installation directory,
backup or staging file. It leaves Windows audio drivers, AUTOEXEC.BAT,
CONFIG.SYS and the registry untouched. No TSR or DOSKEY is required.

### Game settings for /TECRA

| Option | Value |
| --- | --- |
| Digital audio | Sound Blaster Pro, port 220h, IRQ 5, DMA 1 |
| Music | AdLib / OPL3 at 388h |
| BLASTER | A220 I5 D1 T4 |

### Uninstall

Return to Windows, run the same SETUP.COM and press U. Setup restores the
saved DOSSTART.BAT or removes the installed one if none existed. It checks
the installed startup script and marker first. If you edited the startup
script, save your changes and restore the installed version before retrying.
Keep YM754.BAK safe. Changed runtime files and diagnostic logs are
preserved. Move the remaining C:\YMF754DS directory aside before reinstalling.

### How it works

On this Tecra, Windows leaves the Yamaha in D3 with its PCI addresses
cleared. Only the explicit /TECRA option calls YMFON.COM /WIN. It checks the hardware profile, wakes the device, restores the three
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
Run **make package** to build both ZIPs and dist/SHA256SUMS.txt.
Run **make test** with DOSBox-X installed for isolated installation and
removal tests. The installer is a self-contained 16-bit DOS program.

Install the Python package unicorn==2.1.4 and run **make test-pci** to
execute YMPCI.COM against a simulated PCI BIOS, PIC, DMA engine and codec.
The model exercises both positive and negative paths. Physical testing on
other motherboards is still needed.

Both YMPCI.COM and YMFON.COM match their 1.1.0 binaries. The new
launcher and installer tests use emulated DOS drives. DOSBox-X does not validate Yamaha hardware behavior.

## References

- [Yamaha YMF754 datasheet, legacy audio and DMA](https://datasheet.octopart.com/YMF754-R-Yamaha-datasheet-181541777.pdf#page=19)
- [PCI BIOS Find PCI Device](https://fd.lod.bz/rbil/interrup/bios_expansion/1ab102.html)
- [Intel ICH2 and ICH2-M datasheet](https://www.intel.com/content/dam/doc/datasheet/82801ba-i-o-controller-hub-2-82801bam-i-o-controller-hub-2-mobile-datasheet.pdf)
- [Microsoft KB 138996 - Restarting in MS-DOS mode](https://ftp.zx.net.nz/pub/mirror/ftp.microsoft.com/MISC/KB/en-us/138/996.HTM)
