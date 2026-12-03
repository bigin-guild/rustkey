//! Rustkey engine: Vietnamese input transforms (Telex/VNI), syllable validation
//! and English auto-restore. Pure `std`, no OS dependencies, so it builds and
//! tests without macOS.

/// The engine's version, taken from `Cargo.toml`.
pub const VERSION: &str = env!("CARGO_PKG_VERSION");
