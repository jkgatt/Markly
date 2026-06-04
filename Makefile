APP_NAME = Markly
BUNDLE_ID = com.topinit.markly

.PHONY: help build install dev clean uninstall icon version run

help:
	@echo "Markly — build targets"
	@echo "  make build      Release build → ./Markly.app"
	@echo "  make install    Build + install to /Applications/Markly.app + set as default .md handler"
	@echo "  make dev        Fast debug run via swift run"
	@echo "  make run        Launch installed app"
	@echo "  make icon       Regenerate icon from Assets/draw-icon.swift"
	@echo "  make version    Show current version from Info.plist"
	@echo "  make clean      Remove build artifacts"
	@echo "  make uninstall  Remove /Applications/Markly.app"

build:
	./build.sh release

install:
	./install.sh

dev:
	./dev.sh

run:
	open -a /Applications/$(APP_NAME).app

icon:
	cd Assets && swift draw-icon.swift icon-1024.png
	rm -rf Assets/Markly.iconset Assets/Markly.icns
	mkdir Assets/Markly.iconset
	@for spec in "16:icon_16x16" "32:icon_16x16@2x" "32:icon_32x32" "64:icon_32x32@2x" \
	             "128:icon_128x128" "256:icon_128x128@2x" "256:icon_256x256" "512:icon_256x256@2x" \
	             "512:icon_512x512" "1024:icon_512x512@2x"; do \
	  px=$${spec%%:*}; name=$${spec##*:}; \
	  sips -z $$px $$px Assets/icon-1024.png --out "Assets/Markly.iconset/$${name}.png" >/dev/null; \
	done
	iconutil -c icns Assets/Markly.iconset -o Assets/Markly.icns
	@echo "Icon regenerated. Run 'make install' to apply."

version:
	@/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" Info.plist
	@echo "Build: $$(/usr/libexec/PlistBuddy -c 'Print :CFBundleVersion' Info.plist)"

clean:
	rm -rf .build $(APP_NAME).app
	rm -rf Assets/Markly.iconset

uninstall:
	@osascript -e 'tell application "$(APP_NAME)" to quit' 2>/dev/null || true
	@sleep 1
	rm -rf /Applications/$(APP_NAME).app
	@echo "Removed /Applications/$(APP_NAME).app"
	@echo "To revert default .md handler:  duti -s com.apple.TextEdit .md all"
