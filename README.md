# Personal KOReader Mods & Kindle PW5 Build

Personal fork of [`hanspinckaers/koreader-knuth-justification`](https://github.com/hanspinckaers/koreader-knuth-justification) for Kindle Paperwhite 5 (KOReader `v2026.07.1`). It combines fast page-level Knuth–Plass justification with small quality-of-life KOReader user patches.

## What's Added Here

### User Patches (standalone or bundled)

| Mod | Path | What it does | Works on stock KOReader? |
|---|---|---|---|
| **Exact dictionary match first** | [`personal/patches/2-dict-exact-match-first.lua`](personal/patches/2-dict-exact-match-first.lua) | When you look up a word like *"tantalizing"*, KOReader's dictionary engine (`sdcv`) can show *"tantalize"* first just because it comes earlier alphabetically. This patch puts exact word matches first inside each dictionary while keeping your dictionary order intact. | Yes — drop the `.lua` file into `koreader/patches/` and restart. |
| **3-part Knuth loading progress bar** | [`personal/patches/2-knuth-refine-progress.lua`](personal/patches/2-knuth-refine-progress.lua) | When opening big books in Knuth page-level mode, KOReader's top-left loading bar hits 99% and looks stuck during the final refinement step. This adds a third segment to the bar so you can see that last step moving. Normal greedy mode still shows the usual 2-part bar. | Needs the custom `libkoreader-cre.so` from Releases (which emits the extra progress steps). |

### Native Engine Improvements

| Mod | Path | What it does |
|---|---|---|
| **Fast Knuth typesetting on huge books + crash fix** | [`combined/native/overlay/crengine/`](combined/native/overlay/crengine/) and [`native/overlay/crengine/`](native/overlay/crengine/) | Removes major slowdowns on very large books (for example, opening *The Complete Novels of Leo Tolstoy* dropped from 50+ minutes to under 2 minutes) and fixes a memory crash during cache eviction. Also submitted upstream on `perf/large-book-knuth-speedup`. |
| **Knuth refinement progress events** | [`combined/native/overlay/crengine/`](combined/native/overlay/crengine/) | Reports live progress during the two Knuth page-refinement passes so the 3-part progress bar patch can display them. |

## Quick Install

- **Just want a standalone user patch** (like `2-dict-exact-match-first.lua`):
  Copy the `.lua` file from `personal/patches/` into `koreader/patches/` on your device and restart KOReader.
- **Want the full Kindle PW5 build** (fast Knuth engine + all personal patches):
  Download a zip from **Releases**, unzip it, and merge its `koreader/` folder into your Kindle's `koreader/` folder (do not delete your existing folder so your settings, history, and fonts stay safe). See [`personal/README.md`](personal/README.md) for the exact `rsync` commands.

## Repository Layout & Branches

### Key paths
- `personal/patches/` — Personal KOReader user patches (auto-bundled into release zips).
- `personal/tests/` — Host-side LuaJIT unit tests for personal patches.
- `personal/scripts/` — Packaging script for Kindle PW5 release zips.
- `combined/` — Integrated Knuth justification + fractional kerning build (`v2026.07.1`).
- `native/`, `plugin/`, `patches/` — Original standalone Knuth overlay plugin and CREngine overlay.
- `scripts/`, `tests/` — Upstream build, sync, and verification scripts/tests.

### Branches
- `personal` *(default)* — Everything below, plus personal Kindle PW5 patches and README.
- `perf/large-book-knuth-speedup` — Clean upstream PR branch with only the Knuth performance and crash fixes.
- `main` — Clean mirror of `hanspinckaers/koreader-knuth-justification`.

---

## Upstream Technical Notes (`koreader-knuth-justification`)

Experimental page-level Knuth/Plass justification for reflowable documents in
KOReader. Every page receives a shared optimized word-space baseline; paragraph
break candidates are scored against that page texture. Hyphenation is free and
hanging punctuation participates in the same optical-width metric.

### Current release base

- KOReader: `v2026.07.1` (`9192014d8bd82a91dc1012473be0f238dedfdb54`)
- koreader-base: `6e4bc81a`
- CREngine: `b32a88ff`
- Target: Kindle 4/5 ARM userspace (`TARGET=kindlepw2`)

### Running tests

Run the upstream plugin/native tests and personal patch tests with LuaJIT:

```sh
./scripts/test.sh
luajit personal/tests/test_3bar_progress.lua
luajit personal/tests/test_dict_exact_match_first.lua
```

### Building from source

Start with an exact recursive checkout of KOReader `v2026.07.1`:

```sh
git clone --recursive --branch v2026.07.1 https://github.com/koreader/koreader.git koreader-v2026.07.1
./scripts/build-combined-kindle.sh /path/to/koreader-v2026.07.1 \
    /path/to/koreader-kindle-v2026.07.1.zip
```

## License

GPL-3.0-or-later. The native files are derived from KOReader's CREngine and
retain the same license.
