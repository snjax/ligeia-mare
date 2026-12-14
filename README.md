# Ligeia Mare

Walk along a hydrocarbon sea on Titan, watch Saturn rise through methane rain, then turn around and watch the waves erase your boot prints.

![The upper half of Saturn and its nearly edge-on rings above Ligeia Mare in a methane shower. The rocky coast curves in from the left.](docs/saturn-in-rain.jpg)

[**Download the demo**](https://github.com/snjax/ligeia-mare/releases/latest) · [Controls](#controls) · [Build from source](#build-from-source) · [Science and artistic choices](#science-and-artistic-choices)

Each x86-64 executable fits in **8 KiB (8,192 bytes)**. NASM code drives the simulation and synthesizes stereo audio. A GLSL fragment shader generates the coast, sea, atmosphere and sky. The demo needs no asset files or network connection. Shared libraries are installed separately and excluded from the size budget.

## First minute

Hold **Z** at the starting point to follow Saturn. Its centre crosses the local horizontal plane around 18 seconds in. The first shower begins around 31 seconds. The picture above is a frame from the demo at 38 seconds, with the normal telephoto lens. Press **V** to see how Titan’s haze affects the view.

For the first sliver of the planet, press **R**, then **Tab**, and hold **Z**. For a walk, press **R**, hold **W** for three seconds, then hold **X**. Jump with **Space**. Look down after landing to see the pair of boot prints. Hold **T** to speed up the weather and watch the prints fade.

## Run a release

Download the executable for your platform from [Releases](https://github.com/snjax/ligeia-mare/releases/latest). The release also includes `SHA256SUMS` and optional runtime installers for [Windows](https://github.com/snjax/ligeia-mare/releases/latest/download/windows-runtime.py) and [macOS](https://github.com/snjax/ligeia-mare/releases/latest/download/macos-runtime.sh). The installers verify SHA-256 checksums before extracting the upstream libraries.

| Platform | Executable | Runtime requirements |
| --- | --- | --- |
| Linux x86-64 | [Linux ELF](https://github.com/snjax/ligeia-mare/releases/latest/download/ligeia-mare-linux-x86_64) | glibc 2.34+, SDL2, libGL, libbrotlidec and libbrotlicommon, OpenGL 4.3 compatibility profile |
| Windows x64 | [Windows PE](https://github.com/snjax/ligeia-mare/releases/latest/download/ligeia-mare-windows-x86_64.exe) | Windows 10 or 11, Universal CRT, 64-bit SDL2 and Brotli DLLs, OpenGL 4.3 compatibility profile |
| macOS Intel | [macOS Mach-O](https://github.com/snjax/ligeia-mare/releases/latest/download/ligeia-mare-macos-x86_64) | macOS 12+, SDL2.framework, system [Compression](https://developer.apple.com/documentation/compression/compression_brotli) and OpenGL 4.1 core |

All three use the graphics driver installed on the host. Hardware acceleration is strongly recommended. On a slow GPU, resize the 1280 × 720 window to reduce the rendering cost. Keep both dimensions at least 128 pixels while walking so the terrain sampler has room to draw.

A stereo output device is optional. The audio mixer runs at 48 kHz. If the device stops taking samples, the demo checks for progress every two seconds and attempts to reopen it.

### Linux

On Ubuntu 24.04, install the runtime libraries and run from the download directory.

```sh
sudo apt install libsdl2-2.0-0 libgl1 libbrotli1
chmod +x ligeia-mare-linux-x86_64
./ligeia-mare-linux-x86_64
```

Mesa users also need a working DRI driver, normally supplied by `libgl1-mesa-dri`. Systems that prohibit changing page permissions at runtime can use the larger `make build/plain` development build.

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

The demo is an x86-64 executable. Apple silicon Macs need [Rosetta](https://support.apple.com/en-us/102527) on a macOS version that supports it. The executable is unsigned and has no Apple notarization.

Run the helper from your download directory to install the [official SDL2 framework](https://github.com/libsdl-org/SDL/releases/tag/release-2.32.10) under `~/Library/Frameworks`. The script uses the macOS tools `curl`, `shasum`, `hdiutil` and `ditto`. You can also install the framework manually in `/Library/Frameworks`. Run the executable from its download directory.

```sh
sh macos-runtime.sh
chmod +x ligeia-mare-macos-x86_64
DYLD_FRAMEWORK_PATH="$HOME/Library/Frameworks" ./ligeia-mare-macos-x86_64
```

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

An x86-64 Linux toolchain produces all three native formats. The Windows and macOS targets need no platform SDK. On Windows you can build inside Ubuntu on WSL 2 and run the PE file on Windows. Use a fresh checkout and run commands from its root.

```sh
git clone https://github.com/snjax/ligeia-mare.git
cd ligeia-mare
sudo apt update
sudo apt install make nasm lld binutils python3 brotli libsdl2-dev libgl-dev libbrotli-dev libc6-dev
make -j3 dist
```

GNU Make coordinates the build. Python 3 shortens the shader, NASM emits x86-64 code, LLVM's ELF linker `ld.lld` lays out the scene, and the Brotli command compresses it. The Linux wrapper also requires the development libraries and GNU `strip` with `--strip-section-headers`. The two other wrappers are assembled directly by NASM. The [build workflow](.github/workflows/build.yml) uses Ubuntu 24.04 with NASM 2.16.01, LLD 18.1.3 and Brotli 1.1.0. The runtime helpers are also in [scripts/](scripts/).

| Command | Result |
| --- | --- |
| `make` | Linux demo in `./titan` |
| `make linux`, `make windows`, `make macos` | One executable in `build/dist/` |
| `make dist` | All three executables and the 8,192-byte size check |
| `make sizes` | Build missing targets and report each file size |
| `make build/plain` | Linux development executable with directly linked machine code |
| `make clean` | Remove generated files under `build/` and the local `titan` executable |

The size limit applies to the three release executables. Test programs, recording tools, screenshots and dependency libraries are separate. The release programs expand their built-in scene in memory. The first page holds the instructions and becomes read-only and executable after decompression. The remaining pages hold data.

### Tests and captures

For headless tests on Ubuntu, add the following tools. An interactive session with working OpenGL can use `make check` directly.

```sh
sudo apt install xvfb xauth libgl1-mesa-dri glslang-tools ffmpeg
xvfb-run -a make check
```

`make check` uses Python 3 and GNU `timeout`. It looks for holes below the skyline in 36 telephoto views, stops a dummy audio device to test recovery, checks gait and jump height, and compares the sand after footprint expiry with an untouched reference. It also compares frames from the two OpenGL profiles at three points in the weather cycle. To run the release startup test, use `xvfb-run -a python3 tests/smoke.py ./titan`.

The CI build validates both GLSL shaders with `glslangValidator`. Startup tests run the executables, wait for the first frame and a second of stereo samples, request a normal exit and check both audio channels. Windows CI uses [Mesa for Windows](https://github.com/pal1000/mesa-dist-win/releases/tag/26.3.1) for software OpenGL on a runner without a GPU. That copy of Mesa is only used for testing.

The Mac test runs on Intel by default. To run the same executable under Rosetta on Apple silicon, select **Run workflow** in [Build and test](https://github.com/snjax/ligeia-mare/actions/workflows/build.yml) and choose `macos-15`.

The following Linux targets use a hidden OpenGL window. The video targets require FFmpeg with libx264 and AAC encoding. Use `xvfb-run -a` before the commands on a headless machine.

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

- [titan.asm](titan.asm) contains the SDL event loop, orbit, weather and stereo synthesizer.
- [walk.inc](walk.inc) and [ground.inc](ground.inc) handle movement and terrain sampling.
- [scene.frag](scene.frag) draws the landscape, footprints, sky and sea. [minify.py](minify.py) shortens the source before compression.
- [intro.asm](intro.asm) and [ports/](ports/) contain the platform entry points. [scene.ld](scene.ld) lays out the shared scene.
- [tests/](tests/) contains the regression checks.

## License

[MIT](LICENSE). The separately installed libraries retain their own licenses.
