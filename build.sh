#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

quarto_version="1.10.18"
quarto_sha256="afad071b5bd22c02f2d300695743189d3650e0537a53073e654b630cff2b0c73"
quarto_dir=$(mktemp -d)
trap 'rm -rf "$quarto_dir"' EXIT

printf "Installing Quarto %s...\n" "$quarto_version"
wget -q \
    "https://github.com/quarto-dev/quarto-cli/releases/download/v${quarto_version}/quarto-${quarto_version}-linux-amd64.tar.gz" \
    -O "$quarto_dir/quarto.tar.gz"
printf '%s  %s\n' "$quarto_sha256" "$quarto_dir/quarto.tar.gz" | sha256sum --check
tar -xzf "$quarto_dir/quarto.tar.gz" -C "$quarto_dir" --strip-components=1

# Quarto cannot clean an output directory outside website/. Discard any files
# copied into the publication directory by previous builds.
rm -rf build/_site
"$quarto_dir/bin/quarto" render website --profile production
