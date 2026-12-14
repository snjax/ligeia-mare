"""Create one runnable 8 KiB file using the tools shipped with macOS."""
import io
import lzma
import struct
import sys
import tarfile
from pathlib import Path

# The arm64 Mach-O has 16 KiB segment alignment. Keep that padding in
# the XZ stream. macOS signs the temporary executable with a local ad hoc
# identity, so the download contains neither a certificate nor page hashes.
stub = b'''#!/bin/sh
set -e;PATH=/bin:/usr/bin
d=$(mktemp -d)
trap 'rm -f "$d/m";rmdir "$d"' EXIT
trap : TERM
tail -n+10 "$0"|tar -xf - -C "$d"
codesign -s - "$d/m"
DYLD_FRAMEWORK_PATH="$HOME/Library/Frameworks" "$d/m" "$@"
exit
'''
assert stub.count(b'\n') == 9
payload = bytearray(Path(sys.argv[1]).read_bytes())
if payload[:8] != bytes.fromhex('cffaedfe0c000001'):
    raise SystemExit('Expected an arm64 Mach-O')
# Keep the deployment target and SDK version. Omit the local LLD
# version so equivalent builds on different hosts have the same hash.
pos = 32
for _ in range(struct.unpack_from('<I', payload, 16)[0]):
    cmd, size = struct.unpack_from('<II', payload, pos)
    if cmd == 0x32:  # LC_BUILD_VERSION
        for tool in range(pos + 24, pos + size, 8):
            if struct.unpack_from('<I', payload, tool)[0] == 4:  # TOOL_LLD
                struct.pack_into('<I', payload, tool + 4, 0)
    pos += size
stream = io.BytesIO()
with tarfile.open(fileobj=stream, mode='w', format=tarfile.USTAR_FORMAT) as archive:
    member = tarfile.TarInfo('m')
    member.size = len(payload)
    member.mode = 0o755
    archive.addfile(member, io.BytesIO(payload))
options = dict(id=lzma.FILTER_LZMA2, dict_size=32768, lc=2, lp=0, pb=0,
               mf=lzma.MF_BT2, nice_len=32, depth=1000)
packed = lzma.compress(stream.getvalue(), check=lzma.CHECK_CRC32, filters=[options])
out = Path(sys.argv[2])
out.write_bytes(stub + packed)
out.chmod(0o755)
