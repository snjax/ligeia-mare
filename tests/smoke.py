"""Launch the real application and exercise its graphics and audio startup."""
from array import array
import math
import os
import signal
import subprocess
import sys
import time
from pathlib import Path

out = Path('build/test.pcm').resolve()
out.unlink(missing_ok=True)
env = dict(os.environ, SDL_AUDIODRIVER='disk', SDL_DISKAUDIOFILE=str(out))
cmd = [str(Path(sys.argv[1]).resolve()), *sys.argv[2:]]
# Apple's software renderer can spend minutes compiling the first draw.
start = time.monotonic()
deadline = start + (540 if sys.platform == 'darwin' else 120)
# Signal both the macOS ARM launch script and its native child.
group = sys.platform == 'darwin'
with subprocess.Popen(cmd, env=env, start_new_session=group) as app:
    try:
        while time.monotonic() < deadline:
            if app.poll() is not None:
                raise SystemExit(f'Early exit with status {app.returncode}')
            if out.exists() and out.stat().st_size >= 384000:
                print(f'Captured one second of audio after {time.monotonic() - start:.1f} seconds')
                break
            time.sleep(0.5)
        else:
            raise SystemExit('No stereo audio after startup')
        if sys.platform == 'win32':
            subprocess.run(['powershell', '-NoProfile', '-Command',
                            f'if (!(Get-Process -Id {app.pid}).CloseMainWindow()) {{exit 1}}'],
                           check=True)
        elif group:
            os.killpg(app.pid, signal.SIGTERM)
        else:
            app.send_signal(signal.SIGTERM)  # SDL turns SIGTERM into SDL_QUIT
        if app.wait(timeout=90):
            raise SystemExit(f'Shutdown failed with status {app.returncode}')
    finally:
        if app.poll() is None:
            if group:
                os.killpg(app.pid, signal.SIGKILL)
            else:
                app.kill()
pcm = array('f', out.read_bytes())
assert len(pcm) >= 96000 and len(pcm) % 2 == 0
assert all(map(math.isfinite, pcm)), 'Invalid PCM samples'
left, right = pcm[::2], pcm[1::2]
assert any(left) and any(right) and left != right, 'Missing stereo audio'
print('Scene started and produced stereo audio')
