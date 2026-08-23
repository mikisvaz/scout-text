# Porting plan — rbbt-text → scout-text

Step 4 of the master porting strategy. Companion documents (canonical evidence):
`research/inventory-index.md` (master index, file tiers, test inventory),
`research/inventory-{segment-core,document-corpus,ner,nlp,bow-misc,assets-bins-build}.md`,
`research/ecosystem-attribution.md`, `research/coverage-matrix.md`,
`research/baseline/rbbt-text-uncommitted.diff`. Source snapshot at `research/raw/`
(working tree of `~/git/rbbt-text` @ `d6fc1d0` + the uncommitted `document.rb` fix).

This file is written to be sufficient, together with `inventory-index.md`, for a Worker
to start wave 1 without re-deriving decisions.

---

## 1. Goal

Port the text functionality of `rbbt-text` 1.6.0 (43 lib files, 17 share assets, 38 test
files) into `scout-text` as a Scout-family gem: `Scout::Text` namespace, scout-essentials +
scout-gear (never rbbt-util) as the runtime foundation, layered deterministic tests,
quarantine for legacy/broken parts with recorded reasons, and latent upstream bugs fixed
with regression tests.

## 2. Constraints & conventions

- **No rbbt-util runtime dependency.** Only two optional adapters (`corpus/pubmed.rb`,
  `rnorm` entrez seam) may reference `rbbt-sources`, each inside `rescue LoadError`.
- Source is READ-ONLY; port from `research/raw/` (working tree, incl. the `document.rb` fix).
- Tier A files get real unit tests adapted from the 18 green seed tests; tier B/C get
  tagged integration tests or quarantine. Nothing untested ships.
- Quarantine = moved out of `lib/`, not shipped, with reason recorded (see D5).
- Keep rbbt-text structure recognizable: same module names (now nested), same file layout,
  minimal diffs. Fix only what is on the bug list (§6) or required by the scout swap.
- Preserve deliberate quirks: `SegID#eend` uses the id-string length; `Segment#id` ==
  segid vs `SegmentAnnotation#id` == annotid; `alias end eend` (needed by `relocate`).
- Every ported file keeps a `ScoutCoder:` note where a scout-equivalent detail had to be
  figured out (per repo convention).

## 3. Design decisions

### D1. Namespace, layout, resource module
**Decision: `Scout::Text` namespace; `lib/scout/text*/…` paths; own Resource module with
`pkgdir 'scout-text'`; explicit per-file requires mirroring rbbt-text; single entry point
`lib/scout-text.rb` → `lib/scout/text.rb`.**

- All rbbt-text top-level modules (`SegID`, `Segment`, `DocID`, `Document`, `NER`,
  `TokenTrieNER`, `NamedEntity`, `Relationship`, …) become `Scout::Text::*`. Because Ruby
  resolves constants lexically, bodies that reference `Segment`, `DocID`, … keep working
  unchanged inside `module Scout::Text` — the nesting is nearly free.
- Exceptions that stay global, on purpose (faithfulness, and the shipped DSL config depends
  on them): `String#is_special?/#downcase_first/#arabic` (bow/misc), `$stopwords`,
  `$greek`, `$inverse_greek` (kept as memoized compat accessors, see D6/Greek).
  `Misc.greek_characters` reopens **`Scout::Misc`** (scout-essentials), matching the
  original design of reopening the shared `Misc`. Flagged as user question U6.
- `lib/scout/text.rb` defines the resource and loads subsystems in dependency order;
  each file still requires its own deps explicitly (rbbt-text style):
  ```ruby
  # lib/scout-text.rb
  require 'scout-essentials'
  require 'scout-gear'
  require 'scout/text'

  # lib/scout/text.rb
  module Scout
    module Text
      extend Resource
      self.pkgdir = 'scout-text'
    end
  end
  require 'scout/text/segment'
  require 'scout/text/document'
  require 'scout/text/bow/misc'      # loads stopwords/greek lazily (D6)
  require 'scout/text/bow/bow'
  require 'scout/text/bow/dictionary'
  require 'scout/text/text/misc'
  require 'scout/text/relationship'
  require 'scout/text/ner/NER'
  require 'scout/text/ner/token_trieNER'
  require 'scout/text/ner/ngram_prefix_dictionary'
  require 'scout/text/ner/rnorm'
  require 'scout/text/ner/finder'
  require 'scout/text/ner/brat'
  # tier-B files whose external deps are rescue-wrapped:
  require 'scout/text/nlp/nlp'
  require 'scout/text/nlp/genia/sentence_splitter'
  require 'scout/text/nlp/spacy'
  require 'scout/text/ner/rner'
  require 'scout/text/ner/patterns'
  require 'scout/text/ner/g_norm_plus'
  require 'scout/text/ner/pubtator'
  require 'scout/text/document/corpus/pubmed'   # optional adapter (D4)
  ```
- Resource usage in ported code: `Rbbt.share.X` → `Scout::Text.share.X`,
  `Rbbt.claim`/`Rbbt.software` → `Scout::Text.claim`/`Scout::Text.software`,
  `Rbbt.datadir` → `Scout.data`. **Bracket rule for file assets**:
  `Scout::Text.share.text["greek.tsv"]`, `…share.rnorm["tokens_default"]`,
  `…share.rner["config.rb"]` — never dotted `.greek.tsv` (directory-chain trap,
  ecosystem §7).
