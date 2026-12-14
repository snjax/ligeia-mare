NASM ?= nasm
CLANG ?= clang
MACH_LINKER ?= $(LINKER) -flavor darwin
LINKER ?= ld.lld
LDLIBS = --no-as-needed -lSDL2 -lGL -lbrotlidec -ldl -lc
LDFLAGS = -L/usr/lib/x86_64-linux-gnu -L/usr/lib64 -L/usr/lib \
          -dynamic-linker /lib64/ld-linux-x86-64.so.2 -z noexecstack -z noseparate-code --hash-style=sysv
WIDTH ?= 960
HEIGHT = $$(( $(WIDTH) * 9 / 16 ))

ifeq ($(shell uname -m),aarch64)
all: linux-arm64
else
all: titan
endif

.DELETE_ON_ERROR:

ASM = titan.asm ground.inc walk.inc ports/api.inc ports/windows.inc ports/core.inc
STRIP = strip --strip-section-headers $@ 2>/dev/null || strip -s $@

# Pack the NASM scene, GLSL and imports in one stream for the small build.
# The capture, tests and plain executable use the same scene directly.
build/demo: $(ASM) scene.ld build/sky.frag
	$(NASM) -felf64 -DTINY -o build/demo.o $<
	$(LINKER) -T scene.ld --oformat=binary -o $@ build/demo.o
	test "$$(wc -c < $@)" -le 65536

build/intro.o: intro.asm build/demo
	brotli -f -q 11 -o build/demo.br build/demo
	$(NASM) -felf64 -o $@ $<

titan: build/intro.o intro.ld Makefile
	$(LINKER) $(LDFLAGS) -T intro.ld -s -o $@ $< -lSDL2 -lGL -lbrotlidec -lc
	$(STRIP)
	wc -c $@

build:
	mkdir -p $@

build/sky.frag: scene.frag minify.py | build
	python3 minify.py < $< > build/sky.frag

build/sky.br: build/sky.frag
	brotli -f -q 11 -o $@ $<

build/titan.o: $(ASM) build/sky.br
	$(NASM) -felf64 -o $@ $<

build/plain: build/titan.o Makefile
	$(LINKER) $(LDFLAGS) -s -o $@ $< $(LDLIBS)
	$(STRIP)
	wc -c $@

capture: $(ASM) build/sky.br $(if $(findstring -DCORE,$(OPTIONS)),build/core.br)
	$(NASM) -felf64 -DCAPTURE=$(WIDTH) $(OPTIONS) -o build/capture.o $<
	$(LINKER) $(LDFLAGS) -o build/capture build/capture.o $(LDLIBS)

# Render offline from the same fragment program and PCM generator.
preview: MOVIE = titan
steps: MOVIE = steps
steps: ROUTE = -DSTROLL
preview steps:
	$(MAKE) capture OPTIONS="-DTOUR $(ROUTE)"
	build/capture 3>build/stereo.f32 | ffmpeg -loglevel error -y -f rawvideo -pix_fmt rgb24 \
	    -s $(WIDTH)x$(HEIGHT) -r 30 -i - -vf 'vflip,fade=out:st=19.4:d=0.6,format=yuv420p' \
	    -c:v libx264 -preset medium -crf 24 build/video.mp4
	test "$$(wc -c < build/stereo.f32)" -eq 7680000
	ffmpeg -loglevel error -y -i build/video.mp4 -f f32le -ar 48000 -ac 2 -i build/stereo.f32 \
	    -af 'afade=in:d=0.2,afade=out:st=19.4:d=0.6' -c:v copy -c:a aac -b:a 144k -movflags +faststart build/$(MOVIE).mp4
	rm -f build/video.mp4 build/stereo.f32

clean:
	rm -rf build titan

.PHONY: all capture preview steps clean

# The diagnostic shaders and fault injection stay out of release files.
.PHONY: check
check: build/sky.br build/core.br
	python3 tests/hills.py --shader >build/hills.frag
	brotli -f -o build/hills.br build/hills.frag
	$(NASM) -felf64 -DCAPTURE=960 -DCHECK_HILLS -o build/hills.o titan.asm
	$(LINKER) $(LDFLAGS) -o build/hills build/hills.o $(LDLIBS)
	timeout 90s python3 tests/hills.py
	$(NASM) -felf64 -DCHECK_AUDIO -o build/stall.o titan.asm
	$(LINKER) $(LDFLAGS) -o build/stall build/stall.o $(LDLIBS)
	SDL_AUDIODRIVER=dummy timeout 20s build/stall
	@echo 'Audio recovery and clock OK'
	$(NASM) -felf64 -DCAPTURE=320 -DCHECK_WALK -o build/walk.o titan.asm
	$(LINKER) $(LDFLAGS) -o build/walk build/walk.o $(LDLIBS)
	timeout 30s python3 tests/walk.py
	$(NASM) -felf64 -DCAPTURE=320 -o build/compat-test.o titan.asm
	$(NASM) -felf64 -DCAPTURE=320 -DCORE -o build/core-test.o titan.asm
	$(LINKER) $(LDFLAGS) -o build/compat-test build/compat-test.o $(LDLIBS)
	$(LINKER) $(LDFLAGS) -o build/core-test build/core-test.o $(LDLIBS)
	python3 tests/core.py

