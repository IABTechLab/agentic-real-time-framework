# Root-level repository tasks: proto generation, the vendored OpenRTB pin,
# and the checks CI runs.

.PHONY: help generate generate-local check-generated protoc-image \
	fetch-openrtb verify-openrtb go-check go-check-docker

# LANG is also the shell's locale (for example en_US.UTF-8), so only honor
# it when it was given on the make command line.
LANGS ?= go
ifeq ($(origin LANG),command line)
LANGS := $(LANG)
endif

DOCKER ?= docker
UID_GID := $(shell id -u):$(shell id -g)

# Pinned generator toolchain (protoc, protoc-gen-go, protoc-gen-go-grpc).
# Versions and checksums live in tools/protoc/Dockerfile.
PROTOC_IMAGE ?= artf-protoc:local

# Go image for build/vet/test when you don't want a host Go toolchain.
GO_IMAGE ?= golang:1.23-bookworm
GO_MODULES := pkg examples/golang

# Vendored OpenRTB proto, pinned to an upstream openrtb2.x release.
# To bump: update OPENRTB_TAG and OPENRTB_COMMIT, run `make fetch-openrtb`
# (it will fail the checksum), review the proto diff, then update
# OPENRTB_SHA256 and run `make generate`.
OPENRTB_TAG    := 2.6-202611
OPENRTB_COMMIT := dbfe66cfcaeeb3867b983cbba4def138b5c38622
# The tag resolves to this commit, and OPENRTB_SHA256 is the checksum of the
# proto file at it (check with `gh api repos/InteractiveAdvertisingBureau/openrtb2.x/commits/$(OPENRTB_TAG) -q .sha`).
OPENRTB_SHA256 := 82975638007fae70a6e4ee8ac778619b43e88ea75444bce6f2fe53cbcf7c8a84
OPENRTB_PROTO  := proto/com/iabtechlab/openrtb/v2/openrtb.proto
OPENRTB_URL    := https://raw.githubusercontent.com/InteractiveAdvertisingBureau/openrtb2.x/$(OPENRTB_COMMIT)/proto/src/main/com/iabtechlab/openrtb/v2/openrtb.proto

SHA256SUM := $(shell command -v sha256sum >/dev/null 2>&1 && echo sha256sum || echo shasum -a 256)

help:
	@echo "make generate         Regenerate Go bindings in pkg/ with the pinned toolchain (Docker)"
	@echo "make check-generated  Regenerate and fail if pkg/ differs from what is committed"
	@echo "make verify-openrtb   Check the vendored OpenRTB proto against its pinned checksum"
	@echo "make fetch-openrtb    Re-download the vendored OpenRTB proto at the pinned commit"
	@echo "make go-check         go build, vet and test every Go module (host Go)"
	@echo "make go-check-docker  Same as go-check, inside $(GO_IMAGE)"
	@echo "make generate-local   Run scripts/generate.sh with tools on PATH (LANGS=go,rust,...)"

protoc-image:
	$(DOCKER) build -q -t $(PROTOC_IMAGE) tools/protoc

generate: verify-openrtb protoc-image
	$(DOCKER) run --rm -u $(UID_GID) -v "$(CURDIR)":/src -w /src $(PROTOC_IMAGE) \
		./scripts/generate.sh --lang go

generate-local:
	./scripts/generate.sh --lang $(LANGS)

check-generated: generate
	@if [ -n "$$(git status --porcelain --untracked-files=all -- pkg)" ]; then \
		git status --short -- pkg; \
		git --no-pager diff --stat -- pkg; \
		echo "pkg/ is out of date with proto/. Run 'make generate' and commit the result."; \
		exit 1; \
	fi
	@echo "pkg/ matches proto/."

verify-openrtb:
	@echo "$(OPENRTB_SHA256)  $(OPENRTB_PROTO)" | $(SHA256SUM) -c - >/dev/null \
		|| { echo "$(OPENRTB_PROTO) does not match OpenRTB $(OPENRTB_TAG) ($(OPENRTB_COMMIT))."; exit 1; }
	@echo "$(OPENRTB_PROTO) matches OpenRTB $(OPENRTB_TAG)."

fetch-openrtb:
	mkdir -p $(dir $(OPENRTB_PROTO))
	curl -fsSL "$(OPENRTB_URL)" -o $(OPENRTB_PROTO)
	$(MAKE) verify-openrtb

go-check:
	@set -e; for m in $(GO_MODULES); do \
		echo "== $$m"; \
		(cd $$m && go build ./... && go vet ./... && go test ./...); \
	done
	@echo "== pkg (standalone, GOWORK=off)"
	cd pkg && GOWORK=off go build ./... && GOWORK=off go vet ./...

go-check-docker:
	$(DOCKER) run --rm -u $(UID_GID) -e HOME=/tmp -e GOPATH=/tmp/go -e GOCACHE=/tmp/go-cache \
		-e GOFLAGS="-mod=readonly -buildvcs=false" -v "$(CURDIR)":/src -w /src $(GO_IMAGE) make go-check