- **W0 verification (mandatory):** probe how scout-essentials locates its own shipped
  share assets (`gem contents scout-essentials | grep share`; read
  `scout-essentials/lib/scout/resource/scout.rb`). If repo-root `share/` is not on the
  pkgdir path maps, place assets under `lib/share/` instead. Acceptance probe:
  `Scout::Text.share.text["greek.tsv"].find` returns an existing file both from the
  repo checkout (with `lib` on `$LOAD_PATH`) and — best effort, recorded — from an
  installed gem.

### D2. Mapping table (all 43 lib files + bin + share + build)

Actions: **port** (rename/namespace only) · **port-with-fixes** (listed fixes, §6) ·
**quarantine** (moved to `quarantine/`, reason recorded) · **drop** (not copied anywhere;
reason recorded here).

| # | rbbt-text source | tier | target | action | notes |
|---|---|---|---|---|---|
| 1 | `lib/rbbt/segment.rb` | A | `lib/scout/text/segment.rb` | port-with-fixes | requires → scout; keep `alias end eend`; keep `SegID#eend` quirk (document); drop commented `String#docid` block |
| 2 | `lib/rbbt/segment/annotation.rb` | A | `lib/scout/text/segment/annotation.rb` | port-with-fixes | `Misc.obj2digest` → `Misc.digest` (unavailable in scout) |
| 3 | `lib/rbbt/segment/named_entity.rb` | A | `lib/scout/text/segment/named_entity.rb` | port | `entity` degrades to raw code when no format registered (documented) |
| 4 | `lib/rbbt/segment/token.rb` | A | `lib/scout/text/segment/token.rb` | port | keep default split regex (`;` rides along); add dedicated tokenize unit test |
| 5 | `lib/rbbt/segment/overlaps.rb` | A | `lib/scout/text/segment/overlaps.rb` | port | mixed into Segment + SegID as in source |
| 6 | `lib/rbbt/segment/range_index.rb` | A | `lib/scout/text/segment/range_index.rb` | port-with-fixes | adapt to scout-gear FWT (`Persist.open_fwt`/`FixWidthTable.new`, `add_range`); verify `FixWidthTable.get :memory` equivalent; see §6-B12 |
| 7 | `lib/rbbt/segment/transformed.rb` | A | `lib/scout/text/segment/transformed.rb` | port | drop dead commented `self.sort` (186-211), record |
| 8 | `lib/rbbt/segment/segmented.rb` | A | `lib/scout/text/segment/segmented.rb` | port | — |
| 9 | `lib/rbbt/segment/relationship.rb` | A(dead) | `quarantine/lib/rbbt/segment/relationship.rb` | quarantine | dead (zero requires), collides with #39; see §6-B9 |
| 10 | `lib/rbbt/segment/encoding.rb` | A | `lib/scout/text/segment/encoding.rb` | port | — |
| 11 | `lib/rbbt/segment/tsv.rb` | A(dead) | — | drop | entirely commented out; scout-gear `Persist::TSV` covers serialization; reason recorded here |
| 12 | `lib/rbbt/document.rb` | A | `lib/scout/text/document.rb` | port | port WORKING TREE (uncommitted fix included); drop dead commented block |
| 13 | `lib/rbbt/document/annotation.rb` | A | `lib/scout/text/document/annotation.rb` | port-with-fixes | verify scout-gear `property :x => :both/:multiple` semantics (probe in W3); see §6-B13 |
| 14 | `lib/rbbt/document/corpus.rb` | A | `lib/scout/text/document/corpus.rb` | port-with-fixes | additive `claim` (§6-B2); verify scout-gear TC adapter (`read_and_close`/`write_and_close`/`prefix`, else `with_read`/`with_write`); see §6-B14 |
| 15 | `lib/rbbt/document/corpus/pubmed.rb` | C | `lib/scout/text/document/corpus/pubmed.rb` | port-with-fixes | optional adapter: `require 'rbbt/sources/pubmed'` inside `rescue LoadError`, registers PMID claim only when present; tests tagged `:network` (D4) |
| 16 | `lib/rbbt/ner/NER.rb` | A | `lib/scout/text/ner/NER.rb` | port | keep original filename `NER.rb` (defines `Scout::Text::NER`) |
| 17 | `lib/rbbt/ner/abner.rb` | C | `quarantine/lib/rbbt/ner/abner.rb` | quarantine | rjb absent; 2010-era jar URL |
| 18 | `lib/rbbt/ner/banner.rb` | C | `quarantine/lib/rbbt/ner/banner.rb` | quarantine | rjb; javac build; sourceforge 0.2 |
| 19 | `lib/rbbt/ner/brat.rb` | A | `lib/scout/text/ner/brat.rb` | port-with-fixes | drop dead `Rbbt.claim Rbbt.software.opt.Brat` (install never used); parser gets real assertions (fixture .ann) — upstream test had 0 |
| 20 | `lib/rbbt/ner/chemical_tagger.rb` | C | `quarantine/…/chemical_tagger.rb` | quarantine | rjb; installs compile Java helper into jar |
| 21 | `lib/rbbt/ner/finder.rb` | A | `lib/scout/text/ner/finder.rb` | port | unit tests get local fixture lexicons; ensembl variant moves to `:network` integration test |
| 22 | `lib/rbbt/ner/g_norm_plus.rb` | B | `lib/scout/text/ner/g_norm_plus.rb` | port-with-fixes | claim → `Scout::Text.software.opt.GNormPlus`; install script re-validated for scout `Resource.install` helper set; tests tagged `:gnormplus` (user gate U4) |
| 23 | `lib/rbbt/ner/linnaeus.rb` | C | `quarantine/…/linnaeus.rb` | quarantine | rjb; entity pack |
| 24 | `lib/rbbt/ner/ngram_prefix_dictionary.rb` | A* | `lib/scout/text/ner/ngram_prefix_dictionary.rb` | port-with-fixes | replace 2 RubyInline C helpers (`is_stop_letter`, `fast_start_with`) with plain Ruby; replace `Misc.is_filename?` (§6-B11) |
| 25 | `lib/rbbt/ner/oscar3.rb` | C | `quarantine/…/oscar3.rb` | quarantine | rjb; dead URL |
| 26 | `lib/rbbt/ner/oscar4.rb` | C | `quarantine/…/oscar4.rb` | quarantine | rjb; maven jar |
| 27 | `lib/rbbt/ner/patterns.rb` | B | `lib/scout/text/ner/patterns.rb` | port-with-fixes | stemmer optional; uses live `relationship.rb`; depends on fixed `nlp.rb`; tests tagged `:gdep` |
| 28 | `lib/rbbt/ner/pubtator.rb` | C | `lib/scout/text/ner/pubtator.rb` | port-with-fixes | greek path fix (§6-B3); `require 'rest-client'` rescue-wrapped; `:network` integration + fixture-replay unit test |
| 29 | `lib/rbbt/ner/regexpNER.rb` | A | `lib/scout/text/ner/regexpNER.rb` | port-with-fixes | `include Scout::Text::SimpleDSL` (vendored, D3); delete dead line 47 (§6-B5) |
| 30 | `lib/rbbt/ner/rner.rb` | B | `lib/scout/text/ner/rner.rb` | port-with-fixes | `require 'CRFPP'` stays lazy (inside initialize/init path, rescue → informative error); config path → `Scout::Text.share.rner["config.rb"]`; NERFeatures half unit-tested offline; tagger tests `:crfpp`; BC2 model still unshipped (documented) |
| 31 | `lib/rbbt/ner/rnorm.rb` | A | `lib/scout/text/ner/rnorm.rb` | port-with-fixes | entrez seam (D4); `@to_entrez`→`to_entrez` arg fix (§6-B10); drop `:defaul_value` typo |
| 32 | `lib/rbbt/ner/rnorm/cue_index.rb` | A | `lib/scout/text/ner/rnorm/cue_index.rb` | port-with-fixes | SimpleDSL namespaced; share path → `…share.rnorm["cue_default"]` |
| 33 | `lib/rbbt/ner/rnorm/tokens.rb` | A* | `lib/scout/text/ner/rnorm/tokens.rb` | port-with-fixes | SimpleDSL namespaced; greek/stopwords via compat accessors (D6); share path → `…share.rnorm["tokens_default"]` |
| 34 | `lib/rbbt/ner/token_trieNER.rb` | A | `lib/scout/text/ner/token_trieNER.rb` | port | verify `Persist.persist_tsv` + `:marshal` serializer hook on scout-gear adapter |
| 35 | `lib/rbbt/nlp/nlp.rb` | B | `lib/scout/text/nlp/nlp.rb` | port-with-fixes | delete `extend LocalPersist` + `local_persist_dir` (§6-B1); replace `local_persist` call with `Persist.persist(name, :marshal, :memory)`; claim → Scout::Text; tests tagged `:gdep` + new load unit test |
| 36 | `lib/rbbt/nlp/genia/sentence_splitter.rb` | B | `lib/scout/text/nlp/genia/sentence_splitter.rb` | port-with-fixes | delete first (dead) `event_extraction` def (§6-B8); claim → Scout::Text; tagged `:geniass` |
| 37 | `lib/rbbt/nlp/open_nlp/sentence_splitter.rb` | C | `quarantine/…/open_nlp/sentence_splitter.rb` | quarantine | rjb; model-name mismatch recorded in quarantine notes (§6-B7) |
| 38 | `lib/rbbt/nlp/spaCy.rb` | B | `lib/scout/text/nlp/spacy.rb` | port-with-fixes | rename file snake_case; `RbbtPython` → `ScoutPython` (scout-rig, optional D3b); `Paths.dijkstra` → vendored `Scout::Text::Paths` (D3b); fix `targetconfig` NameError (§6-B4); unit fakes + `:python` integration |
| 39 | `lib/rbbt/relationship.rb` | A | `lib/scout/text/relationship.rb` | port | the LIVE Relationship (brat, patterns) |
| 40 | `lib/rbbt/bow/misc.rb` | A | `lib/scout/text/bow/misc.rb` | port-with-fixes | drop dead `trigger_terms` URL claim; lazy stopwords (no require-time share read); greek unification (§6-B3, U1) |
| 41 | `lib/rbbt/bow/bow.rb` | A | `lib/scout/text/bow/bow.rb` | port-with-fixes | `require 'stemmer'` rescue-wrapped with informative error on use; fix header comments (stopwords provenance, `>2` filter) when copying |
| 42 | `lib/rbbt/bow/dictionary.rb` | A | `lib/scout/text/bow/dictionary.rb` | port-with-fixes | `limit-1` off-by-one in TF_IDF#best and KL#best (§6-B6); make `Hash[*…]` reconstruction safe |
| 43 | `lib/rbbt/text/misc.rb` | A | `lib/scout/text/text/misc.rb` | port-with-fixes | reopen `Scout::Misc`; `Scout::Text.share.text["greek.tsv"]` (path bug, §6-B3); returns a TSV (locked by test) |
| bin | `bin/get_ppis.rb` | C/broken | `quarantine/bin/get_ppis.rb` | quarantine | 5 missing requires, pre-refactor Corpus API, unshipped databases; kept as usage example only |
| — | `Rakefile` | A | repo `Rakefile` | replace | keep Juweler; layered test tasks (D7) |
| — | `rbbt-text.gemspec` | A | Juweler-generated | replace | runtime: scout-essentials, scout-gear, tokyocabinet, stemmer, rest-client; NOT rbbt-util/json/scout-rig/rbbt-sources (optional) |
| — | `VERSION` | A | `VERSION` | new | `0.1.0` (user gate U7) |
| new | — | — | `lib/scout/text/support/simple_dsl.rb` | vendor | SimpleDSL, 92 loc from rbbt-util, provenance header (D3) |
| new | — | — | `lib/scout/text/support/paths.rb` | vendor | dijkstra (~100 loc, from rbbt-dm/scout-ai shape) (D3b) |

