# Synthesis report — rbbt-text → scout-text port

Scope: `research/synthesis-report.md` (this file) synthesizes the whole
engagement: the Phase 1-4 audit of rbbt-text 1.6.0, the nine-wave port into
`Scout::Text`, and the documentation + audit rounds. Every claim below cites
its evidence — a source file:line, a test, or a research doc. Companion
artifacts: `research/porting-plan.md` (canonical plan + §7 adopted
decisions), `research/inventory-index.md` (file inventory + Phase 2-4
summary), `research/w0-execution.md` … `research/w9-execution.md` (per-wave
logs), `research/baseline/`, `research/raw/`.

## Executive summary

- **What was done.** (1) A four-phase audit of the rbbt-text 1.6.0 doc
  surface: inventory (102 files), gemspec/comment claim audit, ecosystem
  attribution of 44 dependency symbols, and a 40-concept coverage matrix.
  (2) A nine-wave port into scout-text (W0 scaffolding → W1 segment core →
  W2 bow/greek → W3 corpus lock-ins → W4 NER core → W5 rnorm/entrez seam →
  W6 nlp → W7 patterns/rner → W8 external integrations) executed against
  `research/porting-plan.md`, each wave reviewed by a Critic with repair
  rounds folded into the next wave. (3) The documentation tree (README +
  `doc/` × 7 + CHANGELOG), a Phase-6 accuracy repair round, and a final
  10-criterion audit that returned all-MET.
- **Scale.** lib: 43 files → **34 ported**, **8 quarantined** (rjb/dead-URL
  Java NERs, open_nlp, dead `segment/relationship.rb`), **1 dropped**
  (`segment/tsv.rb`, entirely commented out). share: 17 assets → **9
  ported** / **8 quarantined install scripts**; `bin/get_ppis.rb`
  quarantined. Tests: **157 tests / 565 assertions**, 0 failures, 0 errors
  (unit), `rake test:all` EXIT=0 in both tag modes. Support: **2 vendored
  files** (`support/simple_dsl.rb`, 92 loc from rbbt-util;
  `support/paths.rb`, dijkstra from the rbbt-dm/scout-ai shape). Upstream
  bugs: **B1-B16 addressed** (B1-B6, B8-B12, B14, B15 fixed with locking
  tests; B7/B16 quarantine-recorded only; B13 verified as-found and locked).
  Docs: 9 files, ~939 lines, all claims code-traceable.
- **Commit range.** `fddf436` (W0) … `0c6ded0` (Phase-6 repairs); 15 commits on top of
  the pre-existing initial scaffold (see appendix). The upstream repo `~/git/rbbt-text` was never
  modified — its only worktree change, ` M lib/rbbt/document.rb`, predates
  the engagement and is the fix we ported *from* (W1, d2).

## 1. Major hallucinations discovered and corrected

Honest framing: hallucination-class defects were found on **both sides** — in
rbbt-text's own shipped doc surface (Phase 2), and in the docs *we* wrote
during the port (Phase 6). Both classes were caught by the same discipline:
verify every claim against the code.

**A. In rbbt-text's documentation (Phase 2 audit,
`research/inventory-index.md` §Phase 2-4, 31 claims: 16 accurate / 7 partial
/ 5 outdated / 2 ambiguous / 1 unsupported):**

1. **"Document classification"** advertised in the gemspec description — no
   code in `lib/` implements it. Unsupported claim. scout-text's README
   carries no such claim (`README.markdown`, rewritten in W9).
2. **Wrong homepage** — the gemspec `homepage` points at the rbbt-util repo,
   not rbbt-text. Replaced in our Juweler block (`Rakefile:9-15`).
3. **`bow.rb` header: stopwords live in `rbbt/util/misc`** — they are defined
   in `bow/misc.rb:6` (upstream) / `lib/scout/text/bow/misc.rb` (port).
4. **"Less than 2 characters" filter claim** vs the actual
   `word.length > 2` test in `bow.rb` (port header corrected in W2).
5. **4 comment hallucinations + 2 phantom feature flags** in lib/ comments
   (details in the Phase-2 audit doc; the audit directory was removed after
   W9 per instruction — findings survive in `inventory-index.md:117-124` and
   the doc rewrites).

