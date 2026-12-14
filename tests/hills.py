"""Test land/sky classification directly, before atmospheric shading."""
from pathlib import Path
import subprocess
import sys

if sys.argv[1:] == ['--shader']:
    # Reuse the normal camera and terrain functions. Integer capture times
    # select 36 successive telephoto views along the far ridge.
    src = Path('scene.frag').read_text()
    main = src[:src.index('    vec3 p=ro+hit*d;')]
    main = main.replace('1.19*v[1].z', '1.19*.225')
    main = main.replace('float a=v[1].x,b=v[1].y;', 'float a=.556+.0025*time,b=.05;')
    print(main + '    color=vec4(float(hit>=stop));\n}')
    sys.exit()

w, h = 960, 540
holes = 0
with subprocess.Popen(['build/hills', *map(str, range(36))], stdout=subprocess.PIPE) as demo:
    for i in range(36):
        frame = demo.stdout.read(3*w*h)
        assert len(frame) == 3*w*h, frame[:250]
        mask = frame[::3]
        # Rows are bottom-up. Only inspect the sky and land above the sea.
        for x in range(w):
            column = mask[(h-1)*w+x:104*w:-w]
            start = column.find(b'\0')
            if start >= 0:
                holes += column[start:].count(255)
    assert demo.wait() == 0
    assert 0 in mask and 255 in mask, 'Expected a ridge and sky in the last frame'
print('Sky pixels below the ridge in 36 frames:', holes)
assert holes == 0
