# rbbt-text source repo snapshot (read-only reference)

- HEAD: d6fc1d0ee50e7538ad8b294aed6eb24f9ecd1ffa
- branch: master
- status:  M lib/rbbt/document.rb;
- date: 2026-08-23T10:51:21+02:00

## Repo metrics (computed)
| metric | value | evidence |
|---|---|---|
| version (VERSION file) | 1.6.0 | `cat VERSION` -> `1.6.0` (no trailing newline) |
| lib/ files | 43 | `find lib -type f \| wc -l` |
| lib/ LOC (wc -l) | 4302 | `find lib -type f -print0 \| xargs -0 wc -l \| tail -1` |
| lib/ non-blank lines | 3530 | `grep -vc '^$' files` |
| lib/ non-blank non-comment | 3319 | naive: excl. lines starting with `#` |
| test/ files | 38 (37 tests + 1 test_helper.rb) | `find test -type f \| wc -l` |
| tracked files | 105 | `git ls-files \| wc -l` |
| files excl. .git | 106 | includes ignored `pkg/rbbt-text-1.6.0.gem` |
| README/doc/*.md/*.rdoc | NONE | find returns nothing |
| top-level dirs | bin lib pkg share test + files LICENSE Rakefile VERSION rbbt-text.gemspec | |
