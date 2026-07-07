# syntax=docker/dockerfile:1

# ---- Builder stage ----------------------------------------------------------
# Pinned to a specific patch tag (no :latest) per Deplyra build rules.
FROM golang:1.23.4-alpine3.20 AS builder

WORKDIR /src

# Cache module downloads independently of source changes.
COPY go.mod go.sum ./
RUN go mod download

COPY . .

# Static, stripped binary. CGO disabled so it runs on distroless/static.
ENV CGO_ENABLED=0 GOOS=linux GOFLAGS=-trimpath
RUN go build -ldflags="-s -w" -o /out/api .

# ---- Final stage ------------------------------------------------------------
# distroless static (Debian 12) nonroot variant: no shell, no package manager,
# runs as UID 65532. Pin by digest in your registry mirror if you can resolve
# one (`docker manifest inspect gcr.io/distroless/static-debian12:nonroot`);
# the :nonroot tag is used here because the digest could not be resolved
# offline at build time.
FROM gcr.io/distroless/static-debian12:nonroot

# Documented non-root user (matches the distroless nonroot UID).
USER 65532:65532

COPY --from=builder /out/api /api

EXPOSE 8080

ENTRYPOINT ["/api"]
