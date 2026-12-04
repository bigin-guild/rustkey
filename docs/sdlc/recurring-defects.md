# Recurring defects

One line per defect: what it looks like, then the severity.

- **Shell never initializes the FFI engine:** the event tap starts without the init call, so every key passes through while the unit tests (which init themselves) stay green. High.
- **A global key tap consumes a key with no work to do:** Escape (or any owned key) is swallowed even when nothing needs restoring, breaking that key system-wide. High.
- **Paced work in the key path without a bound:** per-key sleeps sized for short words exceed the latency budget and freeze the tap on a long replacement; every paced path needs a total bound and a measurement. High.
