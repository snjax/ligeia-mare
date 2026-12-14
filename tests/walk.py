"""Compare exact pairs of landing-site frames, holding weather constant."""
import subprocess

size = 320 * 180 * 3
data = subprocess.check_output(['build/walk'])
assert len(data) == 4 * size, len(data)
fresh, expired, sand, later = [data[i:i+size] for i in range(0, len(data), size)]
for lo, hi in [(0, 160), (160, 320)]:
    red = (3 * (y * 320 + x) for y in range(180) for x in range(lo, hi))
    changes = sum(abs(fresh[i] - sand[i]) > 4 for i in red)
    assert changes > 100, f'Missing boot on the {lo}..{hi} side ({changes} changed pixels)'
assert expired == later, 'Traces still visible after expiry'
print('Gait, jump, landing and print expiry OK')
