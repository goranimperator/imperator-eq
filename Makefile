APP_NAME     = Imperator EQ
BINARY_NAME  = ImperatorEQ
BUNDLE       = build/$(APP_NAME).app
DIST         = dist
ZIP          = $(DIST)/Imperator-EQ-$(VERSION).zip
BUILD_NUMBER = $(shell git rev-list --count HEAD 2>/dev/null || echo 1)
# `release` commits before it tags, but every variable expands first, so the
# tagged build needs the count plus that commit.
RELEASE_BUILD_NUMBER = $(shell n=$$(git rev-list --count HEAD 2>/dev/null) && echo $$((n + 1)) || echo 1)
ARCHS        = --arch arm64
MIN_MACOS    = 27.0
SDK_VERSION  = $(shell xcrun --sdk macosx --show-sdk-version)
# Self-signed, not ad-hoc: the System Audio Recording grant is keyed to the
# designated requirement, and an ad-hoc cdhash changes on every build.
CODESIGN_IDENTITY ?= Imperator Dev

NOTES ?= Rebuilt with the update row in neutral colours.
GATEKEEPER = Signed with a self-signed certificate and not notarized, so \
Gatekeeper blocks the first launch: right-click the app and choose Open, or run \
\`xattr -dr com.apple.quarantine \"/Applications/$(APP_NAME).app\"\`.

.PHONY: all build install run clean check-version dist release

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
	cp Resources/ThirdPartyNotices.txt "$(BUNDLE)/Contents/Resources/ThirdPartyNotices.txt"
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

check-version:
	@test -n "$(VERSION)" || { echo "Usage: make $(MAKECMDGOALS) VERSION=1.0.0"; exit 1; }

# Build a distributable zip. Touches nothing in git, nothing on the remote.
dist: check-version build
	@mkdir -p $(DIST)
	rm -f "$(ZIP)"
	/usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $(VERSION)" "$(BUNDLE)/Contents/Info.plist"
	/usr/libexec/PlistBuddy -c "Set :CFBundleVersion $(BUILD_NUMBER)" "$(BUNDLE)/Contents/Info.plist"
	codesign --force --sign "$(CODESIGN_IDENTITY)" "$(BUNDLE)"
	ditto -c -k --sequesterRsrc --keepParent "$(BUNDLE)" "$(ZIP)"
	@echo "Packaged: $(ZIP)"

# Bump version, commit, tag, push, publish the GitHub release with the zip attached.
release: check-version
	@git rev-parse --verify -q HEAD >/dev/null || { echo "No commits yet: commit the source first."; exit 1; }
	@test -z "$$(git status --porcelain)" || { echo "Working tree not clean (untracked files count): commit first."; exit 1; }
	/usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $(VERSION)" Resources/Info.plist
	/usr/libexec/PlistBuddy -c "Set :CFBundleVersion $(RELEASE_BUILD_NUMBER)" Resources/Info.plist
	$(MAKE) dist VERSION=$(VERSION) BUILD_NUMBER=$(RELEASE_BUILD_NUMBER)
	git add Resources/Info.plist
	git commit -m "Release v$(VERSION)"
	git tag -a v$(VERSION) -m "$(APP_NAME) $(VERSION)"
	git push origin HEAD
	git push origin v$(VERSION)
	gh release create v$(VERSION) \
		--title "$(APP_NAME) $(VERSION)" \
		--notes "$(NOTES) $(GATEKEEPER)" \
		"$(ZIP)#$(APP_NAME) $(VERSION) (macOS)"
	@echo "Released v$(VERSION)"
