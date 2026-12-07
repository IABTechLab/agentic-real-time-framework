# Pinned code generation toolchain for ARTF.
#
# `make generate` and `make check-generated` run scripts/generate.sh inside
# this image so every contributor and CI produce byte-identical output.
# Bump a version here, run `make generate`, and commit the regenerated code
# in the same change.

# protoc-gen-go-grpc v1.6.x requires Go 1.25 to build. This image only runs
# the generators; the generated code itself still builds with go 1.23.
FROM golang:1.25-bookworm

ARG PROTOC_VERSION=33.4
# sha256 of the official release zips from
# https://github.com/protocolbuffers/protobuf/releases/tag/v33.4
ARG PROTOC_SHA256_X86_64=c0040ea9aef08fdeb2c74ca609b18d5fdbfc44ea0042fcfbfb38860d35f7dd66
ARG PROTOC_SHA256_AARCH_64=15aa988f4a6090636525ec236a8e4b3aab41eef402751bd5bb2df6afd9b7b5a5

ARG PROTOC_GEN_GO_VERSION=v1.36.11
ARG PROTOC_GEN_GO_GRPC_VERSION=v1.6.2

RUN apt-get update \
 && apt-get install -y --no-install-recommends unzip \
 && rm -rf /var/lib/apt/lists/*

RUN set -eux; \
    case "$(uname -m)" in \
      x86_64)        arch=x86_64;  sum="$PROTOC_SHA256_X86_64" ;; \
      aarch64|arm64) arch=aarch_64; sum="$PROTOC_SHA256_AARCH_64" ;; \
      *) echo "unsupported arch: $(uname -m)"; exit 1 ;; \
    esac; \
    zip="protoc-${PROTOC_VERSION}-linux-${arch}.zip"; \
    curl -fsSL -o "/tmp/${zip}" "https://github.com/protocolbuffers/protobuf/releases/download/v${PROTOC_VERSION}/${zip}"; \
    echo "${sum}  /tmp/${zip}" | sha256sum -c -; \
    unzip -q "/tmp/${zip}" -d /usr/local bin/protoc 'include/*'; \
    rm "/tmp/${zip}"; \
    protoc --version

# Module checksums for these are verified against sum.golang.org.
RUN go install google.golang.org/protobuf/cmd/protoc-gen-go@${PROTOC_GEN_GO_VERSION} \
 && go install google.golang.org/grpc/cmd/protoc-gen-go-grpc@${PROTOC_GEN_GO_GRPC_VERSION} \
 && mv /go/bin/protoc-gen-go /go/bin/protoc-gen-go-grpc /usr/local/bin/

WORKDIR /src
