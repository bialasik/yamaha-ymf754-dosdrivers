"""Exercise the actual packaged installer on disposable DOSBox-X drives."""
import os
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory
import zipfile

from package import DIST, payload


def run(root, key, expected):
    (root / 'KEY.TXT').write_bytes(key.encode('ascii') + b'\r\n')
    (root / 'LOG.TXT').write_bytes(b'')
    cmd = ['dosbox-x', '-fastlaunch', '-silent', '-nogui', '-defaultconf',
           '-c', f'mount c "{root}"', '-c', 'c:',
           '-c', 'SETUP.COM < KEY.TXT > LOG.TXT', '-c', 'exit']
    subprocess.run(cmd, check=True, timeout=20, capture_output=True,
                   env=dict(os.environ, SDL_VIDEODRIVER='dummy', SDL_AUDIODRIVER='dummy'))
    log = (root / 'LOG.TXT').read_text(encoding='ascii')
    assert expected in log, log


def test(root, original):
    with zipfile.ZipFile(DIST / 'YMF754DS.ZIP') as z:
        z.extract('SETUP.COM', root)
    win = root / 'WINDOWS'
    dest = root / 'YMF754DS'
    hook = win / 'DOSSTART.BAT'
    backup = win / 'YM754.BAK'
    win.mkdir()
    run(root, 'i', 'Stopped.')
    (win / 'WIN.COM').touch()
    (win / 'COMMAND.COM').touch()
    if original is not None:
        hook.write_bytes(original)
    run(root, 'n', 'Cancelled.')
    assert not dest.exists()
    backup.write_bytes(b'keep')
    run(root, 'I', 'Stopped.')
    assert backup.read_bytes() == b'keep'
    backup.unlink()
    run(root, 'i', 'Installed.')
    for name, data in payload().items():
        target = hook if name == hook.name else dest / name
        assert target.read_bytes() == data, name
    run(root, 'I', 'Stopped.')
    assert (backup.read_bytes() if backup.exists() else None) == original
    script = hook.read_bytes()
    hook.write_bytes(script + b'rem local edit\r\n')
    run(root, 'U', 'Stopped.')
    assert hook.read_bytes() == script + b'rem local edit\r\n'
    hook.write_bytes(script)
    if original is not None:
        backup.rename(win / 'OTHER.BAK')
        run(root, 'U', 'Stopped.')
        assert hook.read_bytes() == script
        (win / 'OTHER.BAK').rename(backup)
        (dest / 'YMDOS.BAT').write_bytes(b'changed')
        (dest / 'KEEP.TXT').write_bytes(b'keep')
    run(root, 'u', 'Startup restored.')
    assert (hook.read_bytes() if hook.exists() else None) == original
    assert not backup.exists() and not (win / 'YM754.TMP').exists()
    if original is None:
        assert not dest.exists()
    else:
        assert (dest / 'YMDOS.BAT').read_bytes() == b'changed'
        assert (dest / 'KEEP.TXT').read_bytes() == b'keep'
    print('PASS: original DOSSTART.BAT =', repr(original))


if __name__ == '__main__':
    for old in (None, b'@echo off\r\nrem existing configuration\r\n'):
        with TemporaryDirectory() as tmp:
            test(Path(tmp).resolve(), old)


def batch_test(root):
    # Exercise COMMAND.COM's descending IF ERRORLEVEL checks independently
    # from the PCI device model, including failures with stale BLASTER.
    with zipfile.ZipFile(DIST / 'YMPCI.ZIP') as z:
        z.extract('YMSTART.BAT', root)
    for code in (1, 5, 7, 9, 10, 11, 12):
        # mov ax,4cXXh / int 21h
        (root / 'YMPCI.COM').write_bytes(bytes([0xb8, code, 0x4c, 0xcd, 0x21]))
        (root / 'RESULT.TXT').write_bytes(b'')
        cmd = ['dosbox-x', '-fastlaunch', '-silent', '-nogui', '-defaultconf',
               '-c', f'mount c "{root}"', '-c', 'c:', '-c', 'set BLASTER=old',
               '-c', 'call YMSTART.BAT', '-c', 'echo %BLASTER%>RESULT.TXT', '-c', 'exit']
        subprocess.run(cmd, check=True, timeout=20, capture_output=True,
                       env=dict(os.environ, SDL_VIDEODRIVER='dummy', SDL_AUDIODRIVER='dummy'))
        expected = 'old' if code in (1, 12) else f'A220 I{code} D1 T4'
        actual = (root / 'RESULT.TXT').read_text().strip()
        assert actual == expected, (code, actual)
    print('PASS: YMSTART.BAT BLASTER assignment and failure paths')


if __name__ == '__main__':
    with TemporaryDirectory() as tmp:
        batch_test(Path(tmp).resolve())


def session_test(root, irq, tecra):
    """Run the actual installed session scripts with deterministic driver return codes."""
    install = root / 'YMF754DS'
    install.mkdir()
    for name, data in payload().items():
        (install / name).write_bytes(data)
    for name, code in [('YMPCI.COM', irq), ('YMFON.COM', 0), ('YMFDIAG.COM', 0),
                       ('YMBACK.COM', 0)]:
        (install / name).write_bytes(bytes([0xb8, code, 0x4c, 0xcd, 0x21]))
    batch = ['@echo off', 'set BLASTER=old', r'call C:\YMF754DS\YMSHELL.BAT',
             'echo %BLASTER%>BEFORE.TXT']
    if tecra:
        batch.append('call YMSTART /tecra')
    batch.append('echo %BLASTER%>AFTER.TXT')
    (root / 'CHECK.BAT').write_bytes(('\r\n'.join(batch) + '\r\n').encode())
    cmd = ['dosbox-x', '-fastlaunch', '-silent', '-nogui', '-defaultconf',
           '-c', f'mount c "{root}"', '-c', 'c:', '-c', 'call CHECK.BAT', '-c', 'exit']
    subprocess.run(cmd, check=True, timeout=20, capture_output=True,
                   env=dict(os.environ, SDL_VIDEODRIVER='dummy', SDL_AUDIODRIVER='dummy'))
    before = 'old' if irq == 1 else f'A220 I{5 if irq == 15 else irq} D1 T4'
    assert (root / 'BEFORE.TXT').read_text().strip() == before
    switched = tecra and irq == 1
    assert (install / 'YMTECRA.TAG').exists() == (switched or irq == 15)
    assert (install / 'YMREADY.TAG').exists() == (switched or irq != 1)
    assert (root / 'AFTER.TXT').read_text().strip() == ('A220 I5 D1 T4' if switched else before)


if __name__ == '__main__':
    for result in (1, 5, 7, 15):
        for manual in (False, True):
            with TemporaryDirectory() as tmp:
                session_test(Path(tmp).resolve(), result, manual)
    print('PASS: AUTO, Tecra resume, manual /tecra, no double activation')
