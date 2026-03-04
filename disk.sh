#!/usr/bin/env bash
# Disk Audit v3.1 (macOS / Dev) — fail-safe, read-only
# It prints disk usage for common dev caches and big folders.
# Never deletes anything.

set -u  # don't use -e here: we want to continue even if a command fails
export LC_ALL=C

TOP_N="${TOP_N:-50}"
TOP_DEPTH="${TOP_DEPTH:-3}"
BIG_FILE_MB="${BIG_FILE_MB:-500}"

NODE_SCAN="${NODE_SCAN:-0}"
GIT_SCAN="${GIT_SCAN:-0}"
BUILD_SCAN="${BUILD_SCAN:-0}"

PROJECT_DIRS_ENV="${PROJECT_DIRS:-}"
PROJECT_DIRS_DEFAULT=(
  "$HOME/Development"
  "$HOME/Projects"
  "$HOME/work"
  "$HOME/repos"
)

DU_BIN="du"
command -v gdu >/dev/null 2>&1 && DU_BIN="gdu"

hr() { echo "------------------------------------------------------------"; }
title() { echo ""; hr; echo "$1"; hr; }
has() { command -v "$1" >/dev/null 2>&1; }

safe() { "$@" 2>/dev/null || true; }

size_of() {
  local path="$1"
  if [ -e "$path" ]; then
    safe "$DU_BIN" -sh "$path" | awk '{print $1}' || echo "-"
  else
    echo "-"
  fi
}

print_item() {
  local label="${1:-UNKNOWN}"
  local path="${2:-}"
  local sz
  if [ -z "$path" ]; then
    printf "%-34s %10s  %s\n" "$label" "-" "(path not provided)"
    return 0
  fi
  sz="$(size_of "$path")"
  printf "%-34s %10s  %s\n" "$label" "$sz" "$path"
}

top_folders() {
  local depth="$1"
  local path="$2"
  safe "$DU_BIN" -h -d "$depth" "$path" | sort -hr | head -n "$TOP_N" || true
}

get_project_dirs() {
  local -a dirs=("${PROJECT_DIRS_DEFAULT[@]}")
  if [ -n "$PROJECT_DIRS_ENV" ]; then
    IFS=":" read -r -a dirs <<< "$PROJECT_DIRS_ENV"
  fi
  echo "${dirs[@]}"
}

scan_dirs_by_name() {
  local root="$1"
  local name="$2"
  local maxdepth="$3"
  local out="$4"

  safe find "$root" -maxdepth "$maxdepth" -type d -name "$name" -prune \
    | while read -r p; do
        kb=$(safe "$DU_BIN" -sk "$p" | awk '{print $1}' || echo 0)
        hs=$(safe "$DU_BIN" -sh "$p" | awk '{print $1}' || echo "-")
        printf "%012d\t%-8s\t%s\n" "${kb:-0}" "${hs:-0}" "$p" >> "$out"
      done
}

scan_build_artifacts() {
  local root="$1"
  local maxdepth="$2"
  local out="$3"
  local patterns=("dist" "build" ".next" ".nuxt" ".turbo" ".cache" "Pods" "DerivedData")

  for name in "${patterns[@]}"; do
    safe find "$root" -maxdepth "$maxdepth" -type d -name "$name" -prune \
      | while read -r p; do
          kb=$(safe "$DU_BIN" -sk "$p" | awk '{print $1}' || echo 0)
          hs=$(safe "$DU_BIN" -sh "$p" | awk '{print $1}' || echo "-")
          printf "%012d\t%-8s\t%s\n" "${kb:-0}" "${hs:-0}" "$p" >> "$out"
        done
  done
}

echo "MACOS DEV DISK AUDIT v3.1 (fail-safe, read-only)"
echo "Host: $(safe scutil --get ComputerName || echo "Mac")"
echo "User: $USER"
echo "Date: $(date)"
echo "DU:   $DU_BIN"
echo "TOP:  $TOP_N (depth=$TOP_DEPTH)"
echo "Big files: > ${BIG_FILE_MB}MB"
echo "Scans: NODE_SCAN=$NODE_SCAN, GIT_SCAN=$GIT_SCAN, BUILD_SCAN=$BUILD_SCAN"
echo ""

title "High-signal locations (dev caches & artifacts)"

print_item "Xcode DerivedData"            "$HOME/Library/Developer/Xcode/DerivedData"
print_item "Xcode Archives"               "$HOME/Library/Developer/Xcode/Archives"
print_item "iOS Simulators (CoreSim)"     "$HOME/Library/Developer/CoreSimulator"
print_item "CoreSimulator Devices"        "$HOME/Library/Developer/CoreSimulator/Devices"