**share/ assets (17):**

| source | target | action | notes |
|---|---|---|---|
| `share/install/software/{ABNER,BANNER,ChemicalTagger,Linnaeus,OSCAR3,OSCAR4,OpenNLP,StanfordParser}` (8) | `quarantine/share/install/software/` | quarantine | rjb/service/dead-URL; StanfordParser claimed by nothing (dead asset) |
| `share/install/software/{Gdep,Geniass,GNormPlus}` (3) | `share/install/software/` | port-with-fixes | re-validate each script against scout `Resource.install` helper preamble (rbbt-util rake helpers absent); tagged tests |
| `share/patterns/drug_induce_disease` | same | port | data only |
| `share/rner/config.rb` | same | port | data only (SimpleDSL config) |
| `share/rnorm/cue_default` | same | port-with-fixes | update any global refs if U1 approved |
| `share/rnorm/tokens_default` | same | port-with-fixes | drop `require 'rbbt/util/misc'` line; update `$greek`/`$stopwords` refs to compat accessors per D6 |
| `share/text/greek.tsv` | same | port-with-fixes | single source of truth; extended with transliteration column if U1 approved |
| `share/wordlists/stopwords` | same | port | read lazily (D6) |

Quarantined lib count: 8 files (17,18,20,23,25,26,37 + dead 9) + bin + 8 install scripts;
dropped: 1 (segment/tsv.rb).

