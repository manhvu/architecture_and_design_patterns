# Proposal

## Why

The mdBook site declares a `mdbook-mermaid` preprocessor and the guide states Mermaid diagrams render, but the built site never loads the Mermaid JavaScript library. The preprocessor only rewrites ` ```mermaid ` fences into `<pre class="mermaid">` blocks; without the library those blocks stay as plain text. As a result, diagrams do not render locally or on the deployed GitHub Pages site.

## What Changes

- Run `mdbook-mermaid install` to add the required `additional-js` entries (`mermaid.min.js`, `mermaid-init.js`) to `book.toml` and commit the generated asset files.
- Ensure the mdBook build copies and serves those assets so diagrams render in both local preview and the deployed site.
- Update the GitHub Pages guide to document the mermaid asset requirement.

## Capabilities

### New Capabilities
None.

### Modified Capabilities
- `docs-site-config`: add a requirement that Mermaid diagrams render in the built site.

## Impact

- `book.toml` (`[output.html]` additional-js)
- New committed assets: `mermaid.min.js`, `mermaid-init.js` at repo root
- `guides/github-pages.md` documentation
- `.github/workflows/pages.yml` (no change required; assets ship with the repo)