**B. In scout-text's own docs, produced by the port and caught by the Phase-6
audit (full defect→fix→evidence table: `research/w9-execution.md`
§"Phase-6 repair round"):**

1. `Scout::Text::Rnorm::Tokenizer` / `::CueIndex` — wrong constant paths
   (real: `Scout::Text::Tokenizer`, tokens.rb:25; `::CueIndex`,
   cue_index.rb:20).
2. `Scout::Text::TF_IDF` / `::KL` — real nesting is
   `Scout::Text::Dictionary::TF_IDF` / `::KL` (dictionary.rb:21/34/141).
3. `make_absolute` on SegmentRanges — method does not exist; only
   `make_relative` does.
4. brat "attribute (A)/event (E)" parsing — the parser handles `T`/`#`/`R`
   only (brat.rb:20-27).
5. `TokenTrieNER` `:lexicon` option — the lexicon is the positional `file`
   argument (token_trieNER.rb:263).
6. `Misc.regex2ignore_case`-style flags — no such method exists in lib/.
7. `Persist::TSVAdapter` — the code extends top-level `TSVAdapter`
   (document/corpus.rb:29).
8. Fixtures labeled "recorded" — they are **synthesized** from the documented
   response formats, no network capture (fixtures/README.md, D1).
9. `Segment.sort(..., inline = false)` — the real default is `inline = true`
   (segment.rb:99).
10. `Transformed.transform(segment, …)` / `with_transform(*segments, …)` —
    real signatures are `transform(text, segments, replacement = nil,
    &block)` and `with_transform(text, replace_segments, replacement = nil)`
    (transformed.rb:18+).

Class lesson recorded for future work: doc drift concentrated where we wrote
prose *from memory of adjacent code* rather than re-opening the file —
constant nesting and option lists being the top offenders.

## 2. Major omissions discovered and documented

`research/coverage-matrix.md` audited 40 implementation concepts and found
only **7/40 documented** in rbbt-text itself, and just 4 of those fully
accurate — **33 concepts genuinely undocumented**, including every central
abstraction: SegID/Segment entity protocol (segment.rb:5-75), sort/split/
align/relocate semantics, the corpus/claims model (document/corpus.rb),
TokenTrieNER trie + persistence, RegExpNER DSL, the greek/stopwords data
model, Transformed offset-preserving mutation, RangeIndex, quarantine
rationale, and the test-tag architecture. Each matrix row was mapped to a
target doc; the W9 doc tree satisfies all of them — verified by the
coverage-matrix → doc crosscheck (`research/w9-execution.md`: all 72 matrix
rows across both tables resolve to the 7 delivered doc files; grep counts:
segment 19, ner 15, nlp 9, bow 8, corpus 8, assets 5, testing 4).

## 3. Important concepts that remain undocumented, with reasons

- **Vendored dead code**: `Paths.weighted_dijkstra` /
  `random_weighted_dijkstra` (support/paths.rb:90/134) are unused by this
  port and reference the `fc` gem's `PriorityQueue`; documented only as an
  in-file NOTE (D4 repair, W0 repairs round), not in doc/nlp.md — they are
  upstream-fidelity baggage, not scout-text API.
- **Quarantined internals** (rjb bridges, install scripts, `bin/get_ppis.rb`)
  are documented at pointer level (`doc/ner.md` appendix +
  `quarantine/README.md`) but their internals are not re-documented: the code
  cannot run here (rjb absent, dead URLs) and revival is a separate task.
- **Tag-only behaviors** (gdep chunk semantics, Geniass splitting, CRFPP
  tagging, GNormPlus end-to-end, spaCy real parsing) are described
  conceptually in `doc/nlp.md`/`doc/ner.md` with their tag + availability
  probe, but *outputs* are not documented because no run could be observed in
  this environment (see §6).
- **Genuinely internal details** kept out of user docs on purpose:
  `FixWidthTable` binary layout details (only the API seam is documented),
  SimpleDSL's eval/`method_missing` internals (documented as vendored
  verbatim + golden-config tests instead), and the `AnnotID` string encoding.

