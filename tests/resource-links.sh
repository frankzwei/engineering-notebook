#!/usr/bin/env bash
# Run with the Quarto CLI on PATH. All source files and outputs are disposable.
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/website/notes/files"
cp website/{_resources.ts,_quarto-production.yaml} "$tmp/website/"
# Use the real project settings without the notebook's navigation tree.
sed '/^website:/,$d' website/_quarto.yaml > "$tmp/website/_quarto.yaml"
cd "$tmp"
unset QUARTO_PROFILE

printf 'private copy' > 'Draft #1.pdf'
printf 'default copy' > website/notes/files/default.pdf
printf "book: '%s/Draft #1.pdf'\n" "$PWD" > website/_resources.local.yaml
cat > website/_resources.yaml <<'YAML'
base-url: https://example.org/bucket/
files:
  book:
    local: notes/files/default.pdf
    r2: "books/Published #2.pdf"
  paper:
    local: files/missing.pdf
    r2: articles/paper.pdf
YAML
cat > website/notes/chapter.qmd <<'QMD'
---
title: Example
format:
  html:
    toc: true
    other-links:
      - text: Book
        href: "resource:book#page=42"
      - text: Paper
        href: "resource:paper"
---

# A chapter

`resource:book` and [an ordinary link](https://example.org/other).
QMD

preview=build/_preview/notes/chapter.html
public=build/_site/notes/chapter.html

expect_render_error() {
    local message=$1
    shift
    if quarto render website --quiet "$@" > log 2>&1; then
        echo "Expected render to fail with $message" >&2
        exit 1
    fi
    grep -Fq "$message" log || { cat log >&2; exit 1; }
}

quarto render website --quiet
grep -Fq 'href="../references/book.pdf#page=42"' "$preview"
grep -Fq 'href="https://example.org/bucket/articles/paper.pdf"' "$preview"
cmp 'Draft #1.pdf' build/_preview/references/book.pdf

printf 'book: unavailable.pdf\n' > website/_resources.local.yaml
expect_render_error 'cannot find "unavailable.pdf" for book'

# A local-only draft is usable before there is an object in R2.
rm website/_resources.local.yaml
cp website/_resources.yaml catalog
sed '/Published/d' catalog > website/_resources.yaml
quarto render website/notes/chapter.qmd --quiet
cmp website/notes/files/default.pdf build/_preview/references/book.pdf
expect_render_error 'R2 object key for "book"' --profile production

# Production must ignore even a broken private mapping and exclude local PDFs.
mv catalog website/_resources.yaml
printf 'book: [' > website/_resources.local.yaml
quarto render website --profile production --quiet
grep -Fq 'href="https://example.org/bucket/books/Published%20%232.pdf#page=42"' "$public"
grep -Fq 'href="https://example.org/other"' "$public"
grep -Fq '>resource:book</code>' "$public"
test -z "$(find build/_site -name '*.pdf' -print)"
printf '\n[Missing](resource:unknown)\n' >> website/notes/chapter.qmd
expect_render_error 'unknown resource "unknown"' --profile production
echo "Resource link checks passed."
