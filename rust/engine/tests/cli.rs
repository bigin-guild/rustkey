use std::process::Command;

#[test]
fn type_prints_the_telex_result() {
    let output = Command::new(env!("CARGO_BIN_EXE_rustkey"))
        .args(["type", "vieejt"])
        .output()
        .expect("rustkey binary runs");
    assert!(
        output.status.success(),
        "stderr: {}",
        String::from_utf8_lossy(&output.stderr)
    );
    assert_eq!(
        String::from_utf8_lossy(&output.stdout).trim_end(),
        "việt"
    );
}

#[test]
fn type_prints_the_restored_word() {
    let output = Command::new(env!("CARGO_BIN_EXE_rustkey"))
        .args(["type", "text"])
        .output()
        .expect("rustkey binary runs");
    assert!(
        output.status.success(),
        "stderr: {}",
        String::from_utf8_lossy(&output.stderr)
    );
    assert_eq!(String::from_utf8_lossy(&output.stdout).trim_end(), "text");
}

#[test]
fn type_expands_a_shortcut() {
    let output = Command::new(env!("CARGO_BIN_EXE_rustkey"))
        .args(["type", "vn"])
        .output()
        .expect("rustkey binary runs");
    assert!(
        output.status.success(),
        "stderr: {}",
        String::from_utf8_lossy(&output.stderr)
    );
    assert_eq!(
        String::from_utf8_lossy(&output.stdout).trim_end(),
        "Việt Nam"
    );
}
