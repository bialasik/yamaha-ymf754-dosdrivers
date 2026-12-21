"""Build the DOS ZIP with fixed timestamps and CRLF text."""
import hashlib
from pathlib import Path
import sys
import zipfile

BUILD = Path('build')
SRC = Path('src')
DIST = Path('dist')
INSTALLER = BUILD / 'SETUP.COM'
PROGRAMS = ['YMPCI.COM', 'YMFON.COM', 'YMBACK.COM', 'YMFDIAG.COM']
SCRIPTS = ['ymstart.bat', 'ymdos.bat', 'ymexit.bat', 'ymshell.bat', 'dosstart.bat']


def payload():
    return {**{f: (BUILD / f).read_bytes() for f in PROGRAMS},
            **{f.upper(): (SRC / f).read_bytes() for f in SCRIPTS}}


def check():
    setup = INSTALLER.read_bytes()
    assert len(setup) < 0xf000 and b'TRIDTEST' not in setup
    for name, data in payload().items():
        assert 0 < len(data) < 8192, name
        assert data in setup and name.encode() in setup, name
        if name.endswith('.BAT'):
            assert data.isascii() and data.endswith(b'\r\n')
            assert b'\n' not in data.replace(b'\r\n', b'')
            assert all(len(line) < 127 for line in data.splitlines())
    assert (BUILD / 'YMPCI.COM').stat().st_size < 0xf000
    assert b'\r\n' in (SRC / 'ymstart.bat').read_bytes()
    print('Runtime files verified.')


def package():
    DIST.mkdir(exist_ok=True)
    checksums = []
    for name, content in (
        ('YMF754DS.ZIP', {'SETUP.COM': INSTALLER.read_bytes()}),
        ('YMPCI.ZIP', {'YMFON.COM': (BUILD / 'YMFON.COM').read_bytes(),
                       'YMPCI.COM': (BUILD / 'YMPCI.COM').read_bytes(),
                       'YMSTART.BAT': (SRC / 'ymstart.bat').read_bytes()}),
    ):
        checksums.append(write_zip(DIST / name, content))
    (DIST / 'SHA256SUMS.txt').write_text(''.join(checksums))


def write_zip(archive, content):
    for name in ['README', 'LICENSE']:
        src = name + ('.md' if name == 'README' else '')
        content[name + '.TXT'] = Path(src).read_text().replace('\n', '\r\n').encode('ascii')
    with zipfile.ZipFile(archive, 'w') as z:
        for name, data in content.items():
            info = zipfile.ZipInfo(name, (2026, 12, 21, 0, 0, 0))
            info.create_system = 0
            info.external_attr = 32
            z.writestr(info, data, compress_type=zipfile.ZIP_DEFLATED)
    with zipfile.ZipFile(archive) as z:
        assert {k: z.read(k) for k in z.namelist()} == content
    digest = hashlib.sha256(archive.read_bytes()).hexdigest()
    print(archive, digest)
    return f'{digest}  {archive.name}\n'


if __name__ == '__main__':
    check()
    if sys.argv[1:] == ['zip']:
        package()
