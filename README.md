# Yamaha YMF754 DOS drivers

Sound Blaster Pro and AdLib / OPL3 audio on Yamaha DS-XG YMF754 PCI
controllers (1073:0012). Both packages use the same `YMPCI /AUTO`.
On a matching Toshiba Tecra 8200, AUTO prepares PCI resources and
then runs the common audio tests. `YMSTART /TECRA` still selects
the original standalone Tecra initializer explicitly.

| Download | Intended use | Validation |
| --- | --- | --- |
| [YMPCI.ZIP](https://github.com/bialasik/yamaha-ymf754-dosdrivers/releases/download/v1.2.0-rc.2/YMPCI.ZIP) | BIOS-configured YMF754, clean real-mode DOS | Experimental, emulated device tests |
| [YMF754DS.ZIP](https://github.com/bialasik/yamaha-ymf754-dosdrivers/releases/download/v1.2.0-rc.2/YMF754DS.ZIP) | Toshiba Tecra 8200, BIOS 1.50, Windows 98 SE, Restart in MS-DOS mode | AUTO and EXIT tested on hardware |

[SHA-256 checksums](https://github.com/bialasik/yamaha-ymf754-dosdrivers/releases/download/v1.2.0-rc.2/SHA256SUMS.txt) | [MIT license](LICENSE)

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
or PCI slot. YMPCI requires PCI BIOS configuration mechanism 1. The
ordinary path uses the assigned 32-bit memory BAR and PCI INTA line.
It requires D0, a valid BAR0 and enabled memory and I/O decoding.
Digital audio needs bus mastering. Only AUTO can select the Tecra
resource setup described below. /INFO remains read-only.

For Sound Blaster Pro the program accepts IRQ 5, 7, 9, 10 or 11.
It rejects an unmasked IRQ, an unmasked DMA 1 and sharing with another
enabled PCI function, except for the verified PIRQD USB companion on
the Tecra. It cannot rule out every ISA conflict.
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
and the actual IRQ for ordinary SB success. Code 15 means IRQ 5 with
Tecra D3 resume. YMSTART sets BLASTER and marks the Windows session
for hardware cleanup in that case.

### Reporting hardware results

Include CARD.TXT, machine and BIOS model, chipset, DOS version, PC/PCI
cable or D-DMA details, command output and whether FM and digital playback
worked separately. A device in D3 with cleared BARs needs a board-specific
resume procedure. Do not apply Tecra addresses to another system.

## Windows 98 SE package for Tecra 8200

The following installer instructions apply only to YMF754DS.ZIP.
This setup starts AUTO in a DOS shell. Both automatic D3 resume and
manual /TECRA support cleanup on EXIT.

**Hardware-specific.** Use only on a matching Tecra 8200. The Tecra code programs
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
   Check C:\YMF754DS\YMAUTO.TXT for the initial PCI state and result.
   After "Tecra D3 resume" the game can use SB Pro on IRQ 5 and DMA 1.
4. Type EXIT once after quitting the game. If the driver instead reports
   ordinary portable success and asks for a reboot, reboot before Windows.
5. The manual command YMSTART /TECRA uses the original driver when no
   profile is active. Restart before retrying after partial initialization.

When upgrading, run the old uninstaller first and move any remaining
diagnostic directory aside. Keep a copy of the previous installer.

Setup creates C:\YMF754DS and installs C:\WINDOWS\DOSSTART.BAT. It
renames an existing DOSSTART.BAT to C:\WINDOWS\YM754.BAK. Its previous
commands stay inactive until uninstall. Back up any custom startup code
you need separately. Setup refuses an existing installation directory,
backup or staging file. It leaves Windows audio drivers, AUTOEXEC.BAT,
CONFIG.SYS and the registry untouched. No TSR or DOSKEY is required.

### Tecra game settings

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
cleared. AUTO checks PCI 02:07.0, subsystem 1179:0003, ICH2-M, PCI
bridge and USB IDs, legacy ports, clock state, DMA and IRQ routing.
The D3 path verifies the empty resources and bridge windows before
restoring the known BARs and moving PIRQD to IRQ 5. The matching
BIOS D0 layout with IRQ 11 needs only the routing change.
AUTO then uses the common OPL timer, DSP, DMA/IRQ and mixer checks.
If initialization fails after changing the routing, the program
attempts to restore the prior state. Other boards never inherit
the Tecra resource addresses.

YMSHELL.BAT initializes the card inside a child
COMMAND.COM. Closing that shell returns control to DOSSTART.BAT, which
runs YMEXIT.BAT automatically after successful initialization.

YMFON.COM /OFF stops playback, restores PIRQD to IRQ 11, clears the
temporary BARs and puts the chip back into D3. Windows 98 opens another DOS
prompt after DOSSTART.BAT finishes. YMBACK.COM queues EXIT and Enter
in the empty standard BIOS keyboard buffer and terminates. If the buffer
is busy or nonstandard, type EXIT at the remaining prompt. Use EXIT,
not WIN. If cleanup reports failure, save work and restart the computer.

Logs are under C:\YMF754DS. YMSHELL.TXT shows the session sequence.
YMAUTO.TXT shows AUTO results. YMWIN.TXT is for the manual profile.
YMRET.TXT records cleanup. YMWIN.BIN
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

On the physical Tecra, Restart in MS-DOS mode left BAR0 and PCI IRQ at
zero and the controller in D3. AUTO resumed the card, passed the DSP,
FM timer, DMA and IRQ tests and selected A220 I5 D1 T4. After EXIT the
two 525-byte hardware snapshots matched. Windows reported IRQ 11 and
no device error. The manual YMFON.COM matches its 1.1.0 binary.
The installer itself was tested in DOSBox-X.

## References

- [Yamaha YMF754 datasheet, legacy audio and DMA](https://datasheet.octopart.com/YMF754-R-Yamaha-datasheet-181541777.pdf#page=19)
- [PCI BIOS Find PCI Device](https://fd.lod.bz/rbil/interrup/bios_expansion/1ab102.html)
- [Intel ICH2 and ICH2-M datasheet](https://www.intel.com/content/dam/doc/datasheet/82801ba-i-o-controller-hub-2-82801bam-i-o-controller-hub-2-mobile-datasheet.pdf)
- [Microsoft KB 138996 - Restarting in MS-DOS mode](https://ftp.zx.net.nz/pub/mirror/ftp.microsoft.com/MISC/KB/en-us/138/996.HTM)
