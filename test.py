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
