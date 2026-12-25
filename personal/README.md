# Personal Kindle PW5 KOReader Branch (`personal`)

This branch tracks personal Kindle Paperwhite 5 (11th gen, FW 5.15.1.1, `TARGET=kindlepw2` soft-float, launched via scriptlet) customizations on top of the upstream-ready Knuth performance & crash fixes (`perf/large-book-knuth-speedup`).

## Personal Patches (`personal/patches/`)

Every `personal/patches/*.lua` file is automatically bundled into `koreader/patches/` by `personal/scripts/package-pw5-personal.sh`.

1. **[`personal/patches/2-dict-exact-match-first.lua`](patches/2-dict-exact-match-first.lua)** *(standalone — works on stock KOReader)*
   - Fixes the `sdcv` alphabetical ordering quirk ([Dushistov/sdcv#89](https://github.com/Dushistov/sdcv/issues/89)) where looking up an inflected word that also has its own entry (like *"tantalizing"*) shows the base stem (*"tantalize"*) first.
   - Stably promotes exact matches (case-sensitive, then case-insensitive) to the top within each dictionary while preserving your configured dictionary order and homograph order.
   - Unit test: `luajit personal/tests/test_dict_exact_match_first.lua`.

2. **[`personal/patches/2-knuth-refine-progress.lua`](patches/2-knuth-refine-progress.lua)** *(pairs with the custom `libkoreader-cre.so` on this branch)*
   - Native CREngine (`combined/native/overlay/crengine/`) emits `OnFormatProgress(101..300)` during the two Knuth page-target refinement passes (`101..200` for pass 1, `201..300` for pass 2). Greedy mode still emits only `0..100`.
   - The user patch extends KOReader's top-left loading bar from 2 segments to 3 equal segments when Knuth page-level mode is active (Load/Styles | Format | Knuth Refinement). Greedy mode and cache saves keep the stock 2-segment bar.
   - Unit test: `luajit personal/tests/test_3bar_progress.lua`.

## Installing a Release on Kindle PW5 (macOS + scriptlet)

Download one of the zips from **GitHub Releases**:

- **Already on KOReader `v2026.07.1` integrated build:** use `koreader-v2026.07.1-kindlepw2-knuth-fast-3bar-overlay.zip` or `koreader-v2026.07.1-kindlepw2-knuth-3bar-update.zip`.
- **Fresh install / upgrading from an older KOReader version:** use `koreader-v2026.07.1-kindlepw2-knuth-fast-3bar-full.zip`.

Merge only `koreader/` onto the Kindle (do **not** replace/delete your existing `koreader/` directory, so `settings/`, `history/`, plugins, and custom fonts stay intact):

```bash
unzip koreader-v2026.07.1-kindlepw2-knuth-fast-3bar-overlay.zip -d koreader-update
rsync -av koreader-update/koreader/ /Volumes/Kindle/koreader/
```

Eject safely and restart KOReader via your scriptlet.
