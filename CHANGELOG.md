# Changelog — macOS-ZSH-FILES_duplicate_finder

All notable changes to `macOS-ZSH-FILES_duplicate_finder` will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

---

## [1.0.0] — 2026-03-11

### Added
- Initial release of `duplicate_finder`
- 5 detection modes: `content`, `type`, `type-size`, `name`, `name-size`
- `--skip-hidden=true|false` — configurable hidden file filtering
- `--dry-run` — preview all moves without touching any files
- `--min-size=KB` — skip files below a minimum size threshold
- `--ext=a,b,c` — filter scan to specific file extensions only
- `--max-depth=N` — limit directory recursion depth
- `--verbose` — print every scanned file during detection phase
- `--debug` — show structured internals block per moved file
- `--help` — full in-terminal usage reference
- Safe re-run behaviour — already-organised files inside `DUPLICATE_FILE_TYPE_*/` are skipped
- Filename collision handling — auto-renames to `file_1.ext`, `file_2.ext`, etc.
- Per-move log showing `To`, `From`, and `Original` paths for every moved file
- Final summary showing total scanned, duplicates found, path, mode, and directory size
- Cross-platform `stat` support (macOS + Linux)
- SHA-256 content hashing via `shasum`
