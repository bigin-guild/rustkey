---
type: decision
title: Scaling roadmap
description: The steps this product's architecture takes as it grows, each with the trigger that justifies it.
tags: [architecture, scaling]
updated: 2026-12-03
---

# Scaling roadmap

Take a step only when its trigger is met and the team decides; the steps are independent, so one change takes one step. A change that takes a step is sized L.

| Step | Trigger | What changes | What stays |
|---|---|---|---|
| Move the word lists to a packaged data file | The English/technical dictionaries and abbreviations push the binary or start-up past the size budget | Word lists load from one data file at startup and are cached in memory | Engine API, FFI contract, tests |
| Add a second platform shell | A Windows or Linux build is decided | A new shell captures keys and calls the same engine through the FFI | Engine code, tests, Telex/VNI behaviour |
| Split the FFI bridge from the engine crate | The shell needs a different ABI, or a second consumer appears | The bridge moves to its own crate that depends on the engine | Engine API, behaviour |
