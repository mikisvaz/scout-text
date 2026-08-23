# Reference report: porting rbbt-text → scout-text (evidence-backed)

Source repo: `~/git/rbbt-text` (rbbt-text 1.6.0, read-only; NOTE: has an uncommitted fix in
`lib/rbbt/document.rb` — `corpus_path.path` → `corpus_path`, `get_corpus` → `corpus` — porters
should read the working tree, not git HEAD; HEAD = `d6fc1d0ee50e7538ad8b294aed6eb24f9ecd1ffa`).
Target repo: `/bulk/mvazque2/git/scout-text` (nearly empty: LICENSE, placeholder README.markdown,
Rakefile, empty `lib/scout-text.rb`, minimal `test/test_helper.rb` from 2016).

## 1. rbbt-text inventory (repo: 105 tracked files; lib/: 43 files / 4302 physical LOC /
3530 non-blank / 3319 non-blank-non-comment; test/: 38 files)

### lib tree
- `lib/rbbt/segment.rb` (200 loc) — `SegID` entity (line 5: `_parts`, `range`, `docid`,
  `offset`, `eend`, `segment_length`, `property :segment`, `property :segid`) and core `Segment`
  module (line 46: `offset`/`eend`/`end`/`range`/`segment_length`/`segid`/`id`/`segment`) with
  class methods `self.sort` (67, overlap-aware), `self.overlaps` (95), `self.clean_sort` (108),
  `self.split(text, segments)` (115; returns plain `Segment`-annotated strings — NO `SegmentSpan`
  class exists anywhere), `self.align(text, parts)` (157), `self.relocate` (169) and
  `self.index(*args)` (190) delegating to `Segment::RangeIndex.index`.
- `lib/rbbt/segment/` — `annotation.rb` (60 loc: `AnnotID` with `:corpus`, `segid`, `type`,
  `property :annotation`, `property :annotid`; and `SegmentAnnotation` with `:type`, `segid`,
  `annotid`, `alias id`, `property :annotation`. It does NOT define `words`, `knowlture`,
  `Segment.sort` or `Segment.overlaps` — `words` exists only in `bow/bow.rb:81` and
  `knowlture` appears nowhere in lib/), `named_entity.rb` (55 loc NamedEntity: entity_type
  falls back to `:type` annotation; report, html, entity), `token.rb` (23 loc Token +
  `Token.tokenize(text, split_at = /\s|(\(|\)|[-."':,])/, start)` — there is NO
  `Token.regexp_split`), `overlaps.rb` (71 loc `SegmentRanges`: pull, push, make_relative,
  range_in, includes?, overlaps?, overlaps, self.collisions; included into Segment and SegID),
  `range_index.rb` (35 loc `Segment::RangeIndex` over `FixWidthTable.get :memory` →
  position-indexed lookup), `transformed.rb` (213 loc: `Transformed.transform`, `with_transform`,
  `replace_segments`, `fix_segment`, `restore` — mutates text while keeping segment offsets
  valid; core NLP utility), `segmented.rb` (13 loc Segmented Annotation: `segments` +
  `split_segments`), `relationship.rb` (7 loc Relationship entity with only `:segments`/`:type`
  — near-duplicate of `lib/rbbt/relationship.rb`), `encoding.rb` (18 loc Segment.bad_chars /
  Segment.ascii), `tsv.rb` (41 loc, ENTIRELY COMMENTED OUT — dead code).
- `lib/rbbt/document.rb` (77 loc) — `DocID` entity (`:corpus`, `corpus_path`, `corpus` index
  cache, `property :to`, `property :document` for both) and `Document` entity (namespace, code,
  type, corpus; `docid` = "namespace:code:type:digest"; `property :to`). Working tree carries the
  uncommitted fix (`corpus_path.path` → `corpus_path`, `get_corpus` → `corpus`; diff saved at
  `research/baseline/rbbt-text-uncommitted.diff`).
- `lib/rbbt/document/annotation.rb` — `Document.define(type, &block)` DSL that wires the same
  property into Document, DocID, SegID and Segment (cross-entity machinery).
