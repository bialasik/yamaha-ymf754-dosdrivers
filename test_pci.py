"""Run YMPCI.COM in Unicorn with a small deterministic PCI/ISA device model."""
from pathlib import Path
from unicorn import Uc, UC_ARCH_X86, UC_MODE_16, UC_HOOK_INTR, UC_HOOK_INSN
from unicorn import UC_HOOK_MEM_READ, UC_HOOK_MEM_WRITE
from unicorn.x86_const import (UC_X86_INS_IN, UC_X86_INS_OUT, UC_X86_REG_AX,
    UC_X86_REG_BX, UC_X86_REG_CX, UC_X86_REG_DX, UC_X86_REG_EDX, UC_X86_REG_SI,
    UC_X86_REG_ES, UC_X86_REG_EFLAGS, UC_X86_REG_CS, UC_X86_REG_SS, UC_X86_REG_DS,
    UC_X86_REG_SP)


def run(option='', irq=7, bdf=0x010b, bar=0xd1200000, pm=0, shared=False,
        multiple=False, absent=False, dma=True, pic=True, masked=True,
        busy=False, cmd=7, xms=True, bad_dsp=False, active=False, bios=True, ddma=0,
        tecra=False, bad_bridge=False, bad_sub=False, wrong_chip=False):
    if tecra:
        bdf = 0x238
        bar = 0xf7df8000
        irq = 5
    cpu = Uc(UC_ARCH_X86, UC_MODE_16)
    cpu.mem_map(0, 0x100000)
    if bar:
        cpu.mem_map(bar, 0x8000)
    seg = 0x2000
    start = seg << 4
    for reg in (UC_X86_REG_CS, UC_X86_REG_DS, UC_X86_REG_SS, UC_X86_REG_ES):
        cpu.reg_write(reg, seg)
    cpu.reg_write(UC_X86_REG_SP, 0xfffe)
    cpu.mem_write(start + 0x100, Path('build/YMPCI.COM').read_bytes())
    tail = (' ' + option).encode('ascii') if option else b''
    cpu.mem_write(start + 0x80, bytes([len(tail)]) + tail + b'\r')
    # Far XMS stub returns success and RETF.
    cpu.mem_write(0x700, bytes.fromhex('b80100cb'))
    base = 0x80000000 | (bdf << 8)
    dev = {0: 0x00121073, 4: cmd, 0x10: bar, 0x2c: 0x99991234,
           0x3c: 0x100 | irq, 0x40: 3 if active else 0x1800bf80,
           0x48: 0xff050000, 0x4c: 0x1fff0000 | ddma, 0x54: pm, 0x60: 0x02400388}
    board = {}
    if tecra:
        dev.update({4: 0 if pm else 7, 0x10: 0 if pm else bar,
                    0x14: 1 if pm else 0xdf41, 0x18: 1 if pm else 0xdf3d,
                    0x2c: 0x00031179 if not bad_sub else 0x12341179,
                    0x3c: 0x19050100 if pm else 0x1905010b, 0x60: 0x02200388})
        board = {0x8000f000: 0x24488086, 0x8000fa00: 0x24428086,
                 0x8000f020: 0 if bad_bridge else 0xf7d0f7d0, 0x8000f01c: 0xd0d0,
                 0x8000f800: 0 if wrong_chip else 0x244c8086, 0x8000f890: 0x54f5,
                 0x8000f860: 0x0b0b0b0b, 0x8000fa3c: 0x40b, 0x8000fa04: 7}
    board_saved = board.copy()
    saved = dev.copy()
    reads, writes, results, log, dsp, mmio = [], [], [], [], [], []
    cf8 = 0x12673450
    read, write = cpu.reg_read, cpu.reg_write

    def interrupt(u, n, data):
        ax, dx = read(UC_X86_REG_AX), read(UC_X86_REG_DX)
        if n == 0x21 and ax >> 8 == 9:
            log.append(bytes(u.mem_read(start + dx, 180)).split(b'$')[0].decode())
        elif n == 0x21 and ax >> 8 == 2:
            log.append(chr(dx & 255))
        elif n == 0x21 and ax >> 8 == 0x4c:
            results.append(ax & 255)
            u.emu_stop()
        elif n == 0x2f and ax in (0x1600, 0x4300):
            write(UC_X86_REG_AX, 0x80 if xms and ax == 0x4300 else 0)
        elif n == 0x2f and ax == 0x4310:
            write(UC_X86_REG_ES, 0)
            write(UC_X86_REG_BX, 0x700)
        elif n == 0x1a:
            err = False
            if ax == 0xb101:
                write(UC_X86_REG_AX, int(bios))
                write(UC_X86_REG_CX, bdf >> 8)
                write(UC_X86_REG_EDX, 0x20494350)
            else:
                assert ax == 0xb102 and dx == 0x1073 and read(UC_X86_REG_CX) == 0x12
                err = absent or (read(UC_X86_REG_SI) != 0 and not multiple)
                write(UC_X86_REG_AX, 0x8600 if err else 0)
                write(UC_X86_REG_BX, bdf)
            write(UC_X86_REG_EFLAGS, (read(UC_X86_REG_EFLAGS) & ~1) | int(err))
        else:
            raise AssertionError((n, ax))

    fm = 0
    opl = 0
    sent = False
    channel = []
    pos = 0

    def inp(u, port, size, data):
        nonlocal pos
        if port == 0xcf8:
            return cf8
        if port == 0xcfc:
            reads.append(cf8)
            if cf8 & 0xffffff00 == base:
                return dev.get(cf8 & 255, 0)
            if cf8 in board:
                return board[cf8]
            if shared and cf8 & 0xffffff00 == 0x80001000:
                return {0: 0x1234, 4: 7, 0x3c: 0x100 | irq}.get(cf8 & 255, 0)
            return 0xffffffff
        if port in (0x21, 0xa1):
            return 255 if masked else 0
        if port in (0x20, 0xa0):
            return ((1 << irq) >> (8 if port == 0xa0 else 0)) & 255 if sent and pic else 0
        if port == 0x0f:
            return 0 if busy else 15
        if port == 0x388:
            return fm
        if port == 0x22e:
            return 128 if dsp else 0
        if port == 0x22a:
            return dsp.pop(0)
        if port in (2, 3) and sent and dma:
            value = 0xffff if port == 3 else (channel[0] | channel[1] << 8) + 256
            pos ^= 1
            return (value >> (0 if pos else 8)) & 255
        return 0

    def out(u, port, size, value, data):
        nonlocal cf8, fm, opl, sent
        if port == 0xcf8:
            cf8 = value
            return
        writes.append((port, value))
        if tecra and port == 0xcff:
            assert cf8 == 0x8000f860
            board[cf8] = (value << 24) | 0x0b0b0b
        elif tecra and port == 0xcfc and cf8 == 0x8000fa3c:
            board[cf8] = 0x400 | value
        elif tecra and port == 0xcfc and (cf8 & 255) in (4, 0x10, 0x14, 0x18, 0x3c, 0x54):
            assert cf8 & 0xffffff00 == base
            reg = cf8 & 255
            if reg == 0x3c:
                value |= 0x19050100
            if reg in (0x14, 0x18):
                value |= 1
            dev[reg] = value
        elif port == 0xcfc:
            assert cf8 & 0xffffff00 == base and cf8 & 255 in (0x40, 0x48, 0x4c, 0x60)
            dev[cf8 & 255] = 8 if cf8 & 255 == 0x48 and value == 0 else value
        elif port == 0x388:
            opl = value
        elif port == 0x389 and opl == 4:
            fm = 0xc0 if value == 0x21 else 0
        elif port == 0x226 and not value:
            dsp[:] = [0 if bad_dsp else 0xaa]
        elif port == 0x22c and value == 0xe1:
            dsp.extend([3, 1])
        elif port == 0x22c and value == 0x14:
            sent = True
        elif port == 2:
            channel.append(value)

    ticks = 0

    def tick(u, access, addr, size, value, data):
        nonlocal ticks
        ticks += 1
        u.mem_write(0x46c, ticks.to_bytes(4, 'little'))

    def codec(u, access, addr, size, value, data):
        mmio.append(addr)
        if addr == bar + 0x62:
            u.mem_write(bar + 0x64, b'AK' if value == 0x807c else bytes(2))

    cpu.hook_add(UC_HOOK_INTR, interrupt)
    cpu.hook_add(UC_HOOK_INSN, inp, None, 1, 0, UC_X86_INS_IN)
    cpu.hook_add(UC_HOOK_INSN, out, None, 1, 0, UC_X86_INS_OUT)
    cpu.hook_add(UC_HOOK_MEM_READ, tick, None, 0x46c, 0x46f)
    if bar:
        cpu.hook_add(UC_HOOK_MEM_WRITE, codec, None, bar, bar + 0x7fff)
    cpu.emu_start(start + 0x100, start + 0xffff, count=2000000)
    text = ''.join(log)
    assert results and cf8 == 0x12673450, text
    if results[0] == 1:
        assert board == board_saved, (board, text)
        assert dev == saved, (dev, saved, text)
    if results[0] > 1 or (results[0] == 0 and option.upper() == '/FM'):
        assert bar + 0x80 in mmio, text
    return results[0], text, writes, dev


