# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

A solver for the **Soma cube** (Piet Hein's puzzle): 7 polycube pieces that assemble into a 3×3×3 cube. The program enumerates and de-duplicates all essentially-distinct solutions; the known correct total is **240** (rotations and reflections collapsed).

## Build & run

The solver is two Swift files, `main.swift` + `gameState.swift`, both under `CubePuzzleTest/CubePuzzle-test/CubePuzzle-test/`.

- **Run it:** `./run.sh` (repo root). Builds optimized into `./build/soma` (git-ignored) and runs. The full search takes a couple of seconds (plus compile time) and ends with a clear `Total distinct solutions found: 240` tally.
- **Manual build:** `swiftc -O <dir>/main.swift <dir>/gameState.swift -o soma && ./soma`
- **Xcode:** `xcodebuild -project CubePuzzleTest/CubePuzzle-test/CubePuzzle-test.xcodeproj -scheme CubePuzzle-test build CODE_SIGNING_ALLOWED=NO` (or open in Xcode and Run).

There is **no test target**. Correctness is validated behaviorally by the solution count (see toggles below). A useful pattern when changing the geometry/dedup code is a small standalone `swiftc` harness that duplicates the pure functions and asserts symmetry-group properties (e.g. `generateAllRotations` yields 24 distinct orientations for an asymmetric solid).

### Critical build constraint

Swift only allows top-level statements in a file **named exactly `main.swift`**. The live solver's entry code therefore *must* live in `main.swift`. Do not rename it or move its top-level code into a differently-named file — the build will fail with "expressions are not allowed at the top level". (Historically the working code lived in `24-01-20 main.swift` and would not compile until renamed.)

## Architecture

Data model (all in `main.swift` unless noted):
- **`Piece`** — one of the 7 canonical shapes (`p1V`…`p7P`), each a 3×3×3 `[[[Int]]]` matrix whose cells hold `0` (empty) or the piece's ordinality `1–7`. Emoji (`emojiChars`) are display-only.
- **`Place`** — a concrete placement (orientation + translation) of a piece. Stored redundantly as both a `matrix` and an `idBitString` (27-bit occupancy `UInt`) so overlap tests are a single `&`.
- **`GameState`** (`gameState.swift`) — an **immutable value type** carrying the full move history (remaining pieces, placed `Place`s, occupancy bitstring, level). Recursion builds a fresh `GameState(prevGameState:nextPlace:)` per move, so each stack frame preserves its own state.
- **`Solutions`** (`gameState.swift`) — collects finished `Solution`s and holds `cacheOfHashes`, the set of canonical keys used for de-duplication.

Flow:
1. `initializeDataStructures()` generates every legal `Place` per piece = all rotations (`generateAllRotations`) × all translations (`translateMatrix`), de-duped by bitstring, then scored/sorted.
2. `runRecursivePlay(gameState:)` is depth-first backtracking. A placement is legal iff `idBitString & board == 0`. At level 7 (full cube) it computes the board's canonical key and records the solution only if that key is new.

### The de-duplication is the subtle part — read this before touching it

The whole difficulty is not counting the same solution 48× (24 rotations × 2 reflections). The mechanism is an **exact canonical key** (`canonicalKey(forMatrix:)`), *not* a heuristic hash:

- The key is the **minimum 27-char encoding** (`fastEncode`) taken over the board's entire symmetry orbit. Two boards share a key iff one is a symmetry of the other.
- **`generateAllRotations` must produce the complete 24-rotation orbit.** It does this by *closure* — repeatedly applying the three axis rotations until no new orientation appears. A previous version used a fixed I→J→K sequence that silently produced only **21 of 24** orientations, which both under-generated placements and broke dedup. If you rewrite it, verify it yields 24.
- **Reflections + chirality:** `collapseReflections` (default `true`) adds the reflected orbit. A reflection turns each piece into its mirror; the only chiral pair is **p5A🔵 ↔ p6B💜**, so the reflected board is relabeled via `relabelChiralPair` (swap 5↔6). The other five pieces are achiral.

### Verification levers (toggles at the top of `main.swift`)

- `collapseReflections = true` → **240** (standard count); `= false` → **480** (rotations only). 480 = 2×240 confirms every solution is chiral and that both the rotation and reflection logic are correct. Use this as the regression check after any change to the geometry/dedup code.
- `breakRootSymmetry = true` (default) prunes the first-played piece's placements to one representative per symmetry class (p3T: 72 → 4), shrinking the search ~20× (~90s → ~2s) while still finding all solutions. **Invariant:** the grouping must use the same `canonicalKey` as solution dedup — if the two symmetry groups ever diverge, solutions can be missed. Both the 240 and 480 checks hold with it on.
- `useConstrainedTestPlaces = false` (default) runs the full search. Set `true` to restrict each piece to a hard-coded handful of placements for a fast smoke test (finds only a couple of solutions).

## Repo conventions

- `backups/` holds dated historical versions of the source and is **not** part of the Xcode build (not referenced in the pbxproj). The old async/actor `main.swift` lives there, superseded.
- `results/` (run output logs) and `build/` are git-ignored; run output also writes into `results/` next to the working directory.
- The root **"Initial commit" is a deliberately AI-free, hand-written baseline** (late 2023). Keep that history intact; later fixes are on top.
- Coordinate convention (i, j, k) is documented in the header comment of `main.swift`; rotations are about the grid center, so a full 3×3×3 cube maps onto itself under rotation (no translation needed when canonicalizing a complete board).

## References

- Project design notes / write-up (Tana): https://app.tana.inc?nodeid=FbhDhTBoZ2lS
