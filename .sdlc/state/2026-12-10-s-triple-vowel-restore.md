# 2026-12-10-s-triple-vowel-restore
Status: done
Process: 3
Track: S   (footprint: 1 file)
Risk: low
Top model: opus
Base: aeee9b2
Owner: tammai.it@gmail.com
Tool: claude-code
Current: Stage 4 – Ship

## Tasks
1. **Drop a vowel's undo key that ends a run of three for an English word** — AC-001, AC-002
   - Files: `rust/engine/src/buffer.rs`, `rust/engine/tests/corpus/undo_english.tsv`, `rust/engine/tests/undo_english_corpus.rs`

## Public Surface
- none

## Gate log
- 2026-12-10 Stage 1: pass
- 2026-12-10 Stage 2: pass — no review: low risk, no UI path, no public surface; engine and FFI tests, clippy, `engine_allocs` pass
- 2026-12-10 Measure: Gõ Nhanh's lists unchanged (96,132 of 97,592 English, 30,327 of 30,337 Telex); `make bench` 76–168 ns per key p50, overlapping the runs without the change

## Deviations
- none
