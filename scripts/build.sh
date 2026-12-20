#!/usr/bin/env bash

set -euo pipefail

quarto_version="1.11.9"
quarto_sha256="9d037baa3b38ffac7217edca1d2e53760b0fab4d5749220740a32056e03a1530"
quarto_dir=$(mktemp -d)
trap 'rm -rf "$quarto_dir"' EXIT

printf "\nInstalling Quarto %s...\n" "$quarto_version"
wget -q \
    "https://github.com/quarto-dev/quarto-cli/releases/download/v${quarto_version}/quarto-${quarto_version}-linux-amd64.tar.gz" \
    -O "$quarto_dir/quarto.tar.gz"
printf '%s %s\n' "$quarto_sha256" "$quarto_dir/quarto.tar.gz" | sha256sum --check
tar -xzf "$quarto_dir/quarto.tar.gz" -C "$quarto_dir" --strip-components=1

# Discard any files copied into the publication directory from a previous build
rm -rf build/_site
"$quarto_dir/bin/quarto" render . --profile production