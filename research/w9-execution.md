# W9 execution log — documentation + final audit (plan §D9 + §D8 W9)

Two commits: repairs (`a0bc24a`) then docs + audit (see `git log`).

## 1. Repairs applied first (W8 Critic D1-D5)

- **D1** fixtures relabeled **synthesized**: `test/fixtures/README.md`
  ("synthesized response bodies", "SYNTHESIZED Pubtator response"),
  `test_pubtator.rb` / `test_g_norm_plus.rb` headers, and w8-execution §1
  aligned with §5 ("synthesized from the documented response format (no
  network capture)").
- **D2** patterns stem test now force-and-restores `STEMMER_MISSING`
  (const redefined true → assert `NotImplementedError` → restored). Guard:
  only remove_const when it was missing before (Ruby warns on redefining
  non-nil constants; `send(:remove_const)` on an already-defined constant
  removes it for the rest of the process — hence the `const_defined?`
  bookkeeping). Suite: 7 tests / 22 assertions.
- **D3** pubtator rescue test force-and-restores `REST_AVAILABLE = false`
  (same idiom, `const_defined?` guard on both save and restore). The
  `require_rest!` raise-branch now actually executes. Suite: 3 tests / 14
  assertions.
- **D4** `:network` tests now carry a connectivity probe
  (`TCPSocket.new('www.ncbi.nlm.nih.gov', 443, ...)` rescue → `omit`), so
  TAGS=all green-by-default holds offline; w8 §1 integration counts
  reconciled (the 1 real assertion that ran was genia features, not
  network; network tests now omit without connectivity).
- **D5** w8 §4 Gdep wording fixed.

Suites after repairs: `rake test` 157/565/0/0; both `rake test:all` modes
EXIT=0 (15 omissions under TAGS=all).

## 2. Doc tree (plan §D9)

| file | lines | content |
|---|---|---|
| `README.markdown` | 116 | rewritten from scratch: identity (port of rbbt-text), abstractions, ecosystem relationship, install, quarantine pointer, asset map, testing. No "document classification". |
| `doc/segment.md` | 138 | Segment/SegID/SegmentAnnotation ids, Transformed, RangeIndex, Segmented, Token, encoding, quirks (eend, alias end, `;`) |
| `doc/corpus.md` | 99 | docid format, claims (additive B2), TokyoCabinet, Document.define DSL, `:both`/`:multiple` (incl. array no-auto-collect), pubmed adapter |
| `doc/ner.md` | 172 | NER family + quarantine appendix with revival chains |
| `doc/nlp.md` | 78 | gdep/genia/spaCy, PY_BRIDGE_MISSING, fakes vs `:python`, vendored dijkstra, config guard |
| `doc/bow.md` | 88 | BagOfWords, TF-IDF/KL (B6), greek single-table (U1) with the e/o first-wins caveat, lazy stopwords, U6 globals |
| `doc/assets.md` | 54 | 9 assets, loaders, bracket-path rule, install-helper compatibility |
| `doc/testing.md` | 82 | 3 layers, 7 tags + probes, fixture provenance policy, seed mapping |
| `CHANGELOG.md` | 112 | all B-fixes with locking tests, U1-U7 deltas, B13 as-found, preserved quirks, quarantine |

All claims written from the ported code/tests or the research inventories;
no invented APIs.

## 3. Final audit

| check | result |
|---|---|
| non-comment `rbbt` refs in lib/share | **5**, all sanctioned: entrez.rb:19 + pubmed.rb:29 rescues, plus 3 informative error/log strings naming `rbbt-sources` (rnorm.rb:67,72; pubmed.rb:31) |
| `research/doc_audit/` | **removed** (single file phase2-gemspec-comments-audit.md; other research docs kept) |
| `.orig` cleanup | `paths.rb.orig`, `w0-execution.md.orig` deleted (stale patch backups) |
| gemspec deps | scout-essentials/scout-gear/tokyocabinet/stemmer/rest-client runtime; NO rbbt-util, NO json; optional NOT listed (scout-rig, rbbt-sources) — verified in Rakefile Jeweler block |
| **`gem build`** | **WORKS** (this session, unlike W0 where bwrap blocked it): added missing `gem.authors`; `rake gemspec` → valid; `gem build` → `scout-text-0.1.0.gem`. Unpacked: lib+share+README+VERSION+LICENSE, **quarantine/research NOT shipped**. Installed-gem share probe: `Scout::Text.share.text['greek.tsv'].find` → gem's own `share/text/greek.tsv` (unpacked tree with libs on path). `*.gem`/gemspec gitignored. |
| coverage-matrix → doc crosscheck | target-doc column names 7 docs (segment/bow/corpus/ner/nlp/assets/testing = 72 rows); all 7 exist. |
| rbbt-text | ` M lib/rbbt/document.rb` only, all session long |
| final `rake test` | **157 tests / 565 assertions / 0 failures / 0 errors** |
| final `rake test:all` | TAGS= EXIT=0; TAGS=all EXIT=0 (integration 18 tests / 4 assertions / 15 omissions; system skips) |