### D3. SimpleDSL vendoring (and two more support files)
**Decision: vendor SimpleDSL verbatim as `Scout::Text::SimpleDSL` in
`lib/scout/text/support/simple_dsl.rb` with a provenance header (source file, rbbt-util
commit, MIT, author). Do NOT build a narrower interface.**

Justification: 92 lines, no scout equivalent (verified by grep across installed scout
gems), same author/license; four consumers (`RegExpNER`, `CueIndex`, `Tokenizer`,
`NERFeatures`) plus shipped DSL config files depend on its eval/`method_missing`
semantics (`define_tokens`, `compare.<type>`, `transform.<type>`, `load_config`,
`ConfigFileMissingError`). A reimplementation would risk silent drift in config
evaluation for zero size benefit. Nesting under `Scout::Text` avoids global namespace
pollution while lexical constant resolution keeps consumer `include SimpleDSL` lines
valid unchanged. Unit tests: load each shipped config through the vendored module
(golden behavior: `Tokenizer.new`, `CueIndex.load`, `RegExpNER#define_regexp`).

**D3b.** `spaCy.rb` needs (i) a python bridge → **scout-rig `ScoutPython`** and (ii)
`Paths.dijkstra`. Decision: **scout-rig optional** (see D3c) and **dijkstra vendored**
as `Scout::Text::Paths` in `support/paths.rb` — depending on scout-ai for ~100 lines of
graph code drags the LLM stack into a text gem. (User gate U3.)

**D3c. Python bridge = optional runtime feature.** `spacy.rb` wraps
`require 'scout/python'` (scout-rig) in `rescue LoadError`; when absent, `SpaCy.*`
methods raise a clear `RuntimeError` on use (module still loads). Unit tests use fake
token/doc objects (plain Ruby doubles implementing `__len__`/`__getitem__`/`idx`/`dep_`
as needed) for the offset/dep/dep_graph/paths logic; real runs are `test/integration`,
tagged `:python`. scout-rig is NOT a gemspec runtime dependency.

### D4. Entrez / rbbt-sources decoupling
**Decision: injectable seam + optional adapter; do NOT vendor entrez-lite.**

