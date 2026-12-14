"""Install only the three x64 runtime DLLs next to the Windows demo."""
import hashlib
import io
from pathlib import Path
import subprocess
import sys
import tarfile
import urllib.request
import zipfile


def fetch(url, digest):
    print('Downloading', url)
    with urllib.request.urlopen(url, timeout=60) as response:
        data = response.read()
    if hashlib.sha256(data).hexdigest() != digest:
        raise SystemExit(f'Checksum mismatch for {url}')
    return data


def runtime():
    sdl = fetch('https://github.com/libsdl-org/SDL/releases/download/'
                'release-2.32.10/SDL2-2.32.10-win32-x64.zip',
                '6cf9706eefd0a4a06dc764007934d428afaf029fabdd408a9e646048c91e18fb')
    brotli = fetch('https://repo.msys2.org/mingw/ucrt64/'
                   'mingw-w64-ucrt-x86_64-brotli-1.2.0-1-any.pkg.tar.zst',
                   '9cc89665496ea504751476eafba15c71c554aaf3004babc2004f7c07ffd60514')
    with zipfile.ZipFile(io.BytesIO(sdl)) as source:
        files = {'SDL2.dll': source.read('SDL2.dll')}
    if sys.version_info < (3, 14):
        brotli = subprocess.check_output(['zstd', '-dc'], input=brotli)
    with tarfile.open(fileobj=io.BytesIO(brotli)) as source:
        for name in ('libbrotlicommon.dll', 'libbrotlidec.dll'):
            files[name] = source.extractfile('ucrt64/bin/' + name).read()
    return files


if __name__ == '__main__':
    destination = Path(sys.argv[1] if len(sys.argv) > 1 else '.')
    files = runtime()
    destination.mkdir(parents=True, exist_ok=True)
    for name, data in files.items():
        path = destination / name
        if path.exists() and path.read_bytes() != data:
            raise SystemExit(f'{path} already contains a different version')
    for name, data in files.items():
        path = destination / name
        if not path.exists():
            path.write_bytes(data)
        print(path)
