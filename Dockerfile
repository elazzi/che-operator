# Copyright (c) 2019-2026 Red Hat, Inc.
# This program and the accompanying materials are made
# available under the terms of the Eclipse Public License 2.0
# which is available at https://www.eclipse.org/legal/epl-2.0/
#
# SPDX-License-Identifier: EPL-2.0
#
# Contributors:
#   Red Hat, Inc. - initial API and implementation
#

FROM registry.access.redhat.com/ubi8:8.10-1304.1751400627 AS builder

USER root

ENV GOPATH=/go
ENV GOROOT=/usr/local/go
ENV CGO_ENABLED=1
ENV GO_VERSION=1.26.12
ENV PATH=$PATH:$GOROOT/bin:/usr/local/bin

ARG SKIP_TESTS="false"

RUN dnf install -y gcc make curl && dnf clean all

# go v1.26.12 installation with pinned per-architecture SHA256 verification
RUN ARCH="$(uname -m)" && \
    if [ "${ARCH}" = "x86_64" ]; then \
        ARCH="amd64"; \
        GO_SHA256="625e6b3f7170876645a980a9c5813c1bba8b3182ba2d06f002b8dcbb599b9f1f"; \
    elif [ "${ARCH}" = "aarch64" ]; then \
        ARCH="arm64"; \
        GO_SHA256="f9d17b1a3568a74cf5ff519f43de64dd6b90460fb0fc875324b3df8aba991428"; \
    else \
        echo "Unsupported architecture: ${ARCH}" >&2; \
        exit 1; \
    fi && \
    curl -fsSL "https://go.dev/dl/go${GO_VERSION}.linux-${ARCH}.tar.gz" -o go.tar.gz && \
    echo "${GO_SHA256}  go.tar.gz" | sha256sum -c - && \
    tar -C /usr/local -xzf go.tar.gz && \
    rm go.tar.gz && \
    go version

WORKDIR /che-operator

COPY go.mod go.mod
COPY go.sum go.sum
COPY Makefile Makefile
COPY cmd/ cmd/
COPY vendor/ vendor/
COPY api/ api/
COPY config/ config/
COPY controllers/ controllers/
COPY pkg/ pkg/
COPY editors-definitions /tmp/editors-definitions
COPY header-rewrite-traefik-plugin /tmp/header-rewrite-traefik-plugin

# The editors definitions directory may contain service subdirectories
# which must not be shipped in the image
RUN find /tmp/editors-definitions -mindepth 1 -type d -exec rm -rf {} +

RUN if [ "${SKIP_TESTS}" = "false" ]; then \
      go test -mod=vendor ./...; \
    fi

# build operator
# to test FIPS compliance, run https://github.com/openshift/check-payload#scan-a-container-or-operator-image against a built image
RUN ARCH="$(uname -m)" && \
    if [ "${ARCH}" = "x86_64" ]; then \
        ARCH="amd64"; \
    elif [ "${ARCH}" = "aarch64" ]; then \
        ARCH="arm64"; \
    fi && \
    GOOS=linux GOARCH="${ARCH}" GO111MODULE=on \
    go build -mod=vendor -a -o che-operator cmd/main.go

FROM registry.access.redhat.com/ubi8-minimal:8.10-1295.1749680713

COPY --from=builder /tmp/header-rewrite-traefik-plugin /tmp/header-rewrite-traefik-plugin
COPY --from=builder /tmp/editors-definitions /tmp/editors-definitions
COPY --from=builder /che-operator/che-operator /manager

USER 1001
ENTRYPOINT ["/manager"]
