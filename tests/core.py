"""Compare the two real draw paths at the same scene times."""
import subprocess


def capture(binary):
    pixels = subprocess.check_output([binary, '0', '38', '60'], timeout=90)
    assert len(pixels) == 3 * 320 * 180 * 3
    assert min(pixels) < 80 and max(pixels) > 180, 'Unexpected dynamic range'
    return pixels


normal = capture('build/compat-test')
core = capture('build/core-test')
# Shader compilers may round differently at sphere edges and wave crests.
error = sum(abs(a - b) for a, b in zip(normal, core)) / len(core)
print(f'Average channel difference between OpenGL profiles: {error:.4f}')
assert error < 1, 'Core renderer differs from the compatibility renderer'
