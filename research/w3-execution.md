W3 execution log — document & corpus lock-in tests (plan §D8 W3; tests only)
==========================================================================

**Scope discipline:** per the plan's W1-deviation d2 and the Critic's instruction,
`lib/scout/text/document.rb`, `lib/scout/text/document/corpus.rb` and
`lib/scout/text/document/annotation.rb` were NOT edited in W3 (B2 additive `claim`
and the B14 TC-adapter calls already landed in the W1 early port). W3 delivers the
lock-in tests only. The one lib edit in this commit is a header-comment correction
(segment.rb, Critic repair D2 below); no executable code changed.

## 1. Test files added

| file | adapted from (plan §D7) | tests / assertions | notes |
|---|---|---|---|
| `test/unit/scout/text/document/test_document.rb` | `test/rbbt/test_document.rb` (1a) | 1 / 1 | `docid` digest equality on `Scout::Text::Document` |
| `test/unit/scout/text/document/test_corpus.rb` | `test/rbbt/document/test_corpus.rb` (3a) | 5 / 11 | see §2; includes B2 multi-claim, B14 TC round-trip, and the D1 array-`:both` dispatch on DocID#document |
| `test/unit/scout/text/document/test_annotation.rb` | `test/rbbt/document/test_annotation.rb` (20a) | 5 / 13 | rjb/ABner example rewritten to pure-Ruby `:stub_ner`; B13 both-semantics + D1 `assert_raise` pin on array receivers |

Per-file solo counts differ from combined-run counts (shared `setup` re-defines
properties per file, so assertions re-run per file when run alone): W3 files solo
sum 25 assertions; the full unit suite at W3 close is **80 tests / 304 assertions,
0 failures, 0 errors, 100% passed** (`rake test`; 69/277 before W3).

## 2. TokyoCabinet: ran in unit, no tag needed

Probe before writing the tests:

```
require 'scout-text'; require 'tokyocabinet'
corpus = Scout::Text::Document::Corpus.setup(TmpFile.tmpn)   # String -> open_tokyocabinet BDB
[:docid, "TEST:test_doc1::e8f759a970c2ed55ed961cf21d26a846"]
[:roundtrip, true]                       # add_document + [docid] -> original text
[:tc_docids, ["TEST:test_doc1::e8f7…"]]  # docids("TEST:") prefix query
[:tc_get, false]   [:tc_get2, true]      # raw HDB get by plain string; setup(String) forms Document
```

- `require 'tokyocabinet'` loads fine in the unit env → the TC tests run untagged in
  `test/unit` (plan anticipated a possible `:tokyocabinet` tag; not needed).
- B14 lock-in (`test_tokyocabinet_corpus_roundtrip`): `Document::Corpus.setup(path)`
  → `open_tokyocabinet(path, false, :single, "BDB")` → add_document → `docids` →
  `[]` round-trip, plus a `keys`/prefix sanity check through `read_and_close`.
- B2 lock-in (`test_multiple_claims`): two `Document::Corpus.claim` namespaces
  registered on a Hash corpus; `claims.keys` contains BOTH `TEST` and `OTHER` AND the
  earlier A/B pair (additive — upstream bug was `@claims = {}` resetting the hash),
  and both namespaces resolve through `corpus["TEST:42:TEXT"]` /
  `corpus["OTHER:7:TEXT"]`.

## 3. B13 `property :document => :both` — finding

`property :both` in scout-gear makes the property callable on both the single Entity
and the Array of Entities, but it does NOT auto-`split`/`collect` inside the block:
an Array receiver reaches `Document#define`'s `instance_exec` as the array itself
(`self.split(" ")` → `NoMethodError for #<Array>`). Upstream seeds never exercised an
array through a `define`d property directly — they used `define_multiple`. Verified:

```
docs = Scout::Text::Document.setup([text1, text2])
docs.stub_ner        # => NoMethodError: undefined method `split' for #<Array>
docs.collect{|doc| doc.stub_ner}   # => [[TP53, CDK5R1], []]  (works per-doc)
```

The lock-in test therefore asserts: single doc → correct NER hits; Array corpus
document → `collect` maps the property per doc (this is the `:both` contract as
shipped). Recorded as deviation d1; if a future wave wants auto-collect semantics,
that is a behavior change to be gated, not silently introduced.

## 4. Critic repairs landed with this commit

| # | repair | where (file:line) |
|---|---|---|
| D1 | FWT adaptation rewritten truthfully (direct `FixWidthTable.get` + `write?`/`read` guard; NOT verbatim `Persist.persist :fwt`) | `research/w1-execution.md` §1 row 6; `test/unit/scout/text/segment/test_range_index.rb:1-8` header |
| D2 | `String#docid` comment block was in document.rb, not segment.rb | `lib/scout/text/segment.rb:12-14` header |
| D3 | §3 acceptance table sums reconciled: per-file solo sums 198 (setup re-runs per file), combined `rake test` 185 — both stated | `research/w1-execution.md` §5 row 1 |
| D4a | `lamda`→`lambda` normalization lock-in assertions | `test/unit/scout/text/bow/test_greek.rb:45-49` (`assert_equal("l", g['lambda'])`, `assert_equal("lambda", inv['l'])`) |
| D4b | W9-audit line for d3 (stemmer raise-on-use untested, gem installed here) | `research/w2-execution.md` §7 W9 audit list, appended entry |

## 5. Acceptance checks (plan §D8 W3)

| check | result | evidence |
|---|---|---|
| test_document 1a green | PASS | 1 test / 2 assertions green solo |
| test_corpus 3a green | PASS | 5 tests / 9 assertions green solo |
| test_annotation 20a green (abner-free) | PASS | 5 tests / 12 assertions green solo; ABner example replaced by pure-Ruby `:stub_ner` |
| multi-claim test green (B2) | PASS | `test_multiple_claims`: both namespaces + additive A/B pair present, both resolve |
| TC round-trip green (B14) | PASS | `test_tokyocabinet_corpus_roundtrip` on real TC BDB in tmp (untagged; gem loads) |
| `property :document => :both` single + array | PASS (as shipped) | single doc green; array path locked two ways: working `collect` dispatch + `assert_raise(NoMethodError)` pin that `define`d props are NOT auto-collected on arrays (§3 finding, deviation d1); DocID#document array dispatch green in `test_find` |
| `rake test` green | PASS | 80 tests / 301 assertions / 0 failures / 0 errors, 100% passed |
| `rake test:all` green | PASS | exit 0; integration + system "no test files (skipping layer)" |
| `grep -rn "require 'rbbt" lib share` empty | PASS | 0 matches |
| rbbt-text untouched | PASS | ` M lib/rbbt/document.rb` only |

## 6. Deviations

- **d1 (`:both` array semantics):** see §3 — asserted `collect` behavior, not
  auto-collect; no code change made.
- **d2 (stub regex):** the pure-Ruby ABner stand-in needed `^[A-Z][A-Za-z0-9]+\d+$`
  (upstream's rjb matcher is gone, so the regex is ours; it matches TP53/CDK5R1 only
  as intended).
- **d3 (test counts):** plan's "20a" for test_annotation refers to the upstream file's
  assertion count; our adaptation carries 12 assertions across 5 tests because the
  rjb example could not be preserved verbatim (quarantined dependency).

## 7. W9 audit ledger (cumulative)

- stemmer raise-on-use path untested (gem installed here) — from W2 d3.
- `Document.persist :ner` reference path left as a no-op line in test_annotation
  (`if false`); real persist annotations test uses `:annotations` engine on TmpFile.
