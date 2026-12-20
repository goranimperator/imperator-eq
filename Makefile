APP_NAME     = Imperator EQ
BINARY_NAME  = ImperatorEQ
BUNDLE       = build/$(APP_NAME).app
DIST         = dist
ZIP          = $(DIST)/Imperator-EQ-$(VERSION).zip
ARCHS        = --arch arm64
MIN_MACOS    = 27.3
SDK_VERSION  = $(shell xcrun --sdk macosx --show-sdk-version)
# Self-signed, not ad-hoc: the System Audio Recording grant is keyed to the
# designated requirement, and an ad-hoc cdhash changes on every build.
CODESIGN_IDENTITY ?= Imperator Dev

# The GitHub release notes; `make release` comes from imperator.mk.
RELEASE_NOTES_FILE = release-notes.md

.PHONY: all build install run clean dist

all: build

# The minimum macOS lives in three files. A mismatch ships a binary that launches
# on a macOS it does not support, or refuses one it does, so the build stops.
build:
	@PLIST_MIN="$$(plutil -extract LSMinimumSystemVersion raw Resources/Info.plist)"; \
	if [ "$$PLIST_MIN" != "$(MIN_MACOS)" ] || ! grep -q "\.macOS(\"$(MIN_MACOS)\")" Package.swift; then \
		echo "error: MIN_MACOS $(MIN_MACOS), Info.plist $$PLIST_MIN and Package.swift platforms must agree." >&2; exit 1; fi
	swift build -c release $(ARCHS) \
		-Xlinker -platform_version -Xlinker macos -Xlinker $(MIN_MACOS) -Xlinker $(SDK_VERSION)
	@BIN="$$(swift build -c release $(ARCHS) --show-bin-path)/$(BINARY_NAME)"; \
	A="$$(lipo -archs "$$BIN")"; \
	if [ "$$A" != "arm64" ] || ! otool -l "$$BIN" | grep -q "minos $(MIN_MACOS)"; then \
		echo "error: expected arm64 with minos $(MIN_MACOS), got '$$A'." >&2; exit 1; fi; \
	rm -rf "$(BUNDLE)"; \
	mkdir -p "$(BUNDLE)/Contents/MacOS" "$(BUNDLE)/Contents/Resources"; \
	cp "$$BIN" "$(BUNDLE)/Contents/MacOS/$(BINARY_NAME)"
	cp Resources/Info.plist "$(BUNDLE)/Contents/Info.plist"
	cp Resources/AppIcon.icns "$(BUNDLE)/Contents/Resources/AppIcon.icns"
	@if [ "$(CODESIGN_IDENTITY)" != "-" ] && ! security find-identity -v -p codesigning | grep -qF -e "$(CODESIGN_IDENTITY)"; then \
		echo "error: codesigning identity '$(CODESIGN_IDENTITY)' not found. Ad-hoc drops the System Audio Recording grant on every update." >&2; exit 1; fi
	codesign --force --sign "$(CODESIGN_IDENTITY)" "$(BUNDLE)"
	@echo "Built: $(BUNDLE)"

install: build
	@pkill -x $(BINARY_NAME) 2>/dev/null || true
	@sleep 0.5
	rm -rf "/Applications/$(APP_NAME).app"
	cp -R "$(BUNDLE)" "/Applications/$(APP_NAME).app"
	open "/Applications/$(APP_NAME).app"

run: build
	open "$(BUNDLE)"

clean:
	rm -rf build dist

# Build a distributable zip. Touches nothing in git, nothing on the remote.
dist: check-version build
	@mkdir -p $(DIST)
	rm -f "$(ZIP)"
	/usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $(VERSION)" "$(BUNDLE)/Contents/Info.plist"
	/usr/libexec/PlistBuddy -c "Set :CFBundleVersion $(BUILD_NUMBER)" "$(BUNDLE)/Contents/Info.plist"
	codesign --force --sign "$(CODESIGN_IDENTITY)" "$(BUNDLE)"
	ditto -c -k --sequesterRsrc --keepParent "$(BUNDLE)" "$(ZIP)"
	@echo "Packaged: $(ZIP)"

include imperator.mk