- `lib/rbbt/document/corpus.rb` (69 loc) — `Document::Corpus` (TokyoCabinet-backed doc store:
  `Persist.open_tokyocabinet(corpus, false, :single, "BDB")` at :7; SINGLE-NAMESPACE `claim` DSL
  — `Document::Corpus.claim(namespace, &block)` at :58-63 re-initializes `@claims = {}` on every
  call, so only one namespace claim is live at a time; consumed at :46-49 to lazily materialize
  missing docs).
- `lib/rbbt/document/corpus/pubmed.rb` — PubMed corpus (depends on rbbt-sources!).
- `lib/rbbt/ner/` — `NER.rb` (23 loc base class with a single instance method
  `entities(text, protect = false, *args)` dispatching on Array/Segmented; NO class methods, NO
  merge helpers), `token_trieNER.rb` (328 loc, largest: trie index over tokenized text;
  `TokenTrieNER.tokenize`, `index_for_tokens`, `process`, `follow`, `find_fail`, `find`, `merge`,
  `match`; index persisted via `Persist.persist_tsv` at :269), `regexpNER.rb` (104 loc RegExpNER
  over SimpleDSL), `rner.rb` (229 loc, NERFeatures — rule-based NER over SimpleDSL config file),
  `rnorm.rb` + `rnorm/` (Normalizer: cue_index + tokens; requires 'rbbt/sources/entrez' —
  rbbt-sources!), `finder.rb` (Finder over normalizers/regexps), `patterns.rb` (PatternRelExt —
  pattern-based relationship extraction using Transformed), `ngram_prefix_dictionary.rb`
  (RubyInline C extension!), `brat.rb` (Brat standoff format loader; Rbbt.claim brat software),
  `pubtator.rb` (REST via rest-client to NCBI PubTator; rate limiting logic).
  rjb-bound: `abner.rb`, `banner.rb`, `linnaeus.rb`, `oscar3.rb`, `oscar4.rb`,
  `chemical_tagger.rb` (plus `nlp/open_nlp/sentence_splitter.rb`). NOT rjb: `g_norm_plus.rb`
  (111 loc) shells out to java via `CMD.cmd_log("java …GNormPlus.jar…")` at :70 with an
  `Rbbt.claim Rbbt.software.opt.GNormPlus` install recipe; `genia/sentence_splitter.rb` loads a
  native `Geniass.so` extension claimed as software.
- `lib/rbbt/nlp/` — `nlp.rb` (gdep chunking/merging over gdep parses), `spaCy.rb` (195 loc:
  spaCy via RbbtPython/pycall; `SpaCy.segments`, `SpaCySpan`, `chunk_segments`, `dep_graph`,
  `chunk_dep_graph`; requires 'rbbt/network/paths'), `genia/sentence_splitter.rb` (312 loc; NOT
  rjb — `Rbbt.claim Rbbt.software.opt.Geniass` install recipe + native `Geniass.so` extension),
  `open_nlp/sentence_splitter.rb` (rjb + OpenNLP software/model claims).
- `lib/rbbt/bow/` — `misc.rb` (stopwords from share; `$greek` transliteration hash — duplicated
  data vs share/text/greek.tsv!), `bow.rb` (bag-of-words, stemmer gem), `dictionary.rb`.
- `lib/rbbt/text/misc.rb` — `Misc.greek_characters` (TSV from share/text/greek.tsv).
- `lib/rbbt/relationship.rb` — Relationship Annotation module.

