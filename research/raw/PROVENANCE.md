# Raw source snapshot — provenance record

`research/raw/` is a byte-verbatim copy of the `~/git/rbbt-text` **working tree** taken
2026-08-23, immediately before the porting waves begin. All subsequent porting work reads
from this snapshot; `~/git/rbbt-text` itself is never modified.

## Source identity

- HEAD: `d6fc1d0ee50e7538ad8b294aed6eb24f9ecd1ffa` (branch master)
- `git status --porcelain` at snapshot time: ` M lib/rbbt/document.rb` (the single
  pre-existing uncommitted fix, captured verbatim in
  `research/baseline/rbbt-text-uncommitted.diff`)
- The snapshot therefore **includes** that uncommitted fix, as intended ("read the working
  tree").

## Contents (counts verified with `find … -type f | wc -l`)

| path | files | notes |
|---|---|---|
| `research/raw/lib/` | 43 | whole lib tree, incl. fixed `lib/rbbt/document.rb` |
| `research/raw/share/` | 17 | 6 data assets + 11 install scripts + helper dirs |
| `research/raw/bin/` | 1 | `get_ppis.rb` (broken, quarantine candidate) |
| `research/raw/test/` | 38 | 37 `test_*.rb` + `test_helper.rb` |
| `research/raw/Rakefile` | 1 | jeweler/rdoc/roodi/rcov legacy |
| `research/raw/rbbt-text.gemspec` | 1 | gemspec as shipped |
| `research/raw/VERSION` | 1 | `1.6.0` |
| **total** | **102** | 632K |

Not copied: `pkg/` (build output), `LICENSE` (already present in scout-text), `.git/`.

## Verification performed

```
$ diff -r ~/git/rbbt-text/lib   research/raw/lib     -> empty  (LIB CLEAN)
$ diff -r ~/git/rbbt-text/share  research/raw/share   -> empty  (SHARE CLEAN)
$ diff -r ~/git/rbbt-text/bin    research/raw/bin     -> empty  (BIN CLEAN)
$ diff -r ~/git/rbbt-text/test   research/raw/test    -> empty  (TEST CLEAN)
$ cmp Rakefile rbbt-text.gemspec VERSION             -> CLEAN (all 3)
```

File-count parity source vs snapshot: 43/43 lib, 17/17 share, 1/1 bin, 38/38 test.

## Process note (why the snapshot was re-taken)

An earlier partial snapshot under `research/raw/` contained **numbered-line extracts**
(prefixed `1\t`, `2\t`, …) of some lib files — an artifact of an earlier read-only
inspection pass, not verbatim source. Those were deleted and replaced wholesale with
`cp -a` copies; the diff verification above was run **after** the replacement, so the
current contents are byte-identical to the source working tree. Any porting reference to
"research/raw" in later waves refers to this clean copy.