- `rnorm.rb`: delete the top-level `require 'rbbt/sources/entrez'`. `entrez_score`
  consults `Scout::Text::Entrez` (a tiny registry, default resolver `nil`). New optional
  file `lib/scout/text/ner/rnorm/entrez.rb` (required only from the adapter chain or by
  users) does `begin; require 'rbbt/sources/entrez'; … register resolver …; rescue
  LoadError; end`. With no resolver, `select` logs low and skips the disambiguation step
  (returns best_codes) — core stays pure-Ruby loadable.
- `document/corpus/pubmed.rb`: same pattern; the PMID `claim` is registered only when
  `rbbt-sources` loads. Tests `:network`.

Justification: entrez-lite would be new, untested network client code duplicating
rbbt-sources against the port's "port, don't reinvent" goal; rbbt-sources 3.4.1 is
installed here so tagged tests can actually run; the rescue pattern keeps
`require 'scout-text'` clean of all rbbt gems. (User gate U2.)

### D5. Quarantine mechanics
**Decision: top-level `quarantine/` directory, mirroring source paths
(`quarantine/lib/rbbt/…`, `quarantine/bin/`, `quarantine/share/install/software/`),
NOT shipped in the gemspec, plus `quarantine/README.md`** with one reason line per file
and the exact revival chain (each is in `inventory-ner.md`/`inventory-nlp.md`).
Corresponding upstream tests are copied beside the lib files (they cannot run here) so a
future revival has seeds. (User gate U5.)

### D6. Globals, greek data, stopwords
**Decision (pending U1/U6):** introduce `Scout::Text::Greek` and lazy loading, keeping
global compat:

- `$stopwords` becomes lazily initialized (`BagOfWords.words` calls
  `Scout::Text.stopwords` which memoizes the global); the confusing
  "Have you installed the wordlists? (rbbt_config prepare wordlists)" error is replaced
  by a resource produce/read of the shipped asset.
