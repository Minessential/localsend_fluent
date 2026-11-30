# CLAUDE.md

Always use the pinned toolchain from **`mise.toml`** — run **`mise exec -- flutter`** / **`mise exec -- dart`** (or work in a
`mise activate`d shell), never the bare `flutter` / `dart` binaries: the system-wide toolchain will not match the pin, and
`mise install` is what fetches the pinned SDK.

Full guidance for this repository lives in AGENTS.md:

@AGENTS.md