title "Homebrew"
if has brew; then
  BREW_CACHE="$(safe brew --cache || true)"
  [ -n "${BREW_CACHE:-}" ] && print_item "Homebrew cache" "$BREW_CACHE"
  print_item "Homebrew Cellar (Apple)"    "/opt/homebrew/Cellar"
  print_item "Homebrew Cellar (Intel)"    "/usr/local/Cellar"
  echo ""
  echo "brew cleanup preview (first 40 lines):"
  safe brew cleanup -n | head -n 40 || true
  echo "..."
else
  echo "Homebrew not found"
fi

title "Docker"
if has docker; then
  echo "docker system df:"
  safe docker system df
  echo ""
  echo "docker system df -v (first 120 lines):"
  safe docker system df -v | head -n 120 || true
else
  echo "Docker not found"
fi

title "Node / JS caches"
print_item "NPM cache"                    "$HOME/.npm"
print_item "Yarn cache"                   "$HOME/.cache/yarn"
print_item "PNPM store"                   "$HOME/.pnpm-store"
print_item "node-gyp cache"               "$HOME/Library/Caches/node-gyp"
print_item "Corepack cache"               "$HOME/Library/Caches/Corepack"

title "Flutter / Dart"
print_item "pub-cache"                    "$HOME/.pub-cache"
print_item "Flutter SDK (common path)"    "$HOME/flutter"
print_item "Flutter SDK cache"            "$HOME/flutter/bin/cache"

title "Android / Java / Gradle"
print_item "Gradle cache"                 "$HOME/.gradle"
print_item "Android SDK"                  "$HOME/Library/Android/sdk"
print_item "Android Studio caches"        "$HOME/Library/Caches/Google/AndroidStudio"
print_item "Android Studio logs"          "$HOME/Library/Logs/Google/AndroidStudio"

title "macOS user caches/logs/support"
print_item "User Caches"                  "$HOME/Library/Caches"
print_item "User Logs"                    "$HOME/Library/Logs"
print_item "Application Support"          "$HOME/Library/Application Support"

title "Other common hogs"
print_item "Mail Downloads"               "$HOME/Library/Containers/com.apple.mail/Data/Library/Mail Downloads"
print_item "iOS device backups"           "$HOME/Library/Application Support/MobileSync/Backup"
print_item "Messages Attachments"         "$HOME/Library/Messages/Attachments"
print_item "Photos Library"               "$HOME/Pictures/Photos Library.photoslibrary"
print_item "Chrome cache"                 "$HOME/Library/Caches/Google/Chrome"
print_item "Safari cache"                 "$HOME/Library/Caches/com.apple.Safari"

title "User folders"
print_item "Downloads"                    "$HOME/Downloads"
print_item "Desktop"                      "$HOME/Desktop"
print_item "Documents"                    "$HOME/Documents"

title "TOP ${TOP_N} biggest folders in ~ (depth=${TOP_DEPTH})"
top_folders "$TOP_DEPTH" "$HOME"

title "Time Machine local snapshots"
if has tmutil; then
  safe tmutil listlocalsnapshots / || echo "No local snapshots (or Time Machine not configured)."
else
  echo "tmutil not found"
fi

title "Big files (first 20 per root) > ${BIG_FILE_MB}MB"
HEAVY_ROOTS=("$HOME/Downloads" "$HOME/Documents" "$HOME/Desktop" "$HOME/Library")
for r in "${HEAVY_ROOTS[@]}"; do
  [ -d "$r" ] || continue
  echo "Scanning: $r"
  safe find "$r" -type f -size +"${BIG_FILE_MB}"M -exec ls -lh {} \; \
    | awk '{print $5, $9}' \
    | head -n 20 || true
  echo ""
done

if [ "$NODE_SCAN" = "1" ] || [ "$GIT_SCAN" = "1" ] || [ "$BUILD_SCAN" = "1" ]; then
  title "Project scans (optional)"
  tmpfile="$(mktemp)"
  trap 'rm -f "$tmpfile"' EXIT

  read -r -a PROJECT_DIRS <<< "$(get_project_dirs)"
  echo "Project roots:"
  for d in "${PROJECT_DIRS[@]}"; do echo " - $d"; done
  echo ""

  for root in "${PROJECT_DIRS[@]}"; do
    [ -d "$root" ] || continue
    echo "Scanning: $root"

    [ "$NODE_SCAN" = "1" ] && scan_dirs_by_name "$root" "node_modules" 8 "$tmpfile"
    [ "$GIT_SCAN"  = "1" ] && scan_dirs_by_name "$root" ".git" 8 "$tmpfile"
    [ "$BUILD_SCAN"= "1" ] && scan_build_artifacts "$root" 8 "$tmpfile"
  done

  echo ""
  echo "TOP scanned items by size:"
  if [ -s "$tmpfile" ]; then
    sort -rn "$tmpfile" | head -n 60 | awk -F'\t' '{printf "%-8s  %s\n", $2, $3}'
  else
    echo "Nothing found (or paths not present)."
  fi
fi

echo ""
hr
echo "Done. No deletions were performed."
hr