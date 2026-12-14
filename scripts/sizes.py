"""No files beyond 8 KiB may enter a release."""
import sys
from pathlib import Path

for name in sys.argv[1:]:
    path = Path(name)
    size = path.stat().st_size
    print(f'{size:5d} bytes  {path}')
    if not 0 < size <= 8192:
        raise SystemExit(f'{path} fails the 8 KiB limit')
