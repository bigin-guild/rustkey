---
type: gotcha
title: @Published emits before the value is set
description: A Combine sink on a @Published property still sees the old value.
tags: [swift, combine, swiftui]
---

# @Published emits before the value is set

Symptom: a menu-bar title or label goes stale when another view changes an `@Published` property, even though the observing closure runs.

Cause: `@Published` publishes in `willSet`, so inside `sink` the property still holds the previous value. A `refresh()` that reads `state.mode` sees the old mode, not the one just set.

Fix: build the UI from the emitted element (`sink { mode in apply(mode) }`, as `MenuBar` does), not from the property. Never call the setter from the observer; defer to the next run loop if the property must be read.

How to detect: change the property from a second view (Settings) and look at the other surface. A unit test that only checks the property cannot see this; the status item must be driven by the emission.