## 4. Deviations / notes

- `gem.authors` was missing from the Juweler block (gem build failed with
  "authors may not be empty"); added 'Miguel Vazquez' to match upstream
  rbbt-text authorship convention.
- The 3 non-require `rbbt` strings are deliberate: they tell the user which
  optional gem enables the feature. Kept.
- `gem install` into a scratch dir fails on resolving `rest-client` from
  rubygems in the sandbox (network-restricted gem fetch); the unpack-probe
  substitutes for a true install test. Full install verification remains a
  release-time task outside this sandbox.
- Coverage matrix does not name README/CHANGELOG; those are extra, per plan
  D9 ("README rewrite" row).

## Phase-6 repair round (final doc audit NEEDS_WORK)

Every fix below was verified against the actual code BEFORE editing the doc.

| defect | files changed | evidence from code |
|---|---|---|
| D1 fixtures labeled "recorded" + stale planned-contents block | test/fixtures/README.md | `test/fixtures/pubtator/sample.txt`, `gnormplus/sample_output.tab` were authored in W8 from the documented formats (w8-execution deviation 2/3); README now says SYNTHESIZED, no network capture; planned-contents boilerplate deleted (doc/testing.md is the provenance authority) |
| D2 wrong constant paths | README.markdown:87-88, doc/assets.md:10-11, doc/bow.md:28+dictionary refs | `lib/scout/text/ner/rnorm/tokens.rb:25 class Tokenizer` (inside `module Scout; module Text`), `cue_index.rb:20 class CueIndex`, `bow/dictionary.rb:21/34/141 class Dictionary / Dictionary::TF_IDF / Dictionary::KL` |
| D3a Token default regex | doc/segment.md | `lib/scout/text/segment/token.rb:18 def self.tokenize(text, split_at = /\s|(\(\)|[-."':,])/, start = 0)` quoted verbatim |
| D3b Segment.sort default | doc/segment.md | `lib/scout/text/segment.rb:99 def self.sort(segments, inline = true)` |
| D3c make_absolute / collisions | doc/segment.md | `grep make_absolute lib/scout/text/segment/*.rb` -> only `make_relative` exists; `overlaps.rb:68 def self.collisions(main, secondary)` is module-level |
| D3d Transformed signatures | doc/segment.md | `transformed.rb:18 def self.transform(text, segments, replacement = nil, &block)`; `with_transform(text, replace_segments, replacement = nil)` |
| D3e skip_segments semantics | doc/segment.md | `segment.rb:142 def self.split(text, segments, skip_segments = false)`, `:165 if not skip_segments` -> emits matched segments as chunks; doc now says flag controls chunk emission, not overlap dropping |
| D3f alias end eend | doc/segment.md | live probe: `s.end == s.eend` -> true (end IS callable via receiver); locked in test_segment.rb |
| D4 ner.md invented APIs | doc/ner.md | brat parser `case id[0] when "T"/"#"/"R"` only (lib/scout/text/ner/brat.rb:20-27) -> A/E claim removed; `token_trieNER.rb:263 def initialize(type = nil, file = nil, options)` -> lexicon is positional, `:lexicon` removed; `Misc.regex2ignore_case` sentence removed (grep: no such method anywhere in lib) |
| D5 dictionary header + arabic | lib/scout/text/bow/dictionary.rb, doc/bow.md | header rewritten to nested `Scout::Text::Dictionary::*`; `bow/misc.rb:118-124 def arabic` returns 1 for `/^I$/`, etc. (roman->arabic), doc fixed |
| D6 Persist::TSVAdapter | doc/corpus.md | `lib/scout/text/document/corpus.rb:29 corpus.extend TSVAdapter` (top-level module); header comment in that file already documents the swap |
| D7 README segid example | README.markdown:62 | live probe: `Document.setup('abc','TEST','test_doc1').docid` = `TEST:test_doc1::900150983cd24fb0d6963f7d28e17f72`, segment segid = that + `:1..2`; test_segment.rb:17 asserts `docid:offset..eend`; README example uses the real digest + `0..14` |

Re-verification after repairs: `rake test` 157 tests / 565 assertions /
0 failures / 0 errors; `rake test:all` EXIT=0 with TAGS= and TAGS=all;
`gem build` (via `rake gemspec && gem build scout-text.gemspec`) succeeds;
`grep -rn 'rbbt' lib share` still only the 2 sanctioned rescues + provenance
comments; rbbt-text still ` M lib/rbbt/document.rb` only.