### share tree (resources)
`share/wordlists/stopwords`, `share/text/greek.tsv`, `share/rner/config.rb` (51 lines, rule
config for rner), `share/rnorm/cue_default` + `tokens_default` (DSL config files),
`share/patterns/drug_induce_disease`, `share/install/software/*` (11 recipes: ABNER, BANNER,
ChemicalTagger, Gdep, Geniass, GNormPlus, Linnaeus, OSCAR3, OSCAR4, OpenNLP, StanfordParser;
Brat is claimed by URL inside `lib/rbbt/ner/brat.rb`, not installed here).
NOTE: `share/wordlists/` contains ONLY `stopwords`; the `trigger_terms` wordlist referenced by
`lib/rbbt/bow/misc.rb:4` (`Rbbt.share.wordlists.trigger_terms.define_as_url
"http://zope.bioinfo.cnio.es/…"`) is NOT in-tree and that CNIO URL is almost certainly dead.

### bin
`bin/get_ppis.rb` — live requires (3 more are commented out):
  - `rbbt-util` → gem, OK
  - `rbbt/corpus/corpus` → MISSING in lib/ (today's equivalent is `lib/rbbt/document/corpus.rb`)
  - `rbbt/corpus/sources/pubmed` → MISSING in lib/ (closest is `lib/rbbt/document/corpus/pubmed.rb`)
  - `rbbt/sources/pubmed` → missing locally, provided by the rbbt-sources gem
  - `rbbt/ner/token_trieNER` → EXISTS
  - `rbbt/ner/chemical_tagger` → EXISTS (but rjb-bound)
  - commented `rbbt/annotations/relationships/ppi`, `rbbt/ner/annotations`,
    `rbbt/ner/annotations/transformed` → all MISSING
→ stale script pointing at a pre-refactor tree layout: BROKEN, quarantine (do not port as-is).

### Existing documentation
NONE. No README, no doc/ directory, no .md/.rdoc files in rbbt-text (verified by find). The
Phase-2 "audit existing docs" collapses to: gemspec summary text + code comments. `doc_audit`
phase will be thin; record this explicitly so the final report's "hallucinations" section is
evidence-based (nothing to hallucinate against).

### Tests (38 files = 37 `test_*.rb` + `test_helper.rb`; test/unit)
Mirror lib layout. `test_helper.rb` redirects `Persist.cachedir`/`cache_dir` to
`Rbbt.tmp.test.persistence`, tears down Persist connections. Tests for trieNER/rner/rnorm/
transformed/overlaps are pure-ruby (good unit-test seeds). Tests for abner/banner/oscar4/
genia/open_nlp/spaCy/g_norm_plus/linnaeus/chemical_tagger require Java/Python → integration
candidates. No test/data dir.

## 2. Ecosystem mapping (Phase 3 — who implements what)

- rbbt-util 6.0.5 is a SHIM: `Rbbt.require_instead 'scout/...'` redirects to:
  - scout-essentials: Annotation (`scout/annotation`), Resource/Path, Persist, Log, Misc, TmpFile,
    Open, CMD, IndiferentHash, SOPT, Scout module (`pkgdir 'scout'`, `Scout.share` etc.).
  - scout-gear: Entity (`scout/entity`), TSV (`scout/tsv`), Persist engines incl.
    `open_tokyocabinet`, FixWidthTable, KnowledgeBase.
  ⇒ scout-text should depend on scout-essentials (+ scout-gear for Entity/TSV), NOT rbbt-util.
- `RbbtPython` (rbbt-util util/python, pycall) → equivalent `ScoutPython` in **scout-rig**
  (`lib/scout/python/{run,util,paths,script}.rb`).
- `SimpleDSL` (used by RegExpNER, NERFeatures/rner, rnorm tokens) lives ONLY in
  `rbbt-util/lib/rbbt/util/simpleDSL.rb` — NOT ported to any scout gem yet. Needs vendoring in
  scout-text (or depending on rbbt-util just for it — undesirable). Requires 'method_source'
  optionally.
- rbbt-sources (`rbbt/sources/entrez`, `rbbt/sources/pubmed`) — external gem dependency of
  rnorm.rb and document/corpus/pubmed.rb → functionality consumed here, implemented elsewhere.
- `rbbt/network/paths` (required by spaCy.rb) — implemented in rbbt-dm (data mining) gem;
  a Scout equivalent exists in scout-ai (`lib/scout/network/paths.rb`). Dependency, not local.
- Entity semantics: `extend Entity`, `property`, `annotation`, formats — scout-gear Entity.md is
  the reference; Annotation.md in scout-essentials covers annotations.
- Resource claims: `Rbbt.claim` → `Scout.claim`-style via Resource in scout-essentials
  (`Scout.share`, pkgdir). scout-text should define its own resource module with pkgdir
  'scout-text' to hold share/ assets.

## 3. Available runtime environment (Ruby 3.3.1)
Gems installed: scout-essentials 1.9.0, scout-gear 10.12.2, scout-rig 0.2.6, scout-ai 1.2.6,
rbbt-util 6.0.5, rbbt-dm 1.3.1, rbbt-sources 3.4.1, stemmer 1.0.1, pycall 1.5.2, rest-client
2.1.0, RubyInline 3.14.0, method_source 1.1.0, tokyocabinet 1.32.0. rjb NOT installed ⇒ the
seven rjb-bound files (`abner`, `banner`, `linnaeus`, `oscar3`, `oscar4`, `chemical_tagger`,
`nlp/open_nlp/sentence_splitter`) cannot even load here (quarantine/integration).

## 4. Porting tier suggestion (informational, not prescriptive)
- Tier A pure-Ruby core (port first, fully unit-testable): segment.rb, segment/{annotation,
  named_entity, token, overlaps, range_index, transformed, segmented, relationship, encoding},
  document.rb, document/annotation.rb, document/corpus.rb, ner/{NER, token_trieNER, regexpNER,
  rner, rnorm (minus entrez require), finder, patterns}, bow (vendor stopwords/greek data),
  text/misc. Skip segment/tsv.rb (dead).
- Tier B external-process: spaCy (pycall; fixture/integration), open_nlp/genia (rjb).
- Tier C external-service/software: pubtator (REST, needs stub+fixture), brat (software claim),
  oscar*/banner/abner/linnaeus/g_norm_plus/chemical_tagger (Java), ngram_prefix_dictionary
  (RubyInline C), bin/get_ppis.rb (broken requires).
- Data fixes while porting: bow/misc `$greek` hash duplicates share/text/greek.tsv (verify which
  is authoritative); `trigger_terms.define_as_url` points to a CNIO URL that is likely dead.

## 5. scout-essentials successful-audit artifacts to replicate (structure evidence)
`research/` in scout-essentials 1.9.0 contains: implementation-inventory-*.md (with file:line
anchors), behavior-probes.md, doc-audit-findings.md, ecosystem-attribution.md,
synthesis-report.md (module→concept→doc mapping), annotations-data-analysis.md,
design-philosophy-analysis.md. Doc tree: doc/StartHere.md, doc/user/*, doc/developer/*.
Rakefile: Juweler + Rake::TestTask `test/**/test_*.rb`.

## 6. Test-layer mapping per user's advice
- Unit (deterministic, no infra): Segment sort/overlaps/split/index, Transformed, Token, rner,
  rnorm (with injected normalizer tables), regexpNER, token_trieNER (real lexicon from TmpFile),
  NamedEntity, DocID/SegID round-trips with a fake in-memory corpus, bow with vendored stopwords,
  encoding, Document.define wiring with stub block, corpus claims with fake claim block.
- Fixtures: capture spaCy segment output, PubTator response bodies (record/replay), brat .ann
  files (tiny handmade), gdep parse outputs.
- Integration (tagged): spaCy via ScoutPython (python3 env exists: micromamba python3),
  PubTator REST (network), TokyoCabinet corpus.
- Quarantine: rjb-based NERs, RubyInline NER, bin/get_ppis.rb, entrez-dependent rnorm paths —
  each with reason recorded.


## Verification record (2026-08-23)

Verified against live `~/git/rbbt-text` at HEAD `d6fc1d0ee50e7538ad8b294aed6eb24f9ecd1ffa`
(working tree, includes the uncommitted `lib/rbbt/document.rb` change). Full evidence log with
file:line anchors: `research/baseline/spot-check-log.md`; snapshot metrics:
`research/baseline/source-repo-snapshot.md`; diff: `research/baseline/rbbt-text-uncommitted.diff`;
pre-edit copy of this document: `research/baseline/rbbt-text-porting-reference.md.orig`.

| # | Check | Result | Evidence (command → output / file:line) |
|---|---|---|---|
| 1 | `lib/rbbt/segment.rb` exists with `SegID` + `offset`/`range`/`self.sort`/`self.overlaps`/`self.split`/`self.align`/`self.index` | OK (nuance) | `wc -l lib/rbbt/segment.rb` → 200. `SegID` at :5 (`range` :11, `offset` :22); `Segment` at :46 with `self.sort` :67, `self.overlaps` :95, `self.clean_sort` :108, `self.split` :115, `self.align` :157, `self.relocate` :169, `self.index` :190 → `Segment::RangeIndex.index` |
| 2 | `lib/rbbt/segment/tsv.rb` entirely commented out | OK | `wc -l` → 41; `grep -vc '^\s*#'` → 0; file starts `#module Segment` |
| 3 | `transformed.rb` ~200 loc with `Transformed.transform` / `with_transform` | OK (213, not ~200) | `wc -l lib/rbbt/segment/transformed.rb` → 213; `self.transform` :3, `self.with_transform` :13, `replace_segments` :64, `fix_segment` :139, `restore` :156 |
| 4 | `document/corpus.rb` uses `Persist.open_tokyocabinet` + `claims` DSL | OK (single-namespace, not registry) → FIXED | :7 `Persist.open_tokyocabinet(corpus, false, :single, "BDB")`; :58-63 `Document::Corpus.claim` re-sets `@claims = {}` each call (one namespace at a time); consumed :46-49 |
| 5 | `ner/token_trieNER.rb` ~328 loc | OK | `wc -l` → exactly 328; `TokenTrieNER` :7; `Persist.persist_tsv` :269 |
| 6 | `rnorm` requires `rbbt/sources/entrez` | OK | `lib/rbbt/ner/rnorm.rb:5`; entrez lives in rbbt-sources 3.4.1 gem |
| 7 | `spaCy.rb` requires `rbbt/network/paths`, uses RbbtPython | OK | `lib/rbbt/nlp/spaCy.rb:4-5`; `RbbtPython.run` :27; `RbbtPython.iterate` :41/:77; `RbbtPython` is real (non-shim) in rbbt-util 6.0.5 |
| 8 | `bin/get_ppis.rb` requires non-existent files | FIXED (5 missing, not 3) | `grep -n require bin/get_ppis.rb`: missing = `rbbt/corpus/corpus`, `rbbt/corpus/sources/pubmed`, `rbbt/sources/pubmed` (gem-only) + 3 commented missing; exists = `rbbt/ner/token_trieNER`, `rbbt/ner/chemical_tagger` |
| 9 | `$greek` hash in `bow/misc.rb` AND `share/text/greek.tsv` (duplication) | OK | `bow/misc.rb:8 $greek = {` (24 pairs) + :35 `$inverse_greek`; `greek.tsv` 51 lines/49 data rows; also `lib/rbbt/text/misc.rb:2-3` reads the same TSV → triple source of truth |
| 10 | Installed gems list (rjb absent) | OK (+rbbt-sources added) | `gem list`: scout-essentials 1.9.0, scout-gear 10.12.2, scout-rig 0.2.6, scout-ai 1.2.6, rbbt-util 6.0.5, rbbt-dm 1.3.1, rbbt-sources 3.4.1, stemmer 1.0.1, pycall 1.5.2, rest-client 2.1.0, RubyInline 3.14.0, method_source 1.1.0, tokyocabinet 1.32.0; `gem list rjb` → empty |
| 11 | lib/ file + LOC counts, test count, version, docs absence | FIXED | `find lib -type f \| wc -l` → 43; `wc -l` total → 4302 (3530 non-blank, 3319 nbnc); `find test -type f \| wc -l` → 38 (37 tests + helper); `cat VERSION` → `1.6.0`; `git ls-files \| wc -l` → 105 (the "~106" was the whole repo incl. ignored `pkg/`); `find … -iname 'README*' -o -iname '*.md' -o -iname '*.rdoc'` → none |
| 12 | Uncommitted diff matches "corpus_path/get_corpus → corpus" | OK | `git status --porcelain` → ` M lib/rbbt/document.rb`; `git diff` → 3+/3-: `case corpus_path.path`→`case corpus_path` (:19) and 2× `self.get_corpus[…]`→`self.corpus[…]` (:40). Stored verbatim |
| 13 | rjb-bound NER list | FIXED | `grep -rn rjb lib/` → abner, banner, chemical_tagger, linnaeus, oscar3, oscar4, nlp/open_nlp/sentence_splitter ONLY. `g_norm_plus.rb` uses `CMD.cmd_log("java …")` (:70); `genia` loads native `Geniass.so` — neither is rjb |
| 14 | `Segment.split` → `SegmentSpan` pieces | FIXED | `grep -rn SegmentSpan lib/` → none; `Segment.split` (`segment.rb:115-155`) returns `Segment.setup(chunk, offset)` strings |
| 15 | `annotation.rb` defines words/knowlture/Segment.sort/overlaps | FIXED | `annotation.rb` (60 loc) defines only `AnnotID` + `SegmentAnnotation` as described in the corrected bullet; `words` is `bow/bow.rb:81`; `knowlture` is nowhere in lib/ |
| 16 | `Token.regexp_split` | FIXED | no such method; real API is `Token.tokenize(text, split_at, start)` at `token.rb:9` |
| 17 | `NER.rb` has class+instance `entities` and merge helpers | FIXED | `NER.rb` is 23 loc with a single `entities` instance method (:6); no class methods, no merge helpers |
| 18 | `Segmented` / `relationship.rb` semantics | OK (clarified) | `segmented.rb` 13 loc (`segments` + `split_segments`); two different `Relationship` definitions exist (`segment/relationship.rb` 7 loc vs `relationship.rb` 24 loc with `text`/`html`, used by brat) |
| 19 | Tests: 38 files, pure vs integration split, no test/data | OK | `find test -type f \| wc -l` → 38; pure: trieNER/rner/rnorm/transformed/overlaps/document/segment; integration: abner/banner/oscar4/genia/open_nlp/spaCy/g_norm_plus/linnaeus/chemical_tagger + pubtator(REST)+brat(software); no `test/data` dir |
| 20 | Ecosystem mapping (shims, SimpleDSL unported, ScoutPython, scout/network/paths, Scout.claim) | OK (confirmed) | rbbt-util 6.0.5 `annotations.rb`/`entity.rb`/`tsv.rb`/`persist.rb` are shims; `simpleDSL.rb` (92 loc, real code) absent from all scout gems (gem contents greps); `Persist.open_tokyocabinet` at scout-gear `persist/tsv/adapter/tokyocabinet.rb:13`; `ScoutPython` at scout-rig `lib/scout/python.rb`; `scout/network/paths.rb` in scout-ai 1.2.6; `claim` at scout-essentials `resource/produce.rb:6`; `FixWidthTable` in scout-gear `persist/engine/fix_width_table.rb` |

Score: **13 OK (some with nuances recorded), 7 FIXED**. Major corrections: (a) lib/ is 43 files
/ 4302 physical LOC — the doc's "~106 files, ~3538 LOC in lib/" mixed whole-repo file count with
lib-only numbers and reported non-blank-ish LOC; (b) `bin/get_ppis.rb` has 5 missing requires,
not 3; (c) `g_norm_plus.rb` and `genia` are NOT rjb-based (java subprocess / native .so); (d)
several API hallucinations removed (`SegmentSpan`, `Token.regexp_split`, `NER` merge helpers,
`annotation.rb` `words`/`knowlture`); (e) `Document::Corpus.claim` is single-namespace, not a
registry.
