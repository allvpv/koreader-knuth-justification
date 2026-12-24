# Personal Kindle PW5 KOReader Branch (`personal`)

This branch tracks personal Kindle Paperwhite 5 (11th gen, FW 5.15.1.1, `TARGET=kindlepw2` soft-float, launched via scriptlet) customizations on top of the upstream-ready Knuth performance & UAF fixes (`perf/large-book-knuth-speedup`).

## Branch Layout

- `main`: Clean mirror of `hanspinckaers/koreader-knuth-justification`.
- `perf/large-book-knuth-speedup`: Clean upstream PR branch (Fix 1 page indexes, Fix 2 Knuth DP + HarfBuzz `hasGlyphInfo` cache, `LVRendLineInfo` use-after-free fix, and unit tests).
- `personal`: Everything in `perf/large-book-knuth-speedup`, plus personal Kindle-only additions that are not intended for upstream.

## Personal Additions on This Branch

1. **3-segment Knuth refinement progress bar:**
   - Native CREngine (`combined/native/overlay/crengine/`): emits `OnFormatProgress(101..300)` during the two Knuth page-target refinement passes (`101..200` for pass 1, `201..300` for pass 2). Greedy mode still emits only `0..100`.
   - User patch (`personal/patches/2-knuth-refine-progress.lua`): extends the top-left progress bar from 2 glued boxes to 3 equal glued boxes when Knuth page-level mode is active (Load/Styles | Pass 1 Format | Knuth Refinement). Greedy mode and cache saves keep the stock 2-box bar.

2. **Future custom user patches:**
   - Drop any additional KOReader user patches (for example, the custom book-title opening dialog patch) into `personal/patches/`.
   - `personal/scripts/package-pw5-personal.sh` automatically bundles every `personal/patches/*.lua` file into `koreader/patches/` in the full, overlay, and minimal update release zips.

## Installing a Release on Kindle PW5 (macOS + scriptlet)

Download one of the zips from **GitHub Releases**:

- **Already on KOReader `v2026.07.1` integrated build:** use `koreader-v2026.07.1-kindlepw2-knuth-fast-3bar-overlay.zip` (2.2 MB) or `koreader-v2026.07.1-kindlepw2-knuth-3bar-update.zip` (1.2 MB).
- **Fresh install / upgrading from an older KOReader version:** use `koreader-v2026.07.1-kindlepw2-knuth-fast-3bar-full.zip` (41 MB).

Merge only `koreader/` onto the Kindle (do **not** replace/delete your existing `koreader/` directory, so `settings/`, `history/`, `readest.koplugin`, and custom fonts like NV Scarlet stay intact):

```bash
unzip koreader-v2026.07.1-kindlepw2-knuth-fast-3bar-overlay.zip -d koreader-update
rsync -av koreader-update/koreader/ /Volumes/Kindle/koreader/
```

Eject safely and restart KOReader via your scriptlet.
