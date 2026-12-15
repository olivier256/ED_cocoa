# ED pour macOS (Cocoa)
#
#   make          construit ED.app
#   make run      construit puis lance ED.app
#   make clean    efface build/ et ED.app
#
# Le fichier VERSION est le seul endroit ou le numero de version est
# defini : il est recopie dans Info.plist a la construction.

VERSION = $(shell cat VERSION)

APP     = ED.app
FONT    = fonts/PxPlus_IBM_VGA_8x16.ttf
ICON    = icon/ED.icns

CC      = clang
ARCH    = -arch arm64
MINOS   = -mmacosx-version-min=13.0
CFLAGS  = $(ARCH) $(MINOS) -fobjc-arc -O2 -Wall -Wextra -Wno-unused-parameter
LDFLAGS = $(ARCH) $(MINOS) -framework Cocoa -framework CoreText

SRCS    = $(wildcard src/*.m)
OBJS    = $(SRCS:src/%.m=build/%.o)
HDRS    = $(wildcard src/*.h)

.PHONY: all run clean

all: $(APP)

build:
	mkdir -p build

build/%.o: src/%.m $(HDRS) | build
	$(CC) $(CFLAGS) -c $< -o $@

build/ED: $(OBJS)
	$(CC) $(OBJS) $(LDFLAGS) -o $@

$(APP): build/ED Info.plist VERSION $(FONT) $(ICON) Makefile
	rm -rf $(APP)
	mkdir -p $(APP)/Contents/MacOS $(APP)/Contents/Resources/fr.lproj
	cp build/ED $(APP)/Contents/MacOS/ED
	sed 's/@VERSION@/$(VERSION)/g' Info.plist > $(APP)/Contents/Info.plist
	printf 'APPL????' > $(APP)/Contents/PkgInfo
	cp $(FONT) $(ICON) $(APP)/Contents/Resources/
	codesign --force --sign - $(APP)

run: $(APP)
	open $(APP)

clean:
	rm -rf build $(APP)
