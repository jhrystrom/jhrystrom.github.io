# Dependencies live in pyproject.toml; uv.lock keeps a local run and a CI run identical.

# Page passwords live in .env as <NAME>_PWD (e.g. PARTY_PWD), so encrypt/qr don't prompt.
set dotenv-load

# List available commands.
default:
    @just --list

# Install the pre-commit hook that runs `just check` before each commit.
install-hooks:
    uv run pre-commit install

# Build the site into _site/. Pass --future to include scheduled posts.
build *flags:
    uv run build.py {{flags}}

# Build, serve on :8000, and rebuild on change. `just dev --future` previews scheduled posts.
dev *flags: (build flags)
    #!/usr/bin/env bash
    set -euo pipefail
    trap 'kill 0' EXIT
    uvx watchfiles "uv run build.py {{flags}}" content templates static &
    python3 -m http.server 8000 --directory _site

# Encrypt private/<name>.html into content/locked/<name>.json, served at /p/<name>/.
# Keeps the existing password; `just encrypt <name> --new-password` replaces it.
encrypt name *flags:
    uv run encrypt.py {{name}} {{flags}}

# Write private/<name>-qr.png, a link that opens /p/<name>/ with the password filled in.
qr name:
    uv run encrypt.py {{name}} --qr

# Format everything in place.
fmt:
    uv run ruff format .
    uv run mdformat content/

# Fail on anything malformed. CI runs exactly this.
check:
    uv run build.py --out .check-site --strict
    uv run ruff format --check .
    uv run ruff check .
    uv run mdformat --check content/
    just test

# Generator unit tests; no browser installation needed.
test *flags:
    uv run pytest -m 'not layout' {{flags}}

# Render the site in headless Chromium at phone-to-desktop widths and check the layout.
# Failure screenshots land in .layout-screenshots/; --layout-screenshots captures all pages.
# First run: `uv run playwright install --only-shell chromium`.
test-layout *flags:
    uv run pytest -m layout {{flags}}
