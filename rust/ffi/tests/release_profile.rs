#[test]
fn release_profile_unwinds_so_the_ffi_guard_works() {
    let manifest = std::fs::read_to_string(concat!(env!("CARGO_MANIFEST_DIR"), "/../Cargo.toml"))
        .expect("the workspace manifest is readable");
    let release = manifest
        .split("[profile.release]")
        .nth(1)
        .expect("the workspace declares [profile.release]");
    let section = release.split("\n[").next().unwrap_or(release);
    assert!(
        section.lines().any(|line| line.trim() == r#"panic = "unwind""#),
        "[profile.release] must say panic = \"unwind\":\n{section}"
    );
}
