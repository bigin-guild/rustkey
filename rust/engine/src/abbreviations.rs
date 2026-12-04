//! Shortcut expansions applied when a word ends (prd.md § 5.2).

const SHORTCUTS: &str = include_str!("../data/abbreviations.tsv");

pub(crate) fn expand(raw: &str) -> Option<&'static str> {
    SHORTCUTS.lines().find_map(|line| {
        let (shortcut, expansion) = line.split_once('\t')?;
        (shortcut == raw).then_some(expansion)
    })
}
