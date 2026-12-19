# Digital Notebook

[Frank's Engineering Notebook](https://frank-engineering-notebook.pages.dev/) is a Quarto website.
The source lives in `website/`. Submit changes by pull request. Cloudflare Pages runs `build.sh`
when a change merges into `main`.

## Development

Install Quarto (the deployment uses 1.10.18). Run these commands from the repository root.

| Command | Output | Reference links |
| --- | --- | --- |
| `quarto preview website` | `build/_preview/` | Prefer a local copy, then fall back to R2 |
| `quarto render website` | `build/_preview/` | Same as preview, without the server |
| `quarto render website --profile production` | `build/_site/` | Always use R2 |

You can also preview an individual chapter with `quarto preview website/path/to/chapter.qmd`.
After changing a resource mapping, render the website again to refresh every page that uses it.

## Textbooks and other large files

Each resource has one ID that you can reuse in any chapter. The two acoustics chapters, for
example, both use this entry in their Quarto front matter.

```yaml
format:
  html:
    other-links:
      - text: Kinsler et al. (2000)
        href: "resource:kinsler-2000"
        icon: file-pdf
```

To use a book already on your computer, create **`website/_resources.local.yaml`**. Git ignores
this file. List only the paths you want to override, using absolute paths or paths relative to
`website/`. Single quotes keep Windows backslashes literal.

```yaml
kinsler-2000: 'D:\Books\Acoustics\Kinsler 4th edition.pdf'
strikwerda-2007: '../files/Strikwerda.pdf'
```

An explicit override must point to a file. A typo reports an error so you can fix it immediately.
Without an override, the preview uses the shared `local` path if that file exists, then the R2 URL.
Keep private files outside the repository or in a Git-ignored `files/` directory.

### Add a resource or move it in R2

Edit [website/_resources.yaml](website/_resources.yaml) under `files`. For example, if you move
the acoustics book to a new bucket key, its entry could look like this.

```yaml
kinsler-2000:
  local: files/acoustics.pdf
  r2: textbooks/physics/Kinsler 2000.pdf
```

- Use lowercase letters, digits, hyphens and underscores for IDs. Start with a letter or digit.
- `local` is optional. Its path starts at `website/` and is independent of the chapter's location.
- `r2` is the object key under `base-url`. Enter the raw key with forward slashes, including
  any spaces, without a leading slash. The build encodes each segment. To link directly to a
  PDF page, use `href: "resource:kinsler-2000#page=42"`.
- While drafting, you can omit `r2` if you have a local copy. Production requires an R2 key
  for each linked ID. Upload the file before publishing. Rendering never contacts the bucket
  to upload files or check their existence.

Use ordinary relative paths such as `![Diagram](assets/diagram.png)` for images tracked in Git.

## Build and tests

Quarto runs [website/_resources.ts](website/_resources.ts) with its bundled TypeScript runtime.
The script resolves links only in pages Quarto just rendered. It copies each referenced local
file once per render into `build/_preview/references/` so the preview server can serve it.
Production ignores private overrides. Cloudflare publishes only `build/_site/`.
The deployment script installs and verifies the pinned Quarto release and starts with a clean
publication directory.

Run `bash tests/resource-links.sh` to check both profiles with temporary files. The tests need
only Bash, standard shell utilities and Quarto.
