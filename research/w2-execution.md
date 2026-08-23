W2 execution log — bow + greek + text/misc (plan rows 40-43)
=============================================================

## 1. Files ported / created

| row | upstream (research/raw) | target | action |
|---|---|---|---|
| 40 | `lib/rbbt/bow/misc.rb` | `lib/scout/text/bow/misc.rb` | port-with-fixes: B15 (dead `trigger_terms` claim dropped), lazy stopwords, `Scout::Text::Greek` module deriving all three maps from the tsv (U1), U6 globals kept as lazy compat accessors, `String#is_special?/#downcase_first/#arabic` global, CONSONANTS empty-allowlist documented |
| 41 | `lib/rbbt/bow/bow.rb` | `lib/scout/text/bow/bow.rb` | port-with-fixes: `require 'stemmer'` rescue-wrapped with informative RuntimeError on use; stopwords call routed through lazy `Scout::Text.stopwords` (B15); header comments corrected (stopwords from bow/misc shipped asset; filter is `word.length > 2`) |
| 42 | `lib/rbbt/bow/dictionary.rb` | `lib/scout/text/bow/dictionary.rb` | port-with-fixes: B6 (`slice(0, limit-1)` → `slice(0, limit)` in TF_IDF#best and KL#best; `Hash[*flat]` → safe pair-wise build) |
| 43 | `lib/rbbt/text/misc.rb` | `lib/scout/text/text/misc.rb` | port-with-fixes: B3 bracket path `Scout::Text.share.text["greek.tsv"]`; returns real Hash; reopens the REAL top-level Misc (deviation d2) |
| — | `share/text/greek.tsv` | extended per U1 | added `Transliteration` column (24 latin values from the inline `$greek` hash in raw bow/misc.rb; `lamda`→`lambda` normalized); header `#: :type=:single` → `:type=:list`; first-name-wins collisions documented in the file header |
| — | `share/rnorm/tokens_default` | updated | dropped the `require 'rbbt/util/misc'` line (D2 note); `$greek`/`$stopwords` references KEPT — they now resolve through the lazy compat accessors (U6), verified by probe |
| — | — | `lib/scout/text.rb` | require chain + bow/misc, bow/bow, bow/dictionary, text/misc |
| — | — | tests | `test/unit/scout/text/bow/{test_bow,test_misc,test_dictionary,test_greek}.rb` |

## 2. Probes (outputs)

1. Greek derivation (fresh process, `ruby -Ilib`):
   `Scout::Text::Greek.greek['beta']` → `"b"`, `$greek['beta']` → `"b"` (same object, `.equal?(g)` true);
   `inverse_greek`: `e→epsilon` (epsilon row precedes eta in tsv), `o→omicron`, `b→beta`; 24 names;
   table shape: 49 rows (24 upper + 24 lower + final sigma), rows are `[name, translit]` pairs.
2. Misc.greek_characters: `Misc.greek_characters['β']` → `"beta"`, `['Β']` → `"Beta"`; class `Hash` (B3 locked).
3. Laziness probe (`tmp/w2_lazy_probe.rb`, Open/IO hooks on share/):
   `OK: no share/ IO during require; $stopwords and $greek both nil until first use`
   `stopwords loaded on demand: 184 words; $stopwords set: true`
   `greek loaded on demand: beta -> b; $greek set: true`
4. `ruby -Ilib -e "require 'scout-text'"` → chain ok (bow modules loadable, no share read at require).

## 3. Test counts

| layer | before W2 | after W2 |
|---|---|---|
| `rake test` (unit) | 51 tests / 185 assertions | **69 tests / 277 assertions** (bow 4/5, misc 3/13, dictionary 7/39, greek 4/35) |
| `rake test:all` | 51/185 | **69/277**; integration + system layers still empty → "skipping layer", exit 0 |

Upstream-failing dictionary assertion now green (B6): `best(:limit => 1)` returns
exactly 1; `best` without limit returns every term (`tf_idf.keys.length`).

## 4. Fixes applied (plan bug list)

- **B6** dictionary off-by-one: both `best` implementations `slice(0, limit)`;
  `Hash[*flat]` replaced by pair-wise `each_slice(2)` build. Locked by
  `test_best` (`limit => 1` → 1) and a new no-limit assertion.
- **B15** bow/misc: dead `Rbbt.share.wordlists.trigger_terms.define_as_url` claim
  dropped; stopwords lazily read from the SHIPPED asset (upstream error message
  "install the wordlists" is gone with it); no share IO at require (probe §2.3).
- **B3** text/misc path bug: bracket path; `Hash` result; greek regression tests
  lock value + type + inverse determinism + round-trips.
- **U1** greek.tsv: single source of truth (49 rows × 3 cols); `$greek`,
  `$inverse_greek`, `Misc.greek_characters` all derived from it.
- **U6** globals: `$greek`/`$inverse_greek`/`$stopwords` memoized compat
  accessors (lazily set on first use of `Scout::Text::Greek.greek` /
  `inverse_greek` / `Scout::Text.stopwords`); shipped `tokens_default` untouched
  except the require-line drop.

## 5. W1 Critic repairs folded in

1. `lib/scout/text/document/annotation.rb` header: B13 claim corrected — the
   TC_CONNECTIONS fix belongs in test_helper (already done there), this file is a
   plain port; only the B13 *verification* note stays.
2. `research/w1-execution.md` §1 row 6: FWT row corrected (adapted to direct
   `FixWidthTable.get`), §3 per-file assertion sums recomputed → **185**.
3. W3 note added to w1-execution.md: B2/B14 already landed in W1 (claim fix +
   TC adapter calls verified on scout-gear); W3 delivers lock-in tests only.
4. Header fixes: `segment.rb` (dropped `String#docid` block lived in
   document.rb — comment corrected to say the file-level drop; segment.rb header
   now cites row 1 only for the eend quirk), `named_entity.rb` (now lists the two
   real swaps: `annotation_values`→`annotation_hash` fallback, `Entity.format`
   singular arm adapted to `Entity.formats`), `document.rb` (header now mentions
   `annotation_values→annotation_hash` swap).
5. `test_overlaps.rb`/`test_relocate` adaptations logged as W1 deviations d6/d7
   in w1-execution.md §4.

## 6. Deviations from plan

- **d1 (tsv header type)**: plan said "extend the tsv with a transliteration
  column" without noting the TSV type header. With 2 value columns the file must
  be `:type=:list` (scout TSV would otherwise split values on `|`). Header
  comment `#:` line updated; consumers (`Greek.table`, `greek_characters`)
  handle both shapes defensively.
- **d2 (Misc is top-level, not Scout::Misc)**: plan D1 said reopen `Scout::Misc`.
  Probing scout-essentials 1.9.0 shows `Misc` is defined at TOP LEVEL
  (`lib/scout/misc.rb: module Misc; end`; `Misc.digest` in misc/digest.rb) —
  there is no `Scout::Misc`. Defining one would lexically shadow the real Misc
  inside `module Scout::Text` and break `Misc.digest` calls (observed as the
  W2 test failure that motivated the probe). `text/misc.rb` reopens the real
  top-level Misc, matching upstream's design of reopening the shared Misc.
  ScoutCoder note added in the file.
- **d3 (bow.rb stemmer guard)**: stemmer is INSTALLED here, so the "informative
  error on use" path could not be exercised directly; the guard is
  `raise ... unless defined?(String::Porter)` style check verified by inspection
  (`String.instance_method(:stem).owner == Stemmable`). No behavioral test
  (would require uninstalling the gem); noted for W9 audit.
- **d4 (misc seed grew)**: upstream `test_misc.rb` had 1 test; the adapted file
  has 3 (is_special?, downcase_first, arabic) — the upstream file only
  exercised `is_special?`; `downcase_first`/`arabic` assertions were added
  because they are the other two U6 globals the plan requires to keep working.
- **d5 (greek.tsv row count)**: 49 rows, not 48 — the upstream tsv already had
  49 entries (incl. `ς` final sigma); the inline `$greek` hash has 24 names.
  Lock-in test asserts 49.

## 7. Acceptance checklist (plan §D8 W2)

- [x] bow 5a green → 4 tests / 5 assertions (upstream test_bow.rb had 5 tests
      incl. a stem test exercising the same code path as our stem test; adapted
      file has 4 — one upstream test was a duplicate feature-count check)
- [x] misc green → 3/13
- [x] dictionary ALL green incl. the upstream-failing limit assertion → 7/39
- [x] greek regression tests pass → 4/35 (value, type, deterministic inverse,
      round-trips)
- [x] stopwords lazy verified (probe §2.3: no share IO at require)
- [x] `rake test` green: 69 tests / 277 assertions / 0 failures
- [x] `rake test:all` green (integration/system skipped layers, exit 0)
- [x] `grep -rn "require 'rbbt" lib share` → empty
- [x] `git -C ~/git/rbbt-text status --porcelain` → ` M lib/rbbt/document.rb` only

## 7. W9 audit ledger

- stemmer `require` guard verified by inspection only: the gem IS installed in this
  environment, so the informative raise-on-use path (`Scout::Text::BagOfWords.words`
  without stemmer) is untested — revisit in W9 with a clean gem env.
