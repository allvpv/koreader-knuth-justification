# Personal KOReader Knuth Justification Build (Kindle PW5)

Personal fork of [`hanspinckaers/koreader-knuth-justification`](https://github.com/hanspinckaers/koreader-knuth-justification) for Kindle Paperwhite 5 (KOReader `v2026.07.1`). This repository contains only Knuth–Plass justification engine improvements, crash fixes, and the matching 3-part loading bar patch. (General KOReader patches and plugins live separately in [`allvpv/koreader-patches`](https://github.com/allvpv/koreader-patches).)

## What's Added Here

### Knuth User Patch

| Mod | Path | What it does | Requirements |
|---|---|---|---|
| **3-part Knuth loading progress bar** | [`personal/patches/2-knuth-refine-progress.lua`](personal/patches/2-knuth-refine-progress.lua) | When opening big books in Knuth page-level mode, KOReader's top-left loading bar hits 99% and looks stuck during the final refinement step. This adds a third segment to the bar so you can see that last step moving. Normal greedy mode still shows the usual 2-part bar. | Needs the custom `libkoreader-cre.so` built from this branch (which emits the extra progress steps). |

### Native Engine Improvements

| Mod | Path | What it does |
|---|---|---|
| **Fast Knuth typesetting on huge books + cache UAF fix** | [`combined/native/overlay/crengine/`](combined/native/overlay/crengine/) and [`native/overlay/crengine/`](native/overlay/crengine/) | Removes major slowdowns on very large books (for example, opening *The Complete Novels of Leo Tolstoy* dropped from 50+ minutes to under 2 minutes) and fixes a memory use-after-free during cache eviction. Submitted upstream on `perf/large-book-knuth-speedup`. |
| **In-page footnotes double-free crash fix** | [`combined/native/overlay/crengine/`](combined/native/overlay/crengine/) and [`native/overlay/crengine/`](native/overlay/crengine/) | Fixes a `munmap_chunk()` / `Bus error` crash when opening EPUBs with in-page footnotes in Knuth page-level mode by giving `CompactArray` proper deep-copy semantics and removing the redundant `target_pages(*pages)` copy during refinement. Submitted upstream on `fix/knuth-footnotes-double-free`. |
| **Knuth refinement progress events** | [`combined/native/overlay/crengine/`](combined/native/overlay/crengine/) | Reports live progress (`101..300`) during the two Knuth page-refinement passes so the 3-part progress bar patch can display them. |

## Quick Install

Download a build from **Releases**, unzip it, and merge its `koreader/` folder into your Kindle's `koreader/` folder (do not delete your existing folder so your settings, history, and fonts stay safe). See [`personal/README.md`](personal/README.md) for the exact `rsync` / `scp` commands.

## Repository Layout & Branches

### Key paths
- `personal/patches/` — Knuth-specific personal user patch (`2-knuth-refine-progress.lua`), auto-bundled into release zips.
- `personal/tests/` — Host-side LuaJIT unit test for the 3-part Knuth progress bar patch.
- `personal/scripts/` — Packaging script for Kindle PW5 release zips.
- `combined/` — Integrated Knuth justification + fractional kerning build (`v2026.07.1`).
- `native/`, `plugin/`, `patches/` — Original standalone Knuth overlay plugin and CREngine overlay.
- `scripts/`, `tests/` — Upstream build, sync, and verification scripts/tests.

### Branches
- `personal` *(default)* — Everything below, plus the 3-part Knuth refinement progress bar and PW5 packaging.
- `perf/large-book-knuth-speedup` — Clean upstream PR branch with the Knuth performance speedup and `LVRendLineInfo` UAF fix.
- `fix/knuth-footnotes-double-free` — Clean upstream PR branch fixing the in-page footnotes double-free crash.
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

Run the upstream plugin/native tests and the 3-bar progress test with LuaJIT:

```sh
./scripts/test.sh
luajit personal/tests/test_3bar_progress.lua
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