## 4. Functionality previously attributed to rbbt-text but implemented elsewhere

From `research/ecosystem-attribution.md` (44 dependency symbols):
`Entity`/`Annotation`/`property` machinery — **scout-gear** (not rbbt-util);
`Persist`, `Path`/`Resource`, `TSV`, `CMD`, `Log`, `IndiferentHash`,
`TmpFile`, `Open`, `Misc` (most) — **scout-essentials**; `RbbtPython` →
**scout-rig `ScoutPython`** (optional, D3c); entrez/PubMed clients —
**rbbt-sources** (optional adapters, U2); `Paths.dijkstra` — rbbt-dm /
scout-ai shape, **vendored** (U3); `SimpleDSL` and `LocalPersist` —
**rbbt-util-only**, the former vendored verbatim (D3), the latter deleted
with its call sites (B1); `rjb`, `Misc.is_filename?`, and the
`obj2digest`-style shims were **unavailable** in the scout family — worked
around (B11, plain-Ruby helpers; `Misc.digest`).

## 5. Significant inconsistencies corrected

1. **Three inconsistent greek sources** (literal 24-entry hash,
  `share/text/greek.tsv`, `Misc.greek_characters`) unified into one table
  (U1); the eta/epsilon + omicron/omega inverse collisions made explicit
  first-name-wins, with the upstream delta documented in CHANGELOG.
2. **`segment/relationship.rb` vs `relationship.rb`** duplication (B9) — the
  dead Entity variant quarantined, the live Annotation one ported.
3. **Gemspec vs reality**: `json` listed but unused; runtime deps that are
  actually optional; wrong homepage (see §1A). scout-text's gemspec
  (Rakefile:25-30) lists only scout-essentials, scout-gear, tokyocabinet,
  stemmer, rest-client; `gem build` passes.
4. **Comment-vs-code drift**: bow stopwords location and `>2` filter
   (§1A.3-4); `nlp.rb` claiming a `:Chunks`-named cache it never used (B1
   repair notes); spaCy `targetconfig` NameError (B4).
5. **Our own ledger drift** (W1-W9 Critic rounds, ~28 findings): the
   recurring class was *claims outrunning artifacts* — a log row asserting a
   fix was applied verbatim when it was adapted (W1 FWT), a header asserting
   a dropped block lived in file X when it lived in Y, per-file assertion
   sums disagreeing with the suite total because setup re-runs per file, and
   fixture-provenance wording ("recorded") drifting from reality
   ("synthesized"). Every round ended with evidence-quoting reconciliation;
   the Phase-6 table is the template.

## 6. Areas where the implementation is ambiguous / documentation uncertain

- **Untestable paths**: rjb-based NERs (quarantined), Gdep/Geniass source
  compiles, CRFPP (installed but the BC2 model is unshipped), GNormPlus
  end-to-end, spaCy real parsing (`No module named 'spacy'`). Acceptance for
  these rests on load tests + fixture-replay units + availability probes
  (tagged tests omit cleanly; `rake test:all` EXIT=0).
- **B13 `:both` array semantics**: `:both` makes a property callable on an
  Array receiver, but the block's `self` is the Array — no auto-collect. We
  verified and *locked the as-found behavior* (W3 d1, pinned by
  `assert_raise`); whether auto-collect is wanted is a **user decision**.
- **Synthesized fixtures** (`test/fixtures/pubtator/sample.txt`,
  `gnormplus/sample_output.tab`) are format-plausible but were never compared
  against live captures; real captures are release-time work.
- **Installed-gem share resolution** was verified by unpacking the built gem
  and resolving `share/text/greek.tsv` inside the unpacked tree
  (`research/w9-execution.md`); a true `gem install` could not resolve
  rest-client from rubygems in the sandbox.
- **`fc` gem undeclared**: vendored dijkstra's unweighted path works without
  it (rescue-wrapped require), but `weighted_*` variants need `fc` and it is
  not a gemspec dependency — deliberate, since spaCy only needs the
  unweighted path.
