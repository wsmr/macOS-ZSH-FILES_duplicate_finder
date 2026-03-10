# 🔍 macOS-ZSH-FILES_duplicate_finder

> A fast, configurable Zsh shell function that detects and moves duplicate files into organised `DUPLICATE_FILE_TYPE_<EXT>/` folders — without deleting anything.

![Shell](https://img.shields.io/badge/shell-zsh-informational?style=flat-square&logo=gnu-bash)
![Platform](https://img.shields.io/badge/platform-macOS%20%7C%20Linux-lightgrey?style=flat-square)
![License](https://img.shields.io/badge/license-MIT-green?style=flat-square)
![Version](https://img.shields.io/badge/version-1.0.0-blue?style=flat-square)
![Repo](https://img.shields.io/badge/repo-macOS--ZSH--FILES__duplicate__finder-orange?style=flat-square&logo=github)

---

## ✨ Features

- **5 detection modes** — content hash, name, name+size, type, type+size
- **Non-destructive** — only moves duplicates, never deletes anything
- **Safe re-runs** — already-organised files are automatically skipped
- **Collision handling** — duplicate filenames are auto-renamed (`file_1.ext`, `file_2.ext`, …)
- **Dry-run mode** — preview every action before committing
- **Configurable filters** — by extension, minimum file size, and directory depth
- **Hidden file control** — skip or include dot-files with a single flag
- **Cross-platform** — works on macOS and Linux

---

## 📦 Installation

**1. Clone the repository**
```zsh
git clone https://github.com/wsmr/macOS-ZSH-FILES_duplicate_finder.git
```

**2. Source the function in your shell config**

Add this line to your `~/.zshrc`:
```zsh
source ~/path/to/macOS-ZSH-FILES_duplicate_finder/duplicate_finder.zsh
```

**3. Reload your shell**
```zsh
source ~/.zshrc
```

That's it — `duplicate_finder` is now available as a terminal command.

---

## 🚀 Usage

```
duplicate_finder [DIRECTORY] [OPTIONS]
```

If no directory is given, the **current directory** is used.

---

## ⚙️ Detection Modes

| Mode | How duplicates are identified | Speed |
|---|---|---|
| `content` *(default)* | Identical SHA-256 file hash | ★★☆☆ Slowest — most accurate |
| `type-size` | Same extension + same file size | ★★★☆ Fast heuristic |
| `type` | Same file extension | ★★★★ Fastest — broadest |
| `name` | Identical filename | ★★★☆ Fast |
| `name-size` | Same filename + same file size | ★★★☆ Fast, more precise |

> **Note:** `content` mode implicitly checks size — two files of different sizes will always produce different SHA-256 hashes, so `--mode=content-size` would be redundant.

---

## 🔧 Options

| Option | Default | Description |
|---|---|---|
| `--mode=MODE` | `content` | Detection mode (see table above) |
| `--skip-hidden=true\|false` | `true` | Skip dot-files and hidden files |
| `--dry-run` | off | Preview moves without changing any files |
| `--min-size=KB` | `0` | Ignore files smaller than N kilobytes |
| `--ext=a,b,c` | all | Only process specific extensions (e.g. `jpg,pdf,mp4`) |
| `--max-depth=N` | unlimited | Limit scan depth to N directory levels |
| `--verbose` | off | Print every scanned file during detection phase |
| `--debug` | off | Show structured internals block per moved file |
| `--help` | — | Show help message |

---

## 📋 Examples

```zsh
# Scan current directory using default content mode
duplicate_finder

# Scan a specific folder
duplicate_finder ~/Downloads

# Use name + size mode
duplicate_finder ~/Documents --mode=name-size

# Only look at images, preview without moving
duplicate_finder ~/Pictures --mode=type-size --ext=jpg,png --dry-run

# Include hidden files, skip anything under 100 KB
duplicate_finder ~/Music --skip-hidden=false --min-size=100

# Limit scan to 2 levels deep with verbose output
duplicate_finder ~/Projects --max-depth=2 --verbose

# Show full debug internals for every moved file
duplicate_finder ~/Downloads --debug
```

---

## 📁 Output Structure

Duplicate files are moved into extension-specific folders created inside the target directory. Original files are never touched.

```
target-directory/
├── DUPLICATE_FILE_TYPE_JPG/
│   ├── photo_copy.jpg
│   └── IMG_001.jpg
├── DUPLICATE_FILE_TYPE_PDF/
│   ├── resume.pdf
│   └── resume_1.pdf        ← renamed to avoid collision
├── DUPLICATE_FILE_TYPE_MP4/
│   └── clip.mp4
└── ... (all originals remain exactly where they were)
```

---

## 🖥️ Sample Output

```
🔍  DUPLICATE FINDER — PREVIEW
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
📍  Path:         /Users/wsmr/Pictures/Temp
⚙️   Mode:         Content  (SHA-256 Hash)
🙈  Skip Hidden:  true
💾  Total Size:   33.125 GB  (33920.0 MB)

📂  Scanning directory...
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
📊  Files eligible for scanning: 7030

🔬  Detecting duplicates...
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  🔴  Duplicate : resume_copy.pdf
       Original  : resume.pdf
       Orig. Path: /Users/wsmr/Pictures/Temp/Docs/resume.pdf

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
📊  Scanned:          7030 file(s)
📊  Duplicates found: 47 file(s)

❓  Proceed and move 47 duplicate(s)? (yes/no): yes

🚀  Moving duplicates...
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
----------
  ✅  Moved: resume_copy.pdf
       To:       /Users/wsmr/Pictures/Temp/DUPLICATE_FILE_TYPE_PDF/resume_copy.pdf
       From:     /Users/wsmr/Pictures/Temp/Archive/resume_copy.pdf
       Original: /Users/wsmr/Pictures/Temp/Docs/resume.pdf

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
🎉  Done!
  ✅  Moved:  47 duplicate file(s)

📊  Scanned:          7030 file(s)
📊  Duplicates found: 47 file(s)

📍  Path:       /Users/wsmr/Pictures/Temp
⚙️   Mode:       Content  (SHA-256 Hash)
💾  Total Size: 33.125 GB  (33920.0 MB)
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
```

---

## ⚠️ Important Notes

- **Re-run safe** — files already inside a `DUPLICATE_FILE_TYPE_*/` folder are automatically skipped on subsequent runs.
- **No deletions** — this tool only ever moves files. Nothing is deleted.
- **`set -x` warning** — if your shell has xtrace enabled (`set -x` or `setopt XTRACE` in `~/.zshrc`), variable names will leak into the output. Disable it with `set +x`.
- **`content` mode on large directories** — SHA-256 hashing every file is thorough but slow on very large directories (e.g. 30+ GB). Use `--mode=type-size` for a fast first pass.

---

## 🧩 Compatibility

| Environment | Status |
|---|---|
| macOS (Zsh) | ✅ Tested |
| Linux (Zsh) | ✅ Compatible |
| Bash | ❌ Not supported — uses Zsh-specific syntax |

---

## 📄 License

MIT © [wsmr](https://github.com/wsmr)  
See [LICENSE](./LICENSE) for full terms.

---

## 🤝 Contributing

Contributions, issues and feature requests are welcome.  
Feel free to open an [issue](https://github.com/wsmr/macOS-ZSH-FILES_duplicate_finder/issues) or submit a pull request.

1. Fork the repository
2. Create your feature branch: `git checkout -b feature/my-new-mode`
3. Commit your changes: `git commit -m 'feat: add my-new-mode'`
4. Push to the branch: `git push origin feature/my-new-mode`
5. Open a Pull Request

---

## 📌 Changelog

See [CHANGELOG.md](./CHANGELOG.md) for version history.
