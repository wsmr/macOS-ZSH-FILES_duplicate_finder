# ──────────────────────────────────────────────────────────────────────────────
# macOS-ZSH-FILES_duplicate_finder
# https://github.com/wsmr/macOS-ZSH-FILES_duplicate_finder
#
# duplicate_finder — Find duplicate files and move them to DUPLICATE_FILE_TYPE_*
#
# Usage:
#   duplicate_finder [DIRECTORY] [OPTIONS]
#
# Options:
#   --mode=MODE           Detection mode (default: content)
#                           content    → by SHA-256 file hash          [DEFAULT]
#                           type-size  → by extension + file size
#                           type       → by extension only
#                           name       → by filename only
#                           name-size  → by filename + file size
#   --skip-hidden=BOOL    Skip hidden files/dot-files (default: true)
#   --dry-run             Preview moves without changing anything
#   --min-size=KB         Skip files smaller than N kilobytes (default: 0)
#   --ext=a,b,c           Only process specific extensions (e.g. jpg,pdf,mp4)
#   --max-depth=N         Limit directory scan depth (default: unlimited)
#   --verbose             Show every scanned file during detection phase
#   --debug               Show structured debug block for every moved file
#   --help                Show this help message
#
# Examples:
#   duplicate_finder ~/Downloads
#   duplicate_finder ~/Documents --mode=name-size
#   duplicate_finder . --mode=type-size --ext=jpg,png --dry-run
#   duplicate_finder ~/Music --mode=content --min-size=100 --verbose
#   duplicate_finder ~/Pictures --skip-hidden=false --debug
#
# Apply changes without restarting terminal -> source ~/.zshrc
# ──────────────────────────────────────────────────────────────────────────────
duplicate_finder() {

  # ─── Defaults ──────────────────────────────────────────────────────────────
  local root_dir="."
  local mode="content"        # content | type-size | type | name | name-size
  local skip_hidden=true      # Skip dot-files / hidden files
  local dry_run=false
  local min_size_kb=0
  local filter_exts=""
  local max_depth=""
  local verbose=false
  local debug=false

  # ─── Help ──────────────────────────────────────────────────────────────────
  _df_usage() {
    echo ""
    echo "📖  duplicate_finder — Find & move duplicate files"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "Usage: duplicate_finder [DIRECTORY] [OPTIONS]"
    echo ""
    echo "Detection Modes (--mode=MODE):"
    echo "  content     Duplicates share the same SHA-256 hash      [DEFAULT]"
    echo "  type-size   Duplicates share extension + file size"
    echo "  type        Duplicates share the same file extension"
    echo "  name        Duplicates share the same filename"
    echo "  name-size   Duplicates share filename + file size"
    echo ""
    echo "Other Options:"
    echo "  --skip-hidden=true|false  Skip dot/hidden files (default: true)"
    echo "  --dry-run                 Preview moves — no files will be changed"
    echo "  --min-size=KB             Ignore files smaller than N KB (default: 0)"
    echo "  --ext=jpg,pdf,mp4         Only process these file extensions"
    echo "  --max-depth=N             Limit scan to N directory levels deep"
    echo "  --verbose                 Print every file during the scan phase"
    echo "  --debug                   Show structured debug block per moved file"
    echo "  --help                    Show this help message"
    echo ""
    echo "Output folders (created inside target directory):"
    echo "  DUPLICATE_FILE_TYPE_JPG/"
    echo "  DUPLICATE_FILE_TYPE_PDF/"
    echo "  DUPLICATE_FILE_TYPE_<EXT>/  ...etc."
    echo ""
    echo "Examples:"
    echo "  duplicate_finder ~/Downloads"
    echo "  duplicate_finder ~/Documents --mode=name-size"
    echo "  duplicate_finder . --mode=type-size --ext=jpg,png --dry-run"
    echo "  duplicate_finder ~/Music --mode=content --min-size=100 --verbose"
    echo "  duplicate_finder ~/Pictures --skip-hidden=false --debug"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo ""
  }

  # ─── Argument Parsing ──────────────────────────────────────────────────────
  for arg in "$@"; do
    case "$arg" in
      --help|-h)
        _df_usage
        return 0
        ;;
      --mode=*)
        mode="${arg#*=}"
        ;;
      --skip-hidden=*)
        local sh_val="${arg#*=}"
        case "$sh_val" in
          true|yes|1)   skip_hidden=true  ;;
          false|no|0)   skip_hidden=false ;;
          *)
            echo "❌ --skip-hidden must be true or false. Got: $sh_val"
            return 1
            ;;
        esac
        ;;
      --dry-run)
        dry_run=true
        ;;
      --min-size=*)
        min_size_kb="${arg#*=}"
        ;;
      --ext=*)
        filter_exts="${arg#*=}"
        ;;
      --max-depth=*)
        max_depth="${arg#*=}"
        ;;
      --verbose)
        verbose=true
        ;;
      --debug)
        debug=true
        ;;
      -*)
        echo "❌ Unknown option: $arg"
        echo "   Run: duplicate_finder --help"
        return 1
        ;;
      *)
        root_dir="$arg"
        ;;
    esac
  done

  # ─── Validate Mode ─────────────────────────────────────────────────────────
  case "$mode" in
    content|type|type-size|name|name-size) ;;
    *)
      echo "❌ Invalid --mode: '$mode'"
      echo "   Valid modes: content, type, type-size, name, name-size"
      echo "   Run: duplicate_finder --help"
      return 1
      ;;
  esac

  # ─── Validate Numeric Options ──────────────────────────────────────────────
  if ! [[ "$min_size_kb" =~ ^[0-9]+$ ]]; then
    echo "❌ --min-size must be a positive integer (kilobytes). Got: $min_size_kb"
    return 1
  fi
  if [[ -n "$max_depth" ]] && ! [[ "$max_depth" =~ ^[0-9]+$ ]]; then
    echo "❌ --max-depth must be a positive integer. Got: $max_depth"
    return 1
  fi

  # ─── Resolve Directory ─────────────────────────────────────────────────────
  if [[ ! -d "$root_dir" ]]; then
    echo "❌ Directory not found: $root_dir"
    return 1
  fi
  local abs_path
  abs_path="$(cd "$root_dir" && pwd)"

  # ─── Mode Label ────────────────────────────────────────────────────────────
  local mode_label
  case "$mode" in
    content)    mode_label="Content  (SHA-256 Hash)" ;;
    type)       mode_label="Type     (Extension only)" ;;
    type-size)  mode_label="Type + Size (Extension + File Size)" ;;
    name)       mode_label="Name     (Filename only)" ;;
    name-size)  mode_label="Name + Size (Filename + File Size)" ;;
  esac

  # ─── Capture size BEFORE any moves ─────────────────────────────────────────
  local size_kb size_mb size_gb size_display
  size_kb=$(du -sk "$abs_path" 2>/dev/null | awk '{print $1}')
  size_mb=$(awk "BEGIN {printf \"%.1f\", $size_kb/1024}")
  size_gb=$(awk "BEGIN {printf \"%.3f\", $size_kb/1024/1024}")
  if awk "BEGIN {exit !($size_gb >= 1)}"; then
    size_display="${size_gb} GB  (${size_mb} MB)"
  else
    size_display="${size_mb} MB"
  fi

  # ─── Print Header ──────────────────────────────────────────────────────────
  echo ""
  echo "🔍  DUPLICATE FINDER — PREVIEW"
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  echo "📍  Path:         $abs_path"
  echo "⚙️   Mode:         $mode_label"
  echo "🙈  Skip Hidden:  $skip_hidden"
  [[ -n "$max_depth" ]]       && echo "📏  Max Depth:    $max_depth level(s)"
  [[ "$min_size_kb" -gt 0 ]]  && echo "📦  Min Size:     ${min_size_kb} KB"
  [[ -n "$filter_exts" ]]     && echo "🔎  Extensions:   $filter_exts"
  $dry_run                    && echo "👁️   Dry Run:      ON — no files will be moved"
  $verbose                    && echo "📢  Verbose:      ON"
  $debug                      && echo "🐛  Debug:        ON"
  echo "💾  Total Size:   $size_display"
  echo ""

  # ─── Build Extension Filter Array ──────────────────────────────────────────
  local -a ext_filter_arr=()
  if [[ -n "$filter_exts" ]]; then
    IFS=',' read -rA ext_filter_arr <<< "$filter_exts"
    ext_filter_arr=("${(@U)ext_filter_arr}")
  fi

  # ─── Temp Files ────────────────────────────────────────────────────────────
  local tmp_scan="/tmp/df_scan_$$"
  local tmp_dupes="/tmp/df_dupes_$$"
  rm -f "$tmp_scan" "$tmp_dupes"

  # ─── Phase 1: Collect Eligible Files ───────────────────────────────────────
  echo "📂  Scanning directory..."
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

  local -a find_args=("$abs_path" "-type" "f")
  [[ -n "$max_depth" ]] && find_args=("$abs_path" "-maxdepth" "$max_depth" "-type" "f")

  find "${find_args[@]}" | while read -r file; do
    local filename ext ext_upper

    filename="$(basename "$file")"

    # Skip hidden files if enabled
    if $skip_hidden; then
      [[ "$filename" == .* ]] && continue
    fi

    # Skip files already inside a DUPLICATE_FILE_TYPE_ folder
    local rel_path="${file#$abs_path/}"
    local top_folder="${rel_path%%/*}"
    [[ "$top_folder" =~ ^DUPLICATE_FILE_TYPE_ ]] && continue

    # Determine extension
    ext="${filename##*.}"
    [[ "$ext" == "$filename" ]] && ext="NO_EXT"
    ext_upper="${ext:u}"

    # Apply extension filter
    if [[ ${#ext_filter_arr[@]} -gt 0 ]]; then
      local match=false
      for fe in "${ext_filter_arr[@]}"; do
        [[ "$fe" == "$ext_upper" ]] && match=true && break
      done
      $match || continue
    fi

    # Apply min-size filter
    if [[ "$min_size_kb" -gt 0 ]]; then
      local fsize_kb
      fsize_kb=$(du -sk "$file" 2>/dev/null | awk '{print $1}')
      [[ "$fsize_kb" -lt "$min_size_kb" ]] && continue
    fi

    echo "$file" >> "$tmp_scan"
  done

  local scanned_count=0
  [[ -f "$tmp_scan" ]] && scanned_count=$(wc -l < "$tmp_scan" | tr -d ' ')
  echo "📊  Files eligible for scanning: $scanned_count"
  echo ""

  if [[ "$scanned_count" -eq 0 ]]; then
    echo "✅  No eligible files found. Nothing to do."
    rm -f "$tmp_scan" "$tmp_dupes"
    return 0
  fi

  # ─── Phase 2: Detect Duplicates ────────────────────────────────────────────
  echo "🔬  Detecting duplicates..."
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

  typeset -A seen_keys
  local dupe_count=0
  local processed=0

  while read -r file; do
    local filename ext ext_upper fsize key

    filename="$(basename "$file")"
    ext="${filename##*.}"
    [[ "$ext" == "$filename" ]] && ext="NO_EXT"
    ext_upper="${ext:u}"
    ((processed++))

    # ── Build detection key ──
    case "$mode" in
      content)
        key=$(shasum -a 256 "$file" 2>/dev/null | awk '{print $1}')
        ;;
      type)
        key="$ext_upper"
        ;;
      type-size)
        fsize=$(stat -f%z "$file" 2>/dev/null || stat -c%s "$file" 2>/dev/null)
        key="${ext_upper}__${fsize}"
        ;;
      name)
        key="$filename"
        ;;
      name-size)
        fsize=$(stat -f%z "$file" 2>/dev/null || stat -c%s "$file" 2>/dev/null)
        key="${filename}__${fsize}"
        ;;
    esac

    if $verbose; then
      printf "  🔍 %-50s  [key: %.24s...]\n" "$filename" "$key"
    fi

    if [[ -z "${seen_keys[$key]}" ]]; then
      # First occurrence — record as original
      seen_keys[$key]="$file"
    else
      # Duplicate — store: duplicate_path § ext_upper § original_path
      # § is used as delimiter (safe: unlikely to appear in file paths)
      echo "${file}§${ext_upper}§${seen_keys[$key]}" >> "$tmp_dupes"
      ((dupe_count++))
      echo "  🔴  Duplicate : $(basename "$file")"
      echo "       Original  : $(basename "${seen_keys[$key]}")"
      echo "       Orig. Path: ${seen_keys[$key]}"
      echo ""
    fi
  done < "$tmp_scan"

  # ─── Summary Before Action ─────────────────────────────────────────────────
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  echo "📊  Scanned:          $processed file(s)"
  echo "📊  Duplicates found: $dupe_count file(s)"

  if [[ "$dupe_count" -eq 0 ]]; then
    echo ""
    echo "✅  No duplicates found. Nothing to move."
    rm -f "$tmp_scan" "$tmp_dupes"
    return 0
  fi

  echo ""
  echo "⚠️   Duplicate files will be moved to:"
  echo "    DUPLICATE_FILE_TYPE_<EXT>/  inside → $abs_path"
  echo "    All original files will remain in place."
  echo ""

  # ─── Dry Run — exit here ───────────────────────────────────────────────────
  if $dry_run; then
    echo "👁️   DRY RUN complete — no files were moved."
    rm -f "$tmp_scan" "$tmp_dupes"
    return 0
  fi

  # ─── Confirmation Prompt ───────────────────────────────────────────────────
  echo -n "❓  Proceed and move $dupe_count duplicate(s)? (yes/no): "
  read -r response

  if [[ "$response" != "yes" && "$response" != "y" && \
        "$response" != "Y"   && "$response" != "YES" ]]; then
    echo "❌  Operation cancelled. No files were moved."
    rm -f "$tmp_scan" "$tmp_dupes"
    return 0
  fi

  echo ""
  echo "🚀  Moving duplicates..."
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

  # ─── Phase 3: Move Duplicates ──────────────────────────────────────────────
  local moved=0
  local failed=0

  while IFS="§" read -r file ext_upper original_file; do

    # ── Reset all locals at the TOP of every iteration — prevents bleed ──
    local filename=""
    local ext=""
    local base=""
    local dest_dir=""
    local dest_file=""
    local count=""
    local renamed=false
    local file_location_before=""

    filename="$(basename "$file")"
    ext="${filename##*.}"
    [[ "$ext" == "$filename" ]] && ext="NO_EXT"

    dest_dir="$abs_path/DUPLICATE_FILE_TYPE_${ext_upper}"
    mkdir -p "$dest_dir"
    dest_file="$dest_dir/$filename"

    # Snapshot exact source path before the move happens
    file_location_before="$file"

    # ── Resolve filename collision inside destination folder ──
    if [[ -e "$dest_file" ]]; then
      base="${filename%.*}"
      count=1
      while [[ -e "$dest_dir/${base}_${count}.${ext}" ]]; do
        ((count++))
      done
      dest_file="$dest_dir/${base}_${count}.${ext}"
      renamed=true
    fi

    # ── Separator for readability ──
    echo "----------"

    # ── Move FIRST — then print result (output always follows the action) ──
    if mv "$file" "$dest_file" 2>/dev/null; then
      if $renamed; then
        echo "  ✅  Moved (renamed): $filename  →  $(basename "$dest_file")"
      else
        echo "  ✅  Moved: $filename"
      fi
      echo "       To:       $dest_file"
      echo "       From:     $file_location_before"
      echo "       Original: $original_file"

      # ── Debug block printed AFTER the move confirmation ──
      if $debug; then
        echo "  filename=$filename"
        echo "  ext=$ext"
        echo "  base='${base}'"
        echo "  dest_dir='$dest_dir'"
        echo "  dest_file='$dest_file'"
        echo "  count='${count}'"
      fi

      ((moved++))
    else
      echo "  ❌  Failed to move: $filename"
      echo "       From: $file_location_before"
      if $debug; then
        echo "  ext=$ext"
        echo "  dest_dir=$dest_dir"
      fi
      ((failed++))
    fi

  done < "$tmp_dupes"

  # ─── Cleanup ───────────────────────────────────────────────────────────────
  rm -f "$tmp_scan" "$tmp_dupes"

  # ─── Final Summary — shown AFTER all moves are complete ────────────────────
  echo ""
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  echo "🎉  Done!"
  echo "  ✅  Moved:  $moved duplicate file(s)"
  [[ "$failed" -gt 0 ]] && \
  echo "  ❌  Failed: $failed file(s) — check permissions"
  echo ""
  echo "📊  Scanned:          $scanned_count file(s)"
  echo "📊  Duplicates found: $dupe_count file(s)"
  echo ""
  echo "📍  Path:       $abs_path"
  echo "⚙️   Mode:       $mode_label"
  echo "💾  Total Size: $size_display"
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  echo ""
}
