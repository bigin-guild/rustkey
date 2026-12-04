# Recurring defects

One line per defect: what it looks like, then the severity.

- **Shell never initializes the FFI engine:** the event tap starts without the init call, so every key passes through while the unit tests (which init themselves) stay green. High.
- **A global key tap consumes a key with no work to do:** Escape (or any owned key) is swallowed even when nothing needs restoring, breaking that key system-wide. High.
- **Paced work in the key path without a bound:** per-key sleeps sized for short words exceed the latency budget and freeze the tap on a long replacement; every paced path needs a total bound and a measurement. High.
- **Backspace tone rule keyed on a missing target:** a pending tone (`qu` + a later consonant) is dropped when a consonant goes; clear only when the removed letter carried the tone. High.
- **Derived state loses provenance:** reconstructing raw keys from the rendered word drops consumed or overridden keys; keep the typed keys and remove only the deleted ones. High.
- **Byte index used as a char index:** `String::len()`/`remove` on a buffer holding a multi-byte character panics. High.
