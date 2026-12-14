# Ligeia Mare

Walk along a hydrocarbon sea on Titan, watch Saturn rise through methane rain, then turn around and watch the waves erase your boot prints.

![The upper half of Saturn and its nearly edge-on rings above Ligeia Mare in a methane shower. The rocky coast curves in from the left.](docs/saturn-in-rain.jpg)

[**Download the demo**](https://github.com/snjax/ligeia-mare/releases/latest) · [Controls](#controls) · [Build from source](#build-from-source) · [Science and artistic choices](#science-and-artistic-choices)

Each of the five downloads fits in **8 KiB (8,192 bytes)**. Native x86-64 or AArch64 assembly drives the simulation and synthesizes stereo audio. A GLSL fragment shader generates the coast, sea, atmosphere and sky. The demo needs no asset files or network connection. Shared libraries are installed separately. On Apple silicon, the 8 KiB limit applies to the [self-extracting launcher](#macos).

## First minute

Hold **Z** at the starting point to follow Saturn. Its centre crosses the local horizontal plane around 18 seconds in. The first shower begins around 31 seconds. The picture above is a frame from the demo at 38 seconds, with the normal telephoto lens. Press **V** to see how Titan’s haze affects the view.

For the first sliver of the planet, press **R**, then **Tab**, and hold **Z**. For a walk, press **R**, hold **W** for three seconds, then hold **X**. Jump with **Space**. Look down after landing to see the pair of boot prints. Hold **T** to speed up the weather and watch the prints fade.

## Run a release

Download the executable for your platform from [Releases](https://github.com/snjax/ligeia-mare/releases/latest). The release also includes `SHA256SUMS` and optional runtime installers for [Windows](https://github.com/snjax/ligeia-mare/releases/latest/download/windows-runtime.py) and [macOS](https://github.com/snjax/ligeia-mare/releases/latest/download/macos-runtime.sh). The installers verify SHA-256 checksums before extracting the upstream libraries.

| Platform | Download | Runtime requirements |
| --- | --- | --- |
| Linux ARM64 | [AArch64 ELF](https://github.com/snjax/ligeia-mare/releases/latest/download/ligeia-mare-linux-arm64) | glibc 2.34+, SDL2, libGL, libbrotlidec and libbrotlicommon, OpenGL 4.3 compatibility profile |
| macOS Apple silicon | [ARM64 launcher](https://github.com/snjax/ligeia-mare/releases/latest/download/ligeia-mare-macos-arm64) | macOS 12+, ARM64 SDL2.framework, OpenGL 4.1 core, system `tar` and `codesign` |
| Linux x86-64 | [x86-64 ELF](https://github.com/snjax/ligeia-mare/releases/latest/download/ligeia-mare-linux-x86_64) | glibc 2.34+, SDL2, libGL, libbrotlidec and libbrotlicommon, OpenGL 4.3 compatibility profile |
| Windows x64 | [Windows PE](https://github.com/snjax/ligeia-mare/releases/latest/download/ligeia-mare-windows-x86_64.exe) | Windows 10 or 11, Universal CRT, 64-bit SDL2 and Brotli DLLs, OpenGL 4.3 compatibility profile |
| macOS Intel | [x86-64 Mach-O](https://github.com/snjax/ligeia-mare/releases/latest/download/ligeia-mare-macos-x86_64) | macOS 12+, SDL2.framework, system [Compression](https://developer.apple.com/documentation/compression/compression_brotli) and OpenGL 4.1 core |

All builds use the graphics driver installed on the host. Hardware acceleration is strongly recommended. On a slow GPU, resize the 1280 × 720 window to reduce the rendering cost. Keep both dimensions at least 128 pixels while walking so the terrain sampler has room to draw.

A stereo output device is optional. The audio mixer runs at 48 kHz. If the device stops taking samples, the demo checks for progress every two seconds and attempts to reopen it.

### Linux

On Ubuntu 24.04, download the file for your architecture and run these commands in the download directory.

```sh
sudo apt install libsdl2-2.0-0 libgl1 libbrotli1
arch=$(uname -m)
if [ "$arch" = aarch64 ]; then arch=arm64; fi
chmod +x "./ligeia-mare-linux-$arch"
"./ligeia-mare-linux-$arch"
```

Mesa users also need a working DRI driver, normally supplied by `libgl1-mesa-dri`. The ARM64 Linux build requires desktop OpenGL 4.3 with compatibility support. An OpenGL ES-only driver cannot run it. On x86-64 systems that prohibit changing page permissions, try the larger `make build/plain` development build.

### Windows

Put `SDL2.dll`, `libbrotlidec.dll` and `libbrotlicommon.dll` beside the EXE. The helper uses the [SDL 2.32.10 x64 ZIP](https://github.com/libsdl-org/SDL/releases/tag/release-2.32.10) and the [MSYS2 UCRT64 Brotli package](https://packages.msys2.org/package/mingw-w64-ucrt-x86_64-brotli). It copies just those three DLLs. Put `windows-runtime.py` in the same folder as the EXE and run these commands there with Python 3.14.

```powershell
py -3.14 .\windows-runtime.py
.\ligeia-mare-windows-x86_64.exe
```

The same helper runs on Linux. Python 3.9–3.13 also requires the `zstd` command for the MSYS2 archive. With Wine and an x86-64 prefix, run these commands after `make windows`.

```sh
python3 scripts/windows-runtime.py build/dist
wine build/dist/ligeia-mare-windows-x86_64.exe
```

### macOS

Choose **ARM64** for Apple silicon or **x86-64** for Intel. Each runs natively on its corresponding processor. The ARM64 build works without Rosetta. Neither build is notarized by Apple.

Run the helper from your download directory to install the [official universal SDL2 framework](https://github.com/libsdl-org/SDL/releases/tag/release-2.32.10) under `~/Library/Frameworks`. The helper uses `curl`, `shasum`, `hdiutil` and `ditto`. You can also install the framework manually in `/Library/Frameworks`. If you previously installed an Intel-only framework on Apple silicon, replace it with the universal version.

```sh
sh macos-runtime.sh
arch=$(uname -m)
chmod +x "./ligeia-mare-macos-$arch"
DYLD_FRAMEWORK_PATH="$HOME/Library/Frameworks" "./ligeia-mare-macos-$arch"
```

**Apple silicon packaging.** The ARM64 Mach-O uses [16 KiB segment alignment](https://github.com/apple-oss-distributions/xnu/blob/main/bsd/kern/mach_loader.c). The file is 32,824 bytes before signing, including the padding between segments. The distributed file is a shell launcher containing a compressed copy of that native executable. It uses the macOS tools `mktemp`, `tail` and `tar` to extract it into a private temporary directory, then `codesign -s -` to apply a [local ad hoc signature](https://developer.apple.com/documentation/macos-release-notes/macos-big-sur-11_0_1-universal-apps-release-notes). It runs the demo and removes the temporary file on exit. No signing certificate is required. The launcher source is in [scripts/pack-macos-arm64.py](scripts/pack-macos-arm64.py).

The first frame includes shader compilation. On a macOS virtual machine with software rendering, this can take several minutes. The startup test appends `small` to open a 160 × 90 preview. For walking, launch without arguments or enlarge the window to at least 128 pixels in height first.

## Controls

Letter keys use physical QWERTY positions.

| Input | Action |
| --- | --- |
| W A S D | Walk forward, left, backward or right |
| Left Shift | Run or speed up the free camera |
| Space | Jump |
| X | Hold to look back and down at the trail |
| E / Q | Detach the camera and move up or down |
| G | Return to walking at the current position |
| Arrow keys | Look around |
| Left mouse button | Capture or release the mouse |
| Right mouse button | Hold to zoom |
| Z | Hold to zoom and follow Saturn |
| Tab | Switch between two longitudes without resetting time |
| V | Toggle the enhanced Saturn view |
| T | Hold to advance the sky, weather, waves and erosion nine times faster |
| P | Pause or resume the simulation. You can still look around and hear the ambience |
| F | Toggle full screen |
| R | Reset position, time, view and footprints |
| Esc | Quit |

## Build from source

Build the two ARM64 targets on Ubuntu 24.04 with Clang, LLVM LLD, GNU Make, Python 3 with `lzma` support and the Brotli CLI. This works on both x86-64 and ARM64 Linux. The assembler and linker need no target sysroot or Apple SDK.

```sh
git clone https://github.com/snjax/ligeia-mare.git
cd ligeia-mare
sudo apt update
sudo apt install make clang lld python3 brotli
make -j2 arm64
```

For **all five builds**, run the following additional commands on x86-64 Linux. On Windows you can build inside Ubuntu on WSL 2.

```sh
sudo apt install nasm binutils libsdl2-dev libgl-dev libbrotli-dev libc6-dev
make -j4 dist
```

Python shortens the shader. NASM assembles the x86-64 code and Clang assembles AArch64. LLD lays out the scenes and links the Apple silicon executable using the Darwin driver. The x86-64 Linux wrapper also requires GNU `strip` with `--strip-section-headers`. The [build workflow](.github/workflows/build.yml) uses Ubuntu 24.04.

| Command | Result |
| --- | --- |
| `make` | Linux demo for the host CPU |
| `make linux-arm64`, `make macos-arm64` | One ARM64 release file in `build/dist/` |
| `make arm64` | Both ARM64 releases |
| `make linux`, `make windows`, `make macos` | One x86-64 executable in `build/dist/` |
| `make dist` | All five release files and the 8,192-byte size check |
| `make sizes` | Build missing targets and report each file size |
| `make build/plain` | x86-64 Linux development executable with directly linked machine code |
| `make clean` | Remove generated files under `build/` and the local `titan` executable |

The size check counts each runnable download in full, including launch code. Test programs, recording tools, unpacked files, screenshots and shared libraries are separate.

### Tests and captures

On ARM64 Linux, `make check-arm64` tests walking, jumping, alternating footprints, landing and the NEON stereo synthesizer. On x86-64, install `qemu-user` and run `make check-arm64 ARM_RUNNER=qemu-aarch64`. The standalone test uses a flat height map. To test the actual release on a native ARM64 desktop, run `python3 tests/smoke.py build/dist/ligeia-mare-linux-arm64 small`.

For headless x86-64 tests on Ubuntu, add the following tools. An interactive session with working OpenGL can use `make check` directly.

```sh
sudo apt install xvfb xauth libgl1-mesa-dri glslang-tools ffmpeg
xvfb-run -a make check
```

`make check` uses Python 3 and GNU `timeout`. It looks for holes below the skyline in 36 telephoto views, stops a dummy audio device to test recovery, checks gait and jump height, and compares the sand after footprint expiry with an untouched reference. It also compares frames from the two OpenGL profiles at three points in the weather cycle. To run the release startup test, use `xvfb-run -a python3 tests/smoke.py ./titan`.

The CI build validates both GLSL shaders with `glslangValidator`. Startup tests run the executables, wait for the first frame and a second of stereo samples, request a normal exit and check both audio channels. Windows CI uses [Mesa for Windows](https://github.com/pal1000/mesa-dist-win/releases/tag/26.3.1) for software OpenGL on a runner without a GPU. That copy of Mesa is only used for testing.

The ARM64 jobs run on Linux ARM64 and Apple silicon. The latter checks the Mach-O architecture before starting the packaged demo. The separate Intel Mac job can also test the x86-64 executable under Rosetta by choosing `macos-15` in **Run workflow**.

The following x86-64 Linux targets use a hidden OpenGL window. The video targets require FFmpeg with libx264 and AAC encoding. Use `xvfb-run -a` before the commands on a headless machine.

| Command | Output |
| --- | --- |
| `make screenshot` | Regenerate the 1600 × 900 README image from the shader |
| `make preview` | 20-second weather and sky tour in `build/titan.mp4` |
| `make steps WIDTH=1280` | Walk, jump and footprint erosion in `build/steps.mp4` |
| `make capture WIDTH=960` | Frame dumper. `build/capture 0 38 80 > frames.rgb` writes three bottom-up RGB24 frames at those scene times in seconds |

## Science and artistic choices

**The shore.** The inlet is procedural, set near [Ligeia Mare](https://planetarynames.wr.usgs.gov/Feature/14400) at 77° N. Titan has [seas of liquid hydrocarbons, methane clouds and a water-ice crust](https://science.nasa.gov/saturn/moons/titan/facts/). The rounded stones take inspiration from [Huygens imagery](https://nssdc.gsfc.nasa.gov/planetary/titan_images.html) taken in another part of Titan.

**Why Saturn rises.** Titan rotates synchronously. The eccentricity of its orbit causes a small apparent swing of Saturn in longitude. The demo approximates this optical libration as `2e sin M`. With `e = 0.029` the amplitude is about 3.3° in longitude and only 0.75° in elevation at this latitude. An observer near the visibility limit sees a partial rise. Tab switches between 89.15° E and 101.30° E while reusing the same inlet. The [orbital period](https://ssd.jpl.nasa.gov/sats/elem/) of about 15.945 Earth days takes 8 minutes 44 seconds in the demo.

**Light and haze.** The code estimates the distance to Saturn, observer parallax, illumination phase, the [flattening of Saturn](https://nssdc.gsfc.nasa.gov/planetary/factsheet/saturnfact.html) and the [main ring radii](https://nssdc.gsfc.nasa.gov/planetary/factsheet/satringfact.html). Rings appear almost edge-on. The Sun follows a summer track at +15° declination. [Titan's haze would obscure Saturn](https://www.astronomy.com/science/would-i-be-able-to-see-saturn-from-the-foggy-surface-of-titan/), so the default view enhances the planet and its reflection. V restores a hazier approximation. This is a visual reconstruction without full radiative transfer, refraction or date-specific ephemerides.

**Weather and waves.** Cloud cover, illumination, methane showers, wind, surface roughness and stereo sound share a weather cycle. The scene draws on [cloud observations](https://science.nasa.gov/missions/webb/webbs-titan-forecast-partly-cloudy-with-occasional-methane-showers/) and [radar measurements of Titan's seas](https://www.nature.com/articles/s41467-024-49837-2). Showers are deliberately frequent. Wave and drop motion use a different time scale from the orbit. Eight travelling waves use [Titan gravity of 1.35 m/s²](https://ntrs.nasa.gov/api/citations/20220016292/downloads/TM-20220016292.pdf#page=117) and approximate finite-depth dispersion, `ω² = gk tanh(kh)`. As the seabed rises, the waves [slow down and shorten](https://geo.libretexts.org/Bookshelves/Oceanography/Introduction_to_Physical_Oceanography_%28Stewart%29/17%3A_Coastal_Processes_and_Tides/17.1%3A_Shoaling_Waves_and_Coastal_Processes). The phase estimate assumes a 1 in 10 beach slope. A separate swash term drives the wet edge. The model omits fluid flow around individual boulders and detailed breaking waves.

**Motion and tracks.** The camera samples a 16 m square patch of seabed at 12.5 cm intervals. A level jump lasts about two seconds and raises the observer by 67.5 cm. Steps are 76 cm apart when walking and 112 cm when running. Each impact triggers a low thud and shifts weight between sides. Beyond 10 cm depth the observer glides above the sea without stepping. The last 64 contacts encode the position, orientation, side and expiry of each boot print. The shader computes tread relief directly on sand. Prints fade in 24 scene seconds or sooner under incoming swash. The lifetime is a visual choice.

## Source map

- [ports/arm64/](ports/arm64/) contains the AArch64 scene, movement code, NEON audio, platform entry points and text stubs for the two macOS libraries.
- [titan.asm](titan.asm) contains the SDL event loop, orbit, weather and stereo synthesizer.
- [walk.inc](walk.inc) and [ground.inc](ground.inc) handle movement and terrain sampling.
- [scene.frag](scene.frag) draws the landscape, footprints, sky and sea. [minify.py](minify.py) shortens the source before compression.
- [intro.asm](intro.asm) and [ports/](ports/) contain the platform entry points. [scene.ld](scene.ld) lays out the shared scene.
- [tests/](tests/) contains the regression checks.

## License

[MIT](LICENSE). The separately installed libraries retain their own licenses.