# All five release targets are cross-assembled from the same sources.
DIST = build/dist
LINUX = $(DIST)/ligeia-mare-linux-x86_64
WINDOWS = $(DIST)/ligeia-mare-windows-x86_64.exe
MACOS = $(DIST)/ligeia-mare-macos-x86_64
LINUX_ARM = $(DIST)/ligeia-mare-linux-arm64
MACOS_ARM = $(DIST)/ligeia-mare-macos-arm64
.PHONY: linux windows macos linux-arm64 macos-arm64 arm64 dist sizes
linux-arm64: $(LINUX_ARM)
macos-arm64: $(MACOS_ARM)
arm64: linux-arm64 macos-arm64
linux: $(LINUX)
windows: $(WINDOWS)
macos: $(MACOS)
dist: sizes
sizes: linux windows macos arm64
	python3 scripts/sizes.py $(LINUX) $(WINDOWS) $(MACOS) $(LINUX_ARM) $(MACOS_ARM)

$(DIST): | build
	mkdir -p $@

$(LINUX): titan | $(DIST)
	python3 scripts/sizes.py $<
	cp $< $@

build/core.frag: scene.frag scripts/core.py | build
	python3 scripts/core.py < $< > $@

build/core.min.frag: build/core.frag minify.py
	python3 minify.py < $< > $@

build/core.br: build/core.min.frag
	brotli -f -q 11 -o $@ $<

build/windows.br: TARGET = -DWIN -DWINDOWS_EXIT=0x2f1000
build/windows.br: build/sky.frag
build/macos.br: TARGET = -DMAC
build/macos.br: build/core.min.frag
build/windows.br build/macos.br: $(ASM) scene.ld Makefile
	$(NASM) -felf64 -DTINY $(TARGET) -o $(@:.br=.o) titan.asm
	$(LINKER) -T scene.ld --oformat=binary -o $(@:.br=.bin) $(@:.br=.o)
	brotli -f -q 11 -o $@ $(@:.br=.bin)

$(WINDOWS): ports/windows.asm build/windows.br | $(DIST)
	$(NASM) -fbin -o $@ $<
	python3 scripts/sizes.py $@

$(MACOS): ports/macos.asm build/macos.br | $(DIST)
	$(NASM) -fbin -o $@ $<
	chmod +x $@
	python3 scripts/sizes.py $@

.PHONY: screenshot
screenshot:
	$(MAKE) capture WIDTH=1600 OPTIONS=-DSCREENSHOT
	mkdir -p docs
	build/capture 38 | ffmpeg -loglevel error -y -f rawvideo -s 1600x900 -pix_fmt rgb24 -i - \
	    -vf vflip -frames:v 1 -q:v 2 docs/saturn-in-rain.jpg

# Assemble one PC-relative AArch64 scene. Only the platform wrapper,
# symbol lookup convention and GL profile differ between the two hosts.
ARM_SRC = ports/arm64
ARM_ASM = $(ARM_SRC)/scene.S $(ARM_SRC)/api.inc $(ARM_SRC)/walk.inc $(ARM_SRC)/synth.inc
ARM_LD = $(LINKER) --oformat=binary --image-base=0 -Ttext=0
build/arm: | build
	mkdir -p $@

build/arm/scene.bin: build/sky.frag
build/arm/mac.bin: build/core.min.frag
build/arm/mac.bin: PLATFORM = -DAPPLE
build/arm/scene.bin build/arm/mac.bin: $(ARM_ASM) Makefile | build/arm
	$(CLANG) -target aarch64-linux-gnu $(PLATFORM) -c $(ARM_SRC)/scene.S -o $(@:.bin=.o)
	$(ARM_LD) --entry=arm_scene -o $@ $(@:.bin=.o)
	test "$$(wc -c < $@)" -le 65536

build/arm/scene.br: build/arm/scene.bin
	brotli -f -q 11 -o $@ $<

$(LINUX_ARM): $(ARM_SRC)/linux.S build/arm/scene.br | $(DIST)
	$(CLANG) -target aarch64-linux-gnu -c $< -o build/arm/linux.o
	$(ARM_LD) -o $@ build/arm/linux.o
	chmod +x $@
	python3 scripts/sizes.py $@

build/arm/mare: $(ARM_SRC)/mac.S build/arm/mac.bin $(ARM_SRC)/System.tbd $(ARM_SRC)/SDL2.tbd
	$(CLANG) -target arm64-apple-macos12 -c $< -o build/arm/main.o
	$(MACH_LINKER) -arch arm64 -platform_version macos 12 12 -no_uuid -no_function_starts \
	    -no_exported_symbols -no_data_in_code_info -x -no_adhoc_codesign -o $@ \
	    build/arm/main.o $(ARM_SRC)/System.tbd -needed_library $(ARM_SRC)/SDL2.tbd

$(MACOS_ARM): build/arm/mare scripts/pack-macos-arm64.py | $(DIST)
	python3 scripts/pack-macos-arm64.py $< $@
	python3 scripts/sizes.py $@

.PHONY: check-arm64
build/arm/test: tests/arm64.S $(ARM_ASM) build/sky.frag | build/arm
	$(CLANG) -target aarch64-linux-gnu -c $< -o build/arm/test.o
	$(LINKER) -static --entry=test_start -o $@ build/arm/test.o

check-arm64: build/arm/test
	$(ARM_RUNNER) $<
	@echo 'AArch64 gait, jump, footfalls and stereo synthesis OK'
