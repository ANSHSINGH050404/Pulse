#!/bin/sh
set -eu

version="${1:?usage: $0 VERSION [OUTPUT_DIR]}"
out="${2:-dist}"
asset="pulse-v${version}-linux-x86_64"
stage="${out}/${asset}"

rm -rf "$stage" "${out}/${asset}.tar.gz"
mkdir -p "$stage"

install -m 0755 pulse "$stage/pulse"
install -m 0644 README.md LICENSE "$stage/"

tar --sort=name \
    --mtime='UTC 1970-01-01' \
    --owner=0 \
    --group=0 \
    --numeric-owner \
    -C "$out" -czf "${out}/${asset}.tar.gz" "$asset"

(cd "$out" && sha256sum "${asset}.tar.gz" > SHA256SUMS)
