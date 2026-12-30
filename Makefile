APP := build/Overtone.app
CACHE ?= $(CURDIR)/build/module-cache
SWIFTC := xcrun swiftc -module-cache-path "$(CACHE)" -target $(shell uname -m)-apple-macosx14.2
SOURCES := $(wildcard Sources/*.swift)
VERSION = $(shell plutil -extract CFBundleShortVersionString raw Resources/Info.plist)
ARCHIVE = Overtone-$(VERSION)-macOS-$(shell uname -m).zip

.PHONY: app run package test stress render
app: $(APP)/Contents/MacOS/Overtone

$(APP)/Contents/MacOS/Overtone: $(SOURCES) $(wildcard Resources/*) Makefile
	mkdir -p $(APP)/Contents/MacOS $(APP)/Contents/Resources
	$(SWIFTC) -O $(SOURCES) -o $@
	cp Resources/Info.plist $(APP)/Contents/
	cp Resources/*.metal Resources/*.png Resources/*.icns $(APP)/Contents/Resources/
	codesign --force --sign - $(APP)
	codesign --verify --strict $(APP)

run: app
	open $(APP)

# Package a separate app so a release build cannot replace the running copy.
package:
	$(MAKE) APP=build/package/Overtone.app app
	codesign --verify --deep --strict build/package/Overtone.app
	mkdir -p dist
	ditto -c -k --norsrc --keepParent build/package/Overtone.app "dist/$(ARCHIVE)"
	unzip -tq "dist/$(ARCHIVE)"
	cd dist && shasum -a 256 "$(ARCHIVE)" > "$(ARCHIVE).sha256"

test:
	mkdir -p build
	$(SWIFTC) Sources/BeatTracker.swift Sources/Percussion.swift Sources/Analysis.swift Tests/AnalysisTests.swift -o build/analysis-tests
	./build/analysis-tests
	$(SWIFTC) -O Sources/BeatTracker.swift Sources/Percussion.swift Tests/PercussionTests.swift -o build/percussion-tests
	./build/percussion-tests
	$(SWIFTC) Sources/BeatTracker.swift Sources/Percussion.swift Sources/Analysis.swift Sources/SystemAudio.swift Tests/BufferTests.swift -o build/buffer-tests
	./build/buffer-tests

stress:
	mkdir -p build
	$(SWIFTC) -O Sources/BeatTracker.swift Sources/Percussion.swift Sources/Analysis.swift Tests/AnalysisTests.swift -o build/analysis-stress
	./build/analysis-stress --stress

render:
	mkdir -p build
	$(SWIFTC) Sources/BeatTracker.swift Sources/Percussion.swift Sources/Analysis.swift Sources/Scenes.swift Tests/Render.swift -o build/render
	./build/render