- Greek: **one authoritative table**. If U1 approved: extend `share/text/greek.tsv`
  with a transliteration column (name→latin, from today's 24-entry hash) and derive
  `$greek` (name→latin), `$inverse_greek` (latin→name — now collision-free by ordering
  rule: first name wins, documented), and `Misc.greek_characters` (char→name) from it.
  If U1 rejected: keep the literal hash + the tsv, but derive `$inverse_greek` from the
  hash deterministically and document the eta/epsilon collision instead of silently
  losing entries.
- `share/rnorm/tokens_default` references updated to whatever U1/U6 decide; shipped
  configs are ours to edit.
- Monkey patches `String#is_special?/#downcase_first/#arabic` stay global (needed by
  shipped config + `rner`); `CONSONANTS` stays an empty allow-list (asset never shipped)
  — documented, optionally vendored later.

### D7. Test architecture
**Decision: three layers + fixtures + tag filter.**

```
test/
  test_helper.rb               # loads 'scout/text'; redirects Persist cache to tmp/test/persistence (repo-local Path)
  unit/test_helper.rb          # tag gate: requires ../test_helper; ScoutText::Tags.enabled from ENV['TAGS']
  unit/scout/text/…            # adapted seed tests + new lock-in tests (offline, deterministic)
  integration/test_helper.rb   # default TAGS=all
  integration/scout/text/…     # :python, :network, :gdep, :geniass, :crfpp, :gnormplus, :tokyocabinet
  system/test_helper.rb
  system/…                     # sparse, end-to-end (corpus+NER pipeline over a tiny bundled corpus)
  fixtures/                    # brat .ann sample, pubtator recorded bodies, spacy fake docs, lexicon TSVs
```
- Tag mechanism (test-unit): `def requires(*tags); omit "needs #{tags*" "}" unless tags.all?{|t| ScoutText::Tags.enabled?(t)}; end`
  called at test start; `rake test` runs units with TAGS empty (all tagged tests auto-omit).
- `test/test_helper.rb` evolution: keep the two `$LOAD_PATH` lines; add
  `require 'scout-text'`; set `Persist.cachedir = Path.setup('tmp/test/persistence')` (repo-local);
  teardown closes `Persist::CONNECTIONS` **if defined** (verify constant exists in
  scout-essentials; the old `Corpus::DocumentRepo::TC_CONNECTIONS` reference is deleted —
  it never existed).
- Rakefile: `test` → `test/unit/**/test_*.rb`; `test:integration` →
  `test/integration/**/test_*.rb` (ENV['TAGS'] defaults to `all`); `test:system` →
  `test/system/**/test_*.rb`; `test:all` chains the three; `default => :test`. Juweler
  block keeps `gem.files = Dir['lib/**/*.rb'] + Dir['share/**/*']` (excludes quarantine).

Seed-test mapping (from inventory-index): `test_bow/test_dictionary/test_misc` →
`unit/scout/text/bow/`; `test_document`, `document/test_corpus`,
`document/test_annotation` (rjb require cut, example rewritten) →
`unit/scout/text/document/`; `test_segment` → `unit/scout/text/`;
`segment/{encoding,overlaps,transformed,named_entity,annotation,range_index}` →
`unit/scout/text/segment/`; `ner/{NER,regexpNER,token_trieNER,rnorm}` +
`rnorm/test_tokens` → `unit/scout/text/ner/`; `test_brat` → unit with real assertions +
`fixtures/brat/*.ann`; `test_ngram_prefix_dictionary` → unit (fixed). Dropped with
reason: `entity/test_document` (needs Genomics/TextMining workflows),
`segment/test_corpus` (dead require). Moved to integration: `nlp/test_nlp`,
`genia/test_sentence_splitter`, `patterns` (:gdep/:geniass), `test_rner` (:crfpp),
`test_g_norm_plus` (:gnormplus), `test_pubtator`/`corpus/test_pubmed` (:network,
fixture replay for the parsing logic), `test_spaCy` (:python), finder ensembl variant
(:network; unit variant with fixture lexicons). Quarantined alongside their libs:
abner/banner/chemical_tagger/linnaeus/oscar4/open_nlp tests.

### D8. Wave order & dependency DAG

```
W0 scaffolding ──► W1 segment core ──► W2 bow/greek ──► W4 NER core ──► W5 rnorm ─┐
                        │                                                   │
                        └──────────► W3 document/corpus ──► W6 nlp ──► W7 patterns+rner
                                                                │              │
                                                                ▼              ▼
                                                        W8 external integrations ──► W9 docs + audit
```
Linear execution order (parallelizable pairs noted): W0, W1, W2∥W3, W4, W5∥W6, W7, W8, W9.

| wave | files | depends on | acceptance checks (Critic) |
|---|---|---|---|
| **W0** scaffolding | `lib/scout-text.rb`, `lib/scout/text.rb` (resource module), `support/simple_dsl.rb`, `support/paths.rb` (vendored, provenance headers), share data assets (9 ported: 6 data + 3 install scripts), `VERSION` 0.1.0, Rakefile layering, 4 test helpers, `quarantine/` + README, gemspec deps | — | `ruby -Ilib -e "require 'scout-text'; puts Scout::Text.pkgdir"` → `scout-text`; `Scout::Text.share.text["greek.tsv"].find` exists; `rake test` green on empty suite; `rake test:integration` green (all omitted); vendored SimpleDSL loads + `include`-able; quarantine README lists 8 lib + bin + 8 scripts + drop of tsv.rb with reasons; `grep -rn "require 'rbbt" lib share` empty |
| **W1** segment core | mapping rows 1-8, 10 (segment.rb + annotation, named_entity, token, overlaps, range_index, transformed, segmented, encoding) | W0 | adapted unit tests green (test_segment 19a, overlaps 126a, transformed 42a, named_entity 11a, annotation 5a, range_index 3a, encoding 4a + new token test); probe `Segment.split/align/relocate`, `Transformed.transform/restore`, `RangeIndex` round-trip; `alias end` still callable; no `obj2digest` references remain |
| **W2** bow + greek + text/misc | rows 40-43 | W0, W1 (Segment for encoding? only greek/stopwords needed) | bow 5a + misc 1a green; **dictionary 29a now ALL green** (limit lock-in test asserts exact `limit` terms); greek regression tests: `Misc.greek_characters["β"] == "beta"` and result is a TSV/Hash not a Path; `$inverse_greek` deterministic per U1; stopwords lazy (no IO at require — verified by clean-env load test) |
| **W3** document & corpus | rows 12-14 | W1 | test_document 1a, test_corpus 3a, test_annotation 20a (abner-free) green; **multi-claim test**: two claims registered, both resolvable via `get_docid`; corpus add/[] round-trip on tmp TC db (tagged :tokyocabinet if adapter needs the gem present — it is installed); `property :document => :both` verified on single + array |
| **W4** NER core | rows 16, 19, 21, 24, 29, 34, 39 (NER, brat, finder, ngram, regexpNER, token_trieNER, relationship) | W1 (SimpleDSL from W0; globals from W2 for nothing here) | NER 1a, regexpNER 29a (**+ split_on_matches lock-in test**), token_trieNER 26a, ngram 5a now 0 errors, brat **≥4 real assertions** on fixture .ann (entities + relationship), finder unit on fixture lexicons, relationship html test |
| **W5** rnorm family | rows 31, 32, 33 + `rnorm/entrez.rb` adapter | W2 (globals/greek), W4 (NER not required but natural) | rnorm 10a + tokens 1a green; **entrez seam test**: without rbbt-sources `resolve` works and skips disambiguation (log-low path); `to_entrez` Hash branch uses the argument (new test); configs load through vendored SimpleDSL |
| **W6** nlp | rows 35, 36, 38 (nlp.rb, genia, spacy) | W1, W3 (spaCy uses Document annotations) | **nlp load test**: `require 'scout/text/nlp/nlp'` raises nothing (LocalPersist gone); spacy unit fakes: dep_graph/chunk_dep_graph/paths over hand-built SpaCyToken arrays (vendored dijkstra exercised); spacy `config` target-branch unit test with stubbed `CMD.cmd`; genia: `grep -c 'def event_extraction'` == 1 and behavior test of the live def; all real-parse tests tagged (:gdep, :geniass, :python) and omit cleanly |
| **W7** patterns + rner | rows 27, 30 | W4 (trieNER, relationship), W5 (rnorm not needed; stemmer/greek from W2), W6 (NLP chunks) | NERFeatures unit tests (template golden output, tokens regex); rner loads without CRFPP and `NER.new` raises informative error; tagger tests tagged :crfpp; patterns unit: `transform_key`/`transform_index` over fixture chunk patterns without Gdep; full `match_sentences` tagged :gdep |
| **W8** external integrations | rows 15, 22, 28 (pubmed adapter, g_norm_plus, pubtator) | W1-W3, W6 | pubmed: file loads without rbbt-sources (claim unregistered), :network test when present; g_norm_plus: claims registered, output-parsing unit test with recorded tab fixture, :gnormplus for real run; pubtator: response-parsing unit test with recorded fixture body (greek masking + relocate exercised), :network real test; rest-client rescue test |
| **W9** docs + final audit | `doc/` skeleton (D9), README rewrite, CHANGELOG of behavior changes (dictionary limit, claim additive, greek, split_on_matches) | all | `rake test` green; `rake test:all` runs with omissions only; `grep -rn rbbt lib share` → only the two `rbbt/sources` rescue lines; gemspec has no rbbt-util/json; doc skeletons exist with TODO lists from coverage-matrix §8 |

### D9. Doc tree (from coverage-matrix §9; content written later, layout fixed now)
`README.markdown` (corrected feature list — no "document classification"; install;
quarantine pointer; asset map) · `doc/segment.md` · `doc/corpus.md` · `doc/ner.md`
(incl. quarantine appendix) · `doc/nlp.md` · `doc/bow.md` · `doc/assets.md` (6 data
assets + 3 ported install scripts + loaders) · `doc/testing.md` (seed→layer mapping,
tags). Duplication of quarantine reasons also lives in `quarantine/README.md`.

## 4. Known-bug fix list (prescriptions + locking tests)

| id | bug (source anchor) | prescription | locking test |
|---|---|---|---|
| B1 | `nlp.rb:13-14` `extend LocalPersist` + `local_persist_dir` → NameError at require | delete both lines; `local_persist(...)` call at :103 → `Persist.persist(name, :marshal, :dir => Scout::Text.tmp.nlp)` (or `:memory`) | `unit/scout/text/nlp/test_load.rb`: bare require raises nothing |
| B2 | `corpus.rb:64` `claim` resets `@claims` | `@claims ||= {}` then assign | multi-claim test (W3): two namespaces both resolvable |
| B3 | greek triple-source + `Rbbt.share.text.greek.tsv` path bug (`text/misc.rb:3`) | bracket path `Scout::Text.share.text["greek.tsv"]`; unification per U1; deterministic inverse | greek regression tests (W2): value + type + round-trips |
| B4 | `spaCy.rb:173` undefined `targetconfig` | read the tmp target actually written; keep `CMD.cmd(:spacy, "init fill-config …")` | unit test with `CMD.cmd` stubbed, fake base/target configs |
| B5 | `regexpNER.rb:47` dead branch kills `split_on_matches` | delete line 47 | test: pattern A match containing a pattern B match — B excluded when `split_on_matches=true`, included when false |
| B6 | `dictionary.rb:98,180` `slice(0, limit-1)` off-by-one (1 failing upstream test) | `slice(0, limit)`; safe reconstruction instead of `Hash[*flat]` | `TF_IDF#best(limit: n)` returns exactly n; KL likewise; upstream failing assertion now green |
| B7 | `open_nlp:10` claims `da-sent.bin`, downloads en-ud-ewt | no code fix (quarantined); correct name recorded in `quarantine/README.md` | — |
| B8 | `genia:95` duplicate `event_extraction` (2nd wins) | delete first def | W6 grep + behavior test of surviving def |
| B9 | `segment/relationship.rb` vs `relationship.rb` duplication | drop the dead Entity one (quarantine), keep Annotation one at `lib/scout/text/relationship.rb` | relationship html/annotation test |
| B10 | `rnorm.rb:55` Hash branch reads `@to_entrez` | use the `to_entrez` argument | unit test passing a Hash mapping |
| B11 | `Misc.is_filename?` missing (ngram:139, 1 test error) | `String === file && File.exist?(file)` inline | ngram unit tests 0 errors |
| B12 | `range_index.rb` FWT API (`FixWidthTable.get :memory, …`) may not exist in scout-gear | adapt to `Persist.open_fwt(path, value_size, true, …)` / `FixWidthTable.new(..., in_memory: true)`; `add_range` confirmed present | test_range_index seed (3a) green; probe overlaps query |
| B13 | `property … => :both/:multiple` semantics across gems | W3 probe against scout-gear Entity (docs confirm :both/:multiple exist); if drift, adapt `document.rb:39` and `define_multiple` bodies | document annotation tests (20a) green on single + array paths |
| B14 | corpus TC adapter calls (`read_and_close`/`write_and_close`/`prefix`) | verify on scout-gear `ScoutCabinet`/TSVAdapter; fallback `with_read`/`with_write` | corpus round-trip + prefix test |
| B15 | `bow/misc.rb:4` dead `trigger_terms` URL claim; require-time share reads | drop claim; lazy stopwords (D6) | clean-env require performs no IO/HTTP (stub or tmp HOME) |
| B16 | `bin/get_ppis.rb` 5 missing requires | quarantine as-is; no fix | — |

Deliberately NOT fixed (documented quirks): `SegID#eend` id-string length; `Token`
default split keeping `;`; `brat` relationship string encoding; `Segmented#[]`;
`NamedEntity` html escaping.

## 5. User decision list (gate)

| id | question | recommendation |
|---|---|---|
| U1 | Greek data: extend `share/text/greek.tsv` with a transliteration column and derive all three maps from it (changes `$inverse_greek` values where collisions existed), or keep the two legacy tables side by side? | **Extend the tsv** (single source of truth; collisions become explicit; cost: one data-file edit + config ref updates, locked by tests) |
| U2 | Entrez/PubMed seam: optional adapter requiring `rbbt-sources` (rescue LoadError, tagged tests) vs full quarantine vs vendoring an entrez-lite REST client | **Optional adapter** (keeps functionality, zero new network code; core stays rbbt-free) |
| U3 | spaCy path search: vendor ~100-loc dijkstra into `support/paths.rb` vs add scout-ai as a runtime dependency | **Vendor** (scout-ai drags the LLM stack; vendoring matches the SimpleDSL precedent) |
| U4 | `g_norm_plus.rb`: port behind a `:gnormplus`-tagged install claim (script must be re-validated for scout install helpers, untestable offline here) vs quarantine with the other Java tools | **Port behind tag** (it is rjb-free and CMD-based; but quarantine is acceptable if you prefer zero unverifiable claims) |
| U5 | Quarantine placement: top-level `quarantine/` (unshipped, mirroring paths + reasons) vs `attic/` vs drop files and keep reasons only in research/ | **`quarantine/`** (revivable, greppable, outside gemspec) |
| U6 | Global surface: keep `String#is_special?` etc. monkey patches and `$greek`/`$stopwords` compat globals vs full `Scout::Text::Wordlists`/`Greek` refactor (touches shipped DSL configs) | **Keep globals as lazy compat accessors** (shipped `tokens_default` semantics depend on them; full refactor is a v2 item) |
| U7 | Starting version: `0.1.0` vs `1.6.0` parity with rbbt-text | **0.1.0** (new gem identity; behavior deltas exist) |

## 6. Risk register

| # | risk | likelihood/impact | mitigation |
|---|---|---|---|
| R1 | SimpleDSL vendoring drift vs rbbt-util (eval context, `method_source` optionality) breaks DSL configs | med / high | vendor verbatim first; golden tests loading all three shipped configs before any refactor; provenance header pins source |
| R2 | Entity/Annotation `property` arity (`:both`, `:multiple`) or `setup` signature differences between scout-gear and the rbbt-util shim | med / high | W1/W3 probes + seed tests; `document/annotation.rb` is the hot spot (8 methods per type) |
| R3 | scout-gear Persist adapter deltas: `open_tokyocabinet` args, `read_and_close`, `persist_tsv` serializer hook, `FixWidthTable.get` | med / high | B12-B14 prescriptions + W3/W4 seed tests; adapters verified by probe before writing code |
| R4 | Greek unification changes rnorm token matching scores (behavior delta) | med / med | run rnorm seeds before/after; CHANGELOG entry; U1 gate |
| R5 | Resource path maps for `pkgdir 'scout-text'` do not find repo-root `share/` in dev or gem install | med / med | W0 probe with documented fallback (`lib/share/` layout) |
| R6 | Tagged environments unavailable here (gdep, geniass .so, CRF++, GNormPlus, spacy model) → acceptance rests on load tests + recorded fixtures | high / med | fixture-replay unit tests for all parsers; tags omit cleanly under `rake test`; revival chains recorded |
| R7 | Namespace collision/regression when nesting (e.g. `Scout::Text::NER` vs any existing `Scout::NER`) | low / med | W0 load probe of full chain; grep installed gems for the 20 module names |
| R8 | Behavior-changing fixes (B2, B5, B6, B3) surprise downstream users | med / low | every fix has a locking test + CHANGELOG entry; quarantine/diff discipline |

## 7. Adopted decisions (orchestrator)

This run is autonomous; the user gate U1-U7 could not be answered interactively before
execution. The orchestrator adopts the Planner recommendations as working defaults,
pending user review; they MUST be surfaced in the final report for approval or rollback:

- U1 — ADOPTED: extend `share/text/greek.tsv` with a transliteration column; derive
  `$greek`, `$inverse_greek` (first-name-wins ordering, documented) and
  `Misc.greek_characters` from the single table.
- U2 — ADOPTED: optional entrez/pubmed adapters; `require 'rbbt/sources/…'` only inside
  `rescue LoadError`; `:network`-tagged tests; no entrez-lite vendored client.
- U3 — ADOPTED: vendor dijkstra as `Scout::Text::Paths` in
  `lib/scout/text/support/paths.rb`; scout-ai is NOT a dependency.
- U4 — ADOPTED: port `g_norm_plus.rb` behind a `:gnormplus`-tagged software claim.
- U5 — ADOPTED: top-level `quarantine/` mirroring source paths, unshipped, with
  `quarantine/README.md` reasons + revival chains.
- U6 — ADOPTED: keep `String#is_special?/#downcase_first/#arabic` and `$greek`/
  `$stopwords` globals as lazy compat accessors.
- U7 — ADOPTED: version `0.1.0`.

Rollback note: each decision is localized (greek data file, two adapter files, one
support file, one tagged port, the quarantine dir, globals module, VERSION) and can be
reversed independently after review.
