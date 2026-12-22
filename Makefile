# The commands for working on fdev itself; `make` alone lists them. fdev reads
# this file too, so running fdev in this repository shows them in its menu.
#
# Commands that take a version use VERSION=vX.Y.Z (a beta: vX.Y.Z-beta.N).
# `dist` and `installer` use the last tag without it; `release` insists on it.

.PHONY: help ui demo install build build-windows version \
	check vet test test-dart test-installer screens \
	record dist installer release last-version releases watch

FDEV = $(CURDIR)/fdev
DIST_VERSION = $(or $(VERSION),$(shell git describe --tags --abbrev=0))
# Betas are released from beta, stable versions from main (CONTRIBUTING.md).
RELEASE_BRANCH = $(if $(findstring -,$(VERSION)),beta,main)

help:
	@echo "Usage: make <target> [VERSION=vX.Y.Z]"
	@echo ""
	@echo "Run"
	@echo "  ui               Build fdev and open it on this repository"
	@echo "  demo             Build fdev and open it on the demo project (no Flutter or device needed)"
	@echo "  install          Install this checkout over the fdev on your PATH"
	@echo ""
	@echo "Build"
	@echo "  build            Build ./fdev"
	@echo "  build-windows    Check that it still builds for Windows"
	@echo "  version          Build and print the version"
	@echo ""
	@echo "Test"
	@echo "  check            Everything CI runs; do this before a push"
	@echo "  vet              go vet"
	@echo "  test             Go tests (RUN=TestName for one)"
	@echo "  test-dart        Analyze and test the Dart package"
	@echo "  test-installer   Vet and test the installer (macOS)"
	@echo "  screens          Print the launcher screens the tests draw"
	@echo ""
	@echo "Release"
	@echo "  record           Record the README media again (SCENES='hero themes' for some; needs agg)"
	@echo "  dist             Build the release archives into dist/, replacing what is there"
	@echo "  installer        Build the Mac and Windows installers into dist/ (macOS)"
	@echo "  release          Tag VERSION and push the tag: GitHub builds and publishes it"
	@echo "  last-version     The last version tag"
	@echo "  releases         List the GitHub releases"
	@echo "  watch            Follow a GitHub Actions run"

# Run
ui: build
	@$(FDEV)

demo: build
	@cd scripts/demo/project && PATH="$(CURDIR)/scripts/demo/bin:$$PATH" $(FDEV)

install:
	go run . update --local

# Build
build:
	go build -o fdev .

build-windows:
	GOOS=windows go vet ./...
	GOOS=windows go build -o /dev/null .

version: build
	@./fdev version

# Test: the same commands as .github/workflows/ci.yml
check: vet test build build-windows test-dart $(if $(filter Darwin,$(shell uname)),test-installer)
	@echo "All checks passed"

vet:
	go vet ./...

test:
	go test $(if $(RUN),-run '$(RUN)' -v) ./...

test-dart:
	cd dart/fdev_log && dart pub get && dart analyze && dart test

test-installer:
	cd installer && go vet -tags desktop,production ./...
	cd installer && go test -tags desktop,production ./...
	cd installer && GOOS=windows go vet -tags desktop,production ./...

screens:
	FDEV_SHOW=1 go test ./internal/launcher -run TestScreensFit -v -count=1

# Release
record:
	scripts/demo/record.sh $(SCENES)

dist:
	scripts/release.sh $(DIST_VERSION)

installer:
	scripts/installer.sh $(DIST_VERSION)

# The tag goes on the pushed tip of the branch, never on local-only commits.
release:
	@echo "$(VERSION)" | grep -Eq '^v[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.-]+)?$$' || { echo "Which version? e.g. make release VERSION=v0.4.0-beta.1 (the last is $$(git describe --tags --abbrev=0))"; exit 1; }
	git fetch origin $(RELEASE_BRANCH) --tags
	@test "$$(git rev-parse HEAD)" = "$$(git rev-parse origin/$(RELEASE_BRANCH))" || { echo "$(VERSION) is released from $(RELEASE_BRANCH): check it out, and pull or push until it matches origin/$(RELEASE_BRANCH)"; exit 1; }
	git tag $(VERSION)
	git push origin $(VERSION)

last-version:
	@git fetch --tags && git describe --tags --abbrev=0

releases:
	gh release list

watch:
	gh run watch