if __name__ == '__main__':
    for opt in ('', '/info', '/INFO'):
        rc, text, writes, _ = run(opt)
        assert 'PCI=01:01.3' in text and not writes and not rc and 'IRQ (0/255 unassigned): 7' in text, text
    for number, line in enumerate((5, 7, 9, 10, 11)):
        rc, text, writes, dev = run('/pcpci', irq=line, bdf=0x300 + line, bar=0xe1188000)
        assert rc == line and f'A220 I{line} D1 T4' in text, text
        assert dev[0x40] == (0x80000043 | number << 8)
    for kwargs in (dict(bios=False), dict(absent=True), dict(multiple=True),
                   dict(pm=3), dict(cmd=0), dict(bar=0), dict(irq=255),
                   dict(irq=0), dict(irq=3), dict(shared=True), dict(busy=True),
                   dict(masked=False), dict(xms=False), dict(active=True)):
        rc, text, writes, _ = run('/PCPCI', **kwargs)
        assert rc == 1 and not writes, (kwargs, text)
    for kwargs in (dict(dma=False), dict(pic=False), dict(bad_dsp=True)):
        rc, text, writes, _ = run('/PCPCI', **kwargs)
        assert rc == 1 and writes and 'failed' in text, text
    rc, text, writes, dev = run('/fm', irq=255, busy=True, masked=False)
    assert not rc and dev[0x40] == 0x80000002, text
    assert all(port in (0xcfc, 0x388, 0x389) for port, _ in writes)
    rc, text, _, dev = run('/auto', ddma=0xd011)
    assert rc == 7 and dev[0x4c] == 0xd011 and dev[0x40] == 0x90000143, text
    assert run('/auto', ddma=1)[0] == 1
    assert run('/pcpci', ddma=0xd011)[0] == 1
    assert run('/auto')[0] == 7
    assert run('/fm', cmd=3)[0] == 0
    assert run('/auto', cmd=3)[0] == 1
    for pm in (0, 3):
        rc, text, writes, dev = run('/auto', tecra=True, pm=pm)
        assert rc == (15 if pm else 5) and 'A220 I5 D1 T4' in text, text
        assert dev[0x10] == 0xf7df8000 and dev[0x3c] & 255 == 5 and dev[0x54] == 0
    for kw in (dict(bad_sub=True), dict(wrong_chip=True), dict(bad_bridge=True),
               dict(busy=True), dict(masked=False), dict(xms=False)):
        rc, text, writes, _ = run('/auto', tecra=True, pm=3, **kw)
        assert rc == 1 and not writes, (text, kw)
    for kw in (dict(bad_dsp=True), dict(dma=False), dict(pic=False), dict(shared=True)):
        rc, text, writes, _ = run('/auto', tecra=True, pm=3, **kw)
        assert rc == 1 and writes, (text, kw)
    assert run('/info', tecra=True, pm=3)[2] == []
    print('PASS: Tecra D0/D3 startup, resource checks and rollback')
    print('PASS: PCI discovery, 5 IRQs, refusal paths, rollback and FM-only')
