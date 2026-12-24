#!/bin/sh
set -eu

# Package personal Kindle PW5 (kindlepw2 soft-float) KOReader v2026.07.1 builds
# from the official KOReader zip, a cross-compiled libkoreader-cre.so, the
# combined Knuth + fractional-kerning files, and all personal/patches/*.lua.
#
# Usage:
#   personal/scripts/package-pw5-personal.sh \
#       /path/to/koreader-kindlepw2-v2026.07.1.zip \
#       /path/to/stripped-libkoreader-cre.so \
#       [/path/to/output-dir]

if [ "$#" -lt 2 ] || [ "$#" -gt 3 ]; then
    echo "usage: $0 official-kindlepw2.zip built-libkoreader-cre.so [out_dir]" >&2
    exit 2
fi

repo_dir=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
official_zip=$1
built_library=$2
out_dir=${3:-$repo_dir/dist/personal}

case "$official_zip" in /*) ;; *) official_zip=$(pwd)/$official_zip ;; esac
case "$built_library" in /*) ;; *) built_library=$(pwd)/$built_library ;; esac
case "$out_dir" in /*) ;; *) out_dir=$(pwd)/$out_dir ;; esac

unzip -tqq "$official_zip"
if [ ! -f "$built_library" ]; then
    echo "Native library not found: $built_library" >&2
    exit 1
fi

mkdir -p "$out_dir"
work_dir=$(mktemp -d "$out_dir/.stage.XXXXXX")
trap 'rm -rf -- "$work_dir"' EXIT HUP INT TERM

copy_overlay_into() {
    target_root=$1
    install -D -m 0755 "$built_library" \
        "$target_root/koreader/libs/libkoreader-cre.so"
    install -D -m 0644 "$repo_dir/combined/patches/10-knuth-cre-integrated.lua" \
        "$target_root/koreader/patches/10-knuth-cre.lua"
    install -D -m 0644 "$repo_dir/combined/patches/11-knuth-profiles-integrated.lua" \
        "$target_root/koreader/patches/11-knuth-profiles.lua"
    install -D -m 0644 "$repo_dir/combined/patches/12-kerning-profiles-integrated.lua" \
        "$target_root/koreader/patches/12-kerning-profiles.lua"

    for path in \
        frontend/document/credocument.lua \
        frontend/apps/reader/modules/readerfont.lua \
        frontend/apps/reader/modules/readertypeset.lua \
        frontend/ui/data/creoptions.lua
    do
        install -D -m 0644 "$repo_dir/combined/$path" "$target_root/koreader/$path"
    done
    install -D -m 0644 "$repo_dir/combined/plugins/profiles.koplugin/main.lua" \
        "$target_root/koreader/plugins/profiles.koplugin/main.lua"

    install -D -m 0644 "$repo_dir/combined/fonts/Literata-Variable.ttf" \
        "$target_root/koreader/fonts/Literata-Variable.ttf"
    install -D -m 0644 "$repo_dir/combined/fonts/Literata-Italic-Variable.ttf" \
        "$target_root/koreader/fonts/Literata-Italic-Variable.ttf"
    install -D -m 0644 "$repo_dir/combined/fonts/OFL-Literata.txt" \
        "$target_root/koreader/fonts/OFL-Literata.txt"
    install -m 0644 "$repo_dir/packaging/README-COMBINED-v2026.07.1.txt" \
        "$target_root/README-COMBINED-v2026.07.1.txt"

    for patch in "$repo_dir"/personal/patches/*.lua; do
        [ -f "$patch" ] || continue
        install -D -m 0644 "$patch" "$target_root/koreader/patches/$(basename -- "$patch")"
    done
}

# 1. Full KOReader PW5 bundle
full_stage="$work_dir/full"
mkdir -p "$full_stage"
unzip -q "$official_zip" -d "$full_stage"
copy_overlay_into "$full_stage"
full_zip="$out_dir/koreader-v2026.07.1-kindlepw2-knuth-fast-3bar-full.zip"
rm -f "$full_zip"
(cd "$full_stage" && zip -q -r -9 "$full_zip" .)
unzip -tqq "$full_zip"

# 2. Compact overlay-only zip (for updating an existing KOReader v2026.07.1 install)
ovl_stage="$work_dir/overlay"
mkdir -p "$ovl_stage"
copy_overlay_into "$ovl_stage"
ovl_zip="$out_dir/koreader-v2026.07.1-kindlepw2-knuth-fast-3bar-overlay.zip"
rm -f "$ovl_zip"
(cd "$ovl_stage" && zip -q -r -9 "$ovl_zip" .)
unzip -tqq "$ovl_zip"

# 3. Minimal delta zip (just libkoreader-cre.so + personal/patches/*.lua)
delta_stage="$work_dir/delta"
mkdir -p "$delta_stage"
install -D -m 0755 "$built_library" "$delta_stage/koreader/libs/libkoreader-cre.so"
for patch in "$repo_dir"/personal/patches/*.lua; do
    [ -f "$patch" ] || continue
    install -D -m 0644 "$patch" "$delta_stage/koreader/patches/$(basename -- "$patch")"
done
delta_zip="$out_dir/koreader-v2026.07.1-kindlepw2-knuth-3bar-update.zip"
rm -f "$delta_zip"
(cd "$delta_stage" && zip -q -r -9 "$delta_zip" .)
unzip -tqq "$delta_zip"

(cd "$out_dir" && sha256sum \
    "$(basename -- "$full_zip")" \
    "$(basename -- "$ovl_zip")" \
    "$(basename -- "$delta_zip")" > SHA256SUMS.txt)

cat "$out_dir/SHA256SUMS.txt"
