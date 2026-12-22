use std::process::Command;

fn run_ok(args: &[&str]) -> String {
    let output = Command::new(env!("CARGO_BIN_EXE_rustkey"))
        .args(args)
        .output()
        .expect("rustkey binary runs");
    assert!(
        output.status.success(),
        "stderr: {}",
        String::from_utf8_lossy(&output.stderr)
    );
    String::from_utf8_lossy(&output.stdout).trim_end().to_string()
}

#[test]
fn type_prints_the_telex_result() {
    assert_eq!(run_ok(&["type", "vieejt"]), "việt");
}

#[test]
fn type_prints_the_restored_word() {
    assert_eq!(run_ok(&["type", "text"]), "text");
}

#[test]
fn type_expands_a_shortcut() {
    assert_eq!(run_ok(&["type", "vn"]), "Việt Nam");
}

#[test]
fn type_vni_prints_the_vni_result() {
    assert_eq!(run_ok(&["type", "--vni", "vie65t d9u7o7ng2 abc1"]), "việt đường abc1");
}

#[test]
fn type_vni_without_keys_types_nothing() {
    assert!(!run_ok(&["type", "--vni"]).contains("--vni"), "the flag was typed as keys");
}
