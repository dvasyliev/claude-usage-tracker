# Builds Claude Usage with the changes from patches/ applied on top.
# The sources in this repository stay untouched: everything happens in build/.
#
#   make check    check that the patches apply
#   make build    build the patched app
#   make install  build it, put it into /Applications and launch it
#                 (the previous app goes to the Trash)
#
# REF=<tag or commit> picks the upstream code to patch (default: HEAD).
# TEAM=<id> is the Apple Developer team used for signing.

REF  ?= HEAD
TEAM ?= L87589V57Y
export DEVELOPER_DIR ?= /Applications/Xcode.app/Contents/Developer

SRC   := build/src
BUILT := build/derived/Build/Products/Release/Claude Usage.app
APP   := /Applications/Claude Usage.app

.PHONY: check build install

check:
	@test -d $(SRC)/.git || git clone -q --shared --no-checkout . $(SRC)
	git -C $(SRC) fetch -q --tags origin
	git -C $(SRC) checkout -q -f --detach $$(git rev-parse --verify '$(REF)^{commit}')
	set -e; for p in "$(CURDIR)"/patches/*.patch; do git -C $(SRC) apply --3way "$$p"; done

build: check
	xcodebuild -project "$(SRC)/Claude Usage.xcodeproj" -scheme "Claude Usage" -configuration Release \
		-derivedDataPath build/derived CODE_SIGN_IDENTITY="Apple Development" CODE_SIGN_STYLE=Manual \
		DEVELOPMENT_TEAM=$(TEAM) build > build/xcodebuild.log 2>&1 || { echo "Build failed, see build/xcodebuild.log"; exit 1; }
	codesign --verify --deep --strict "$(BUILT)"

install: build
	-osascript -e 'quit app id "HamedElfayome.Claude-Usage"'
	@sleep 3
	if [ -d "$(APP)" ]; then mv "$(APP)" "$$HOME/.Trash/Claude Usage $$(date +%Y-%m-%d-%H%M%S).app"; fi
	ditto "$(BUILT)" "$(APP)"
	open "$(APP)"