- **Deterministic-but-unobserved greek delta**: `$inverse_greek["e"]/["o"]`
  differ from upstream (U1 first-wins); scores through `tokens_default` are
  locked by tests, but downstream users of the global may notice.

## 7. Decisions adopted autonomously pending user review

All seven adopted during the run (plan §7); each is localized and
independently reversible:

- **U1 — extend greek.tsv + derive all three maps.** Rollback: restore the
  literal 24-entry hash + separate tsv; tests to revert are in
  `test/unit/scout/text/bow/test_greek.rb`.
- **U2 — optional entrez/pubmed adapters.** Rollback: quarantine the two
  adapter files; core stays rbbt-free either way.
- **U3 — vendor dijkstra as `Scout::Text::Paths`.** Rollback: drop the file
  and depend on scout-ai (only spaCy uses it).
- **U4 — port g_norm_plus behind `:gnormplus`.** Rollback: move the file +
  install script into `quarantine/` with the other Java tools.
- **U5 — top-level `quarantine/` mirroring paths.** Rollback: fold reasons
  into research/ and delete the directory (gitignored from the gemspec either
  way).
- **U6 — keep `String#is_special?` etc. + `$greek`/`$stopwords` as lazy
  compat globals.** Rollback: full `Scout::Text::Wordlists`/`Greek` refactor
  (touches the shipped `tokens_default` config).
- **U7 — version 0.1.0.** Rollback: bump VERSION to a 1.6.0-parity scheme.

## 8. Quarantine inventory + revival chains

Canonical list: **`quarantine/README.md`** (reason per file + revival chain,
pointing at `research/inventory-ner.md` / `inventory-nlp.md` for the exact
chains). Counts: **8 lib files** (abner, banner, chemical_tagger, linnaeus,
oscar3, oscar4, open_nlp/sentence_splitter, dead segment/relationship) ·
**`bin/get_ppis.rb`** · **8 install scripts** (ABNER, BANNER,
ChemicalTagger, Linnaeus, OSCAR3, OSCAR4, OpenNLP, StanfordParser) · **1
drop** (`segment/tsv.rb`, reason recorded in `doc/ner.md` appendix). Upstream
tests are copied beside their libs so a revival has seeds.

## 9. Remaining release-time work

1. Real `gem install` of the built gem + a from-install require probe
   (sandbox could not resolve rest-client from rubygems).
2. Tagged-environment runs where the software exists: gdep, geniass, CRFPP
   (+BC2 model, unshipped), GNormPlus install, spacy model.
3. Replace synthesized pubtator/gnormplus fixtures with real captures.
4. User gate on **U1-U7** and the **B13 `:both` array semantics** decision.
5. Optional: friendlier `omit` for connectivity-gated `:network` tests in
   CI; declaring `fc` if `weighted_dijkstra` ever ships.

## Appendix — final repository state (recorded at report time)

- `git log --oneline` (16 commits incl. the initial scaffold c968446 and
  this report): c968446 initial · fddf436 W0 · d16f3dc W0 docs · 0758424 W0
  repairs · 4d931fc W1 · 9303b61 W2 · 1b70635 W3 · 3197e81 W4 · f8a087c W5
  · 1d81078 W6 · c1bffb6 W7 · 6334472 W8 · a0bc24a W9 repairs · 277a13e W9
  docs+audit · 0c6ded0 Phase-6 repairs · (this commit) synthesis report.
  Port work = 14 commits on top of the initial scaffold.
- `git status`: clean worktree.
- `rake test`: **157 tests, 565 assertions, 0 failures, 0 errors** (100%).
- `rake test:all`: TAGS= **EXIT=0**; TAGS=all **EXIT=0** (integration 18
  tests / 4 assertions / 15 omissions; system empty-skips).
- `rake gemspec && gem build scout-text.gemspec`: **Successfully built
  RubyGem scout-text 0.1.0** (artifact not committed; gemspec/*.gem
  gitignored).
- `research/doc_audit/`: **absent** (removed in W9; findings preserved in
  `inventory-index.md` §Phase 2-4).
- rbbt-text: ` M lib/rbbt/document.rb` only (pre-existing, ported from).
