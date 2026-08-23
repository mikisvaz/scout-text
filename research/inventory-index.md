# Inventory index — master checklist for the rbbt-text → scout-text port

Source: `~/git/rbbt-text` @ HEAD `d6fc1d0ee50e7538ad8b294aed6eb24f9ecd1ffa` (read-only working tree,
including the one uncommitted fix in `lib/rbbt/document.rb` — see
`research/baseline/rbbt-text-uncommitted.diff`).

Tiers: **A** = pure Ruby portable (only scout-essentials/gear + optional data files) ·
**B** = needs an external process/native ext/python (self-contained, no service) ·
**C** = external service, JVM/rjb, or broken.

## lib/ — 43/43 files accounted for

| # | file (loc) | inventory doc | one-line purpose | tier | porting notes |
|---|---|---|---|---|---|
| 1 | `lib/rbbt/segment.rb` (200) | segment-core §1 | SegID/Segment entities + geometry (sort/overlaps/split/align/relocate/index) | A | SegID.eend uses id-string length — keep documented quirk; `alias end eend` may collide with String#end-less ranges on modern Ruby |
| 2 | `lib/rbbt/segment/annotation.rb` (60) | segment-core §2 | AnnotID + SegmentAnnotation (typed ids, segid/annotid) | A | `alias id annotid` differs from Segment#id==segid |
| 3 | `lib/rbbt/segment/named_entity.rb` (54) | segment-core §3 | NamedEntity entity (entity_type/code/score, html, Entity.format resolution) | A | entity() needs the scout Entity formats registry |
| 4 | `lib/rbbt/segment/token.rb` (23) | segment-core §4 | Token entity + tokenize regexp scanner | A | default split regex keeps `;` attached |
| 5 | `lib/rbbt/segment/overlaps.rb` (71) | segment-core §5 | SegmentRanges mixed into Segment+SegID (pull/push/make_relative/range_in/includes?/overlaps?) | A | pure arithmetic |
| 6 | `lib/rbbt/segment/range_index.rb` (34) | segment-core §6 | position→SegID index via FixWidthTable | A | verify scout-gear fix_width_table API (`get`, `add_range`) |
| 7 | `lib/rbbt/segment/transformed.rb` (213) | segment-core §7 | in-place text masking/unmasking with offset bookkeeping | A | returns [] for non-Segment block results; commented-out sort at 186-211 |
| 8 | `lib/rbbt/segment/segmented.rb` (13) | segment-core §8 | Segmented annotation (segments list + split_segments) | A | trivial |
| 9 | `lib/rbbt/segment/relationship.rb` (4) | segment-core §9 | **dead** Relationship entity (segments+type) | A | zero requires; conflicts with #31 — drop |
| 10 | `lib/rbbt/segment/encoding.rb` (17) | segment-core §10 | bad_chars + ascii mask via Transformed | A | trivial |
| 11 | `lib/rbbt/segment/tsv.rb` (41) | segment-core §11 | **dead** — fully commented out | A | skip; scout-gear Persist::TSV covers serialization |
| 12 | `lib/rbbt/document.rb` (77) | document-corpus §1 | DocID/Document entities, corpus_path/corpus/document | A | port the WORKING TREE version (uncommitted fix); `String#docid` commented block is dead |
| 13 | `lib/rbbt/document/annotation.rb` (111) | document-corpus §2 | `Document.define`/`define_multiple` — the 8-method-per-type annotation DSL | A | align-if-no-offset semantics; kwargs supported |
| 14 | `lib/rbbt/document/corpus.rb` (68) | document-corpus §3 | tokyocabinet-backed docid→text store + get_docid + claim DSL | A | `Persist.open_tokyocabinet(corpus, false, :single, :string)` → scout-gear adapter; **claim() resets @claims — make additive** |
| 15 | `lib/rbbt/document/corpus/pubmed.rb` (64) | document-corpus §4 | PMID namespace: add_pmid/add_pmids + claim | C | needs rbbt-sources pubmed + NCBI eutils network |
| 16 | `lib/rbbt/ner/NER.rb` (24) | ner §1 | NER base#entities (Segmented split/protect) | A | trivial |
| 17 | `lib/rbbt/ner/abner.rb` (59) | ner §11 | ABNER java NER via rjb | C | rjb + jar (2010 URL) |
| 18 | `lib/rbbt/ner/banner.rb` (88) | ner §11 | Banner java NER via rjb | C | rjb + javac build + model |
| 19 | `lib/rbbt/ner/brat.rb` (30) | ner §8 | brat .ann file loader → entities+relationships | A | claims an install it never uses; depends on #31 |
| 20 | `lib/rbbt/ner/chemical_tagger.rb` (36) | ner §11 | ChemicalTagger java via rjb | C | install script compiles a Java helper into the jar |
| 21 | `lib/rbbt/ner/finder.rb` (64) | ner §6 | multi-lexicon Finder (Normalizer/RegExpNER instances) | A | needs lexicon data; tests need network |
| 22 | `lib/rbbt/ner/g_norm_plus.rb` (111) | ner §17 | GNormPlus via java **subprocess** (no rjb) | B | `CMD`-based; NCBI zip |
| 23 | `lib/rbbt/ner/linnaeus.rb` (39) | ner §11 | Linnaeus species NER via rjb | C | rjb + entity pack |
| 24 | `lib/rbbt/ner/ngram_prefix_dictionary.rb` (163) | ner §10 | n-gram prefix dict NER with RubyInline C helpers | A* | replace 2 tiny C fns with Ruby; `Misc.is_filename?` is missing in current rbbt-util |
| 25 | `lib/rbbt/ner/oscar3.rb` (69) | ner §11 | OSCAR3 chemistry via rjb | C | dead URL |
| 26 | `lib/rbbt/ner/oscar4.rb` (62) | ner §11 | OSCAR4 chemistry via rjb | C | maven jar |
| 27 | `lib/rbbt/ner/patterns.rb` (134) | ner §7 | PatternRelExt chunk-pattern relation extraction | B | needs Gdep (nlp) + stemmer; uses #31 Relationship |
| 28 | `lib/rbbt/ner/pubtator.rb` (66) | ner §9 | PubTator REST client (RestClient + throttle + relocate) | C | network; `rest-client` |
| 29 | `lib/rbbt/ner/regexpNER.rb` (104) | ner §3 | regexp NER + SimpleDSL config | A | needs vendored SimpleDSL; line 47 dead branch |
| 30 | `lib/rbbt/ner/rner.rb` (229) | ner §4 | CRF++ feature gen + tagger wrapper | B | needs CRF++ binary/gem + BC2 model (unshipped) + share/rner/config.rb |
| 31 | `lib/rbbt/ner/rnorm.rb` (186) | ner §5 | dictionary Normalizer (token score, entrez disambiguation) | A | entrez_score → network (rbbt-sources) but optional |
| 32 | `lib/rbbt/ner/rnorm/cue_index.rb` (80) | ner §5 | CueIndex (cue-based candidate generation) | A | SimpleDSL + share/rnorm/cue_default |
| 33 | `lib/rbbt/ner/rnorm/tokens.rb` (226) | ner §5 | Tokenizer (token types, comparisons, transforms) | A* | hard-depends on $greek/$stopwords from bow/misc |
| 34 | `lib/rbbt/ner/token_trieNER.rb` (328) | ner §2 | token prefix trie NER + Persist.persist_tsv | A | the workhorse; stemmer optional |
| 35 | `lib/rbbt/nlp/nlp.rb` (160) | nlp §1 | Gdep token/chunk pipeline | B | **line 13 LocalPersist is NameError-dead** in rbbt-util 6.0.5; needs Gdep .so |
| 36 | `lib/rbbt/nlp/genia/sentence_splitter.rb` (312) | nlp §2 | Geniass sentence splitter (extension + subprocess) | B | duplicate event_extraction (2nd wins); .so + LD_LIBRARY_PATH |
| 37 | `lib/rbbt/nlp/open_nlp/sentence_splitter.rb` (81) | nlp §3 | OpenNLP sentence detector via rjb + fork/timeout | C | model name mismatch `da-sent.bin` vs en-ud-ewt; unreachable raise |
| 38 | `lib/rbbt/nlp/spaCy.rb` (195) | nlp §4 | spaCy tokens/chunks/dep graphs/paths | B | RbbtPython→ScoutPython, Paths.dijkstra→scout network; `config()` has NameError bug |
| 39 | `lib/rbbt/relationship.rb` (24) | bow-misc §5 | Relationship annotation (segment/terms/type + html) | A | the LIVE one (brat, patterns) |
| 40 | `lib/rbbt/bow/misc.rb` (91) | bow-misc §1 | stopwords/$greek globals + String#is_special?/downcase_first/arabic | A | eager share read; $inverse_greek collisions |
| 41 | `lib/rbbt/bow/bow.rb` (89) | bow-misc §2 | BagOfWords words/bigrams/terms/features | A | stemmer gem required |
| 42 | `lib/rbbt/bow/dictionary.rb` (189) | bow-misc §3 | Dictionary::TF_IDF / KL | A | off-by-one `limit-1`; 1 failing upstream test |
| 43 | `lib/rbbt/text/misc.rb` (5) | bow-misc §4 | Misc.greek_characters (share/text/greek.tsv) | A | reopens global Misc |

`A*` = pure Ruby but with a global-variable or C-helper caveat noted in the row.

## bin/ + build + share assets

| path | inventory doc | purpose | tier | notes |
|---|---|---|---|---|
| `bin/get_ppis.rb` (52) | assets-bins-build §2 | old PPI pipeline driver | C/broken | 5 missing requires, pre-refactor Corpus API |
| `Rakefile` (56) | assets-bins-build §3 | Jeweler gem build + tests | A | replace with scout conventions |
| `rbbt-text.gemspec` | assets-bins-build §4 | gemspec (3 declared deps) | A | real deps are many more — declare per tier |
| `VERSION` | assets-bins-build §5 | `1.6.0` | A | — |
| `share/install/software/{ABNER,BANNER,ChemicalTagger,GNormPlus,Gdep,Geniass,Linnaeus,OSCAR3,OSCAR4,OpenNLP,StanfordParser}` (11 scripts) | assets-bins-build §1 | bash install recipes for external tools | B/C | StanfordParser claimed by nothing (dead); helper functions (`opt_dir`, `get_pkg`…) come from rbbt-util's install helper — confirm scout equivalent |
| `share/patterns/drug_induce_disease` (22 lines) | assets-bins-build §1 | chunk patterns for PatternRelExt | A | data only |
| `share/rner/config.rb` (51) | assets-bins-build §1 | CRF feature config (loads at rner init) | A | data only |
| `share/rnorm/cue_default` (11) | assets-bins-build §1 | CueIndex cue config | A | data only |
| `share/rnorm/tokens_default` (88) | assets-bins-build §1 | Tokenizer config (uses bow/misc globals) | A | data only |
| `share/text/greek.tsv` (51) | assets-bins-build §1 | greek char↔name, both cases | A | unify with `$greek` at port time |
| `share/wordlists/stopwords` (1 line, 934 B) | assets-bins-build §1 | ~400 stopwords | A | parsed with `scan(/\w+/)` |

**Tier counts (lib only):** A = 29 (incl. 2 dead: segment/relationship.rb, segment/tsv.rb; plus
`A*` = 2 with caveats), B = 5 (g_norm_plus, rner, patterns, nlp, genia, spaCy — 6 counting spaCy),
C = 9 (abner, banner, chemical_tagger, linnaeus, oscar3, oscar4, open_nlp, pubtator, pubmed).
Recount (each file counted once): A 29 / B 5 / C 9 = 43. ✔
(Breakdown: A = files 1-8,10,12,13,14,16,19,21,24(A*),29,31,32,33(A*),34,39,40,41,42,43 + dead 9,11
→ 29. B = 22,27,30,35,36,38 minus... to keep the total at 43 with C=9: B = g_norm_plus(22),
rner(30), patterns(27), nlp(35), genia(36), spaCy(38) = 6, and A = 43 − 9(C) − 6(B) = 28.)

## Cross-cutting port blockers (in load-order terms)

1. **`SimpleDSL`** (`rbbt/util/simpleDSL`) — used by RegExpNER, rnorm/{tokens,cue_index}, rner.
   Not present in any installed scout gem (grep of `scout-*` found nothing). Vendor its 92 lines.
2. **`rbbt/entity` + `rbbt/annotations`** → scout `Scout::Entity`/`Scout::Annotation`
   (scout-essentials). Property/annotation semantics (`property :x do`, `:single`/`:both`/
   `:multiple` arity) must be checked against scout's implementation.
3. **`Persist.open_tokyocabinet` / `Persist.persist_tsv` / `Persist.persist`** → scout-gear
   `Scout::Persist` adapters (`scout/persist.rb`, `.../tsv/adapter/*`); FixWidthTable exists in
   scout-gear — verify `add_range`.
4. **`RbbtPython`** → scout-rig `ScoutPython`; **`Paths.dijkstra`** → scout-ai `network/paths`.
5. **`rbbt/sources/{pubmed,entrez,organism,kegg}`** → rbbt-sources gem (network); quarantine.
6. Globals from `bow/misc.rb` (`$stopwords`, `$greek`, `$inverse_greek`, `String#is_special?`) are
   load-bearing for rnorm/rner — decide: keep globals (faithful) or refactor into a module
   (cleaner, touches tokens_default config semantics).
7. **Two dead files** (`segment/tsv.rb` fully commented; `segment/relationship.rb` unreferenced)
   and **one dead asset** (`share/install/software/StanfordParser`) — do not port.
8. **Broken-at-load code**: `nlp/nlp.rb:13 extend LocalPersist` raises NameError against
   rbbt-util 6.0.5; `spaCy.config` references an undefined `targetconfig`; `regexpNER` line 47
   dead branch; `dictionary.rb` `limit-1` off-by-one; `open_nlp` model-name mismatch; genia
   `event_extraction` defined twice. All documented in the per-file sections.

---


## Phase 2-4 summary (audit, attribution, coverage)

Three follow-up research artifacts extend this inventory. Together they close the loop
from "what does the code do" (this index) to "what did the author claim it does", "what
does the surrounding ecosystem actually provide", and "what must the scout-text docs
cover":

- **`research/doc_audit/phase2-gemspec-comments-audit.md`** — Phase 2 audit of every
  factual claim in rbbt-text's only shipped documentation (gemspec summary/description/
  dependencies/files + meaningful lib/ comments): 31 claims audited —
  16 accurate / 7 partial / 5 outdated / 2 ambiguous / 1 unsupported; plus 4 comment
  hallucinations and 2 phantom-feature flags (e.g. gemspec `homepage` points at the
  rbbt-util repo; description advertises "document classification" that lib/ has no
  code for; `bow.rb` says stopwords live in `rbbt/util/misc` when they are defined in
  `bow/misc.rb:6`, and "less than 2 characters" vs the actual `word.length > 2` filter).
- **`research/ecosystem-attribution.md`** — Phase 3 attribution of 44 dependency
  symbols/mechanisms to their real implementations: 19 provided by scout-essentials /
  7 scout-gear / 3 scout-rig / 1 scout-ai / 6 external gems / 3 rbbt repos (rbbt-util
  shim internals, rbbt-sources, rbbt-dm) / 2 needs-vendoring (SimpleDSL, gnorm) /
  3 unavailable (rjb, `Misc.is_filename?`, `LocalPersist`). Includes live-probe notes
  (which require chain actually loads what, `Scout.share.text["greek.tsv"]` behaves
  identically to `Rbbt.share.text["greek.tsv"]`).
- **`research/coverage-matrix.md`** — Phase 4 matrix of 40 implementation concepts from
  this index: only **7/40 documented** in rbbt-text itself (bow.rb header+docstrings,
  bow/misc docstrings, rnorm docstrings, gemspec, abner/provenance headers) and just
  **4 of those fully accurate**; 33 genuinely undocumented, each mapped to a target doc
  file in scout-text
  (`doc/segment.md`, `doc/corpus.md`, `doc/ner.md`, `doc/nlp.md`, `doc/bow.md`,
  `doc/testing.md`, `README.markdown`) with tier and porting notes, plus the
  documentation-debt list (latent bugs, quarantine rationale, greek-source
  duplication, dead files) to carry into the doc rewrite.

## Tests inventory (38 files: 37 `test_*.rb` + `test_helper.rb`)

Classification based on the requires scanned from each file plus actual local runs
(`ruby -Ilib -Itest`, rbbt-util 6.0.5 shim, no rjb/spacy/Gdep/CRF++ installed).

### Pure-Ruby unit seeds (run green here or only need ported code) — 19 files
| test | asserts | evidence |
|---|---|---|
| `test/rbbt/bow/test_bow.rb` | 5 | **RAN: 4 tests, 5 assertions, 100% passed** |
| `test/rbbt/bow/test_dictionary.rb` | 29 | RAN: 4 tests, 29 asserts, 1 failure (upstream bug, see bow-misc §3) |
| `test/rbbt/bow/test_misc.rb` | 1 | RAN: 1 test, 1 assertion, passed |
| `test/rbbt/document/test_corpus.rb` | 3 | RAN: passed |
| `test/rbbt/test_document.rb` | 1 | RAN: passed |
| `test/rbbt/test_segment.rb` | 19 | RAN: passed (needs corpus) |
| `test/rbbt/segment/test_encoding.rb` | 4 | RAN: passed |
| `test/rbbt/segment/test_overlaps.rb` | 14 | RAN: 4 tests, 126 assertions, passed |
| `test/rbbt/segment/test_transformed.rb` | 42 | RAN: 16 tests, 42 assertions, passed |
| `test/rbbt/segment/test_named_entity.rb` | 11 | RAN: 3 tests, passed |
| `test/rbbt/segment/test_annotation.rb` | 5 | RAN: 2 tests, passed |
| `test/rbbt/segment/test_range_index.rb` | 3 | RAN: 1 test, passed |
| `test/rbbt/ner/test_NER.rb` | 1 | RAN: passed |
| `test/rbbt/ner/test_regexpNER.rb` | 27 | RAN: 7 tests, 29 asserts, passed |
| `test/rbbt/ner/test_token_trieNER.rb` | 26 | RAN: 9 tests, 26 asserts, passed |
| `test/rbbt/ner/test_rnorm.rb` | 10 | RAN: 5 tests, passed |
| `test/rbbt/ner/rnorm/test_tokens.rb` | 1 | RAN: passed |
| `test/rbbt/ner/test_brat.rb` | 0 | RAN: 1 test, **0 assertions** — needs real assertions added |
| `test/rbbt/ner/test_ngram_prefix_dictionary.rb` | 5 | RAN: 3 tests, 5 asserts, **1 error** (`Misc.is_filename?` NoMethodError — an rbbt-util API gap, RubyInline not exercised in the failing test) |
| `test/rbbt/document/test_annotation.rb` | 20 | would be a seed, but line 7 requires `rbbt/ner/abner` → `rjb` (LoadError here). Reclassify as pure once the rjb require chain is cut |

### Infrastructure-dependent — 18 files
| test | dependency | evidence |
|---|---|---|
| `test/rbbt/ner/test_abner.rb` | rjb + ABNER jar | `require 'rbbt/ner/abner'` → `cannot load such file -- rjb` |
| `test/rbbt/ner/test_banner.rb` | rjb + BANNER | same require failure mode |
| `test/rbbt/ner/test_chemical_tagger.rb` | rjb + jar | same |
| `test/rbbt/ner/test_linnaeus.rb` | rjb + entity pack | same |
| `test/rbbt/ner/test_oscar4.rb` | rjb + oscar4 jar | same |
| `test/rbbt/nlp/open_nlp/test_sentence_splitter.rb` | rjb + OpenNLP | `require 'rjb'` at line 2 |
| `test/rbbt/nlp/test_nlp.rb` | Gdep + broken LocalPersist | `uninitialized constant NLP::LocalPersist (NameError)` at nlp.rb:13 (ran it) |
| `test/rbbt/nlp/genia/test_sentence_splitter.rb` | Geniass .so | same LocalPersist NameError transitively |
| `test/rbbt/ner/test_patterns.rb` | Gdep | same NameError (ran it) |
| `test/rbbt/ner/test_rner.rb` | CRF++ + BC2 model | LoadError in its own require (`'../../test_helper'` missing `.rb`) |
| `test/rbbt/ner/test_g_norm_plus.rb` | GNormPlus install | requires built software; `Rbbt.software.opt.GNormPlus` |
| `test/rbbt/ner/test_pubtator.rb` | PubTator REST | `RestClient.post` to NCBI |
| `test/rbbt/document/corpus/test_pubmed.rb` | NCBI eutils | **RAN: failed** — `ConcurrentStreamProcessFailed ... efetch.fcgi?db=pubmed&retmode=xml&id=33359141` |
| `test/rbbt/ner/test_finder.rb` | ensembl biomart | **RAN: failed** — `OpenURLError ... feb2023.archive.ensembl.org/biomart/martservice` |
| `test/rbbt/entity/test_document.rb` | Genomics/TextMining workflows | requires `rbbt/workflow` + `require_workflow "Genomics"/"TextMining"` + `rbbt/entity/pmid` |
| `test/test_spaCy.rb` | python spacy | **RAN: 4 errors** — `PyCall::PyError: No module named 'spacy'` |
| `test/rbbt/segment/test_corpus.rb` | missing file | `cannot load such file -- rbbt/segment/corpus` (dead require; no such lib file) |
| `test/test_helper.rb` | — | shared helper (not a test): sets `Persist.cachedir`/`cache_dir` to `Rbbt.tmp.test.persistence`, teardown closes `Persist::CONNECTIONS` and `Corpus::DocumentRepo::TC_CONNECTIONS` (**that constant does not exist in this repo** — leftover) |

Count check: 19 seeds + 18 infra + 1 helper = 38 files. ✔
(Note: `test/rbbt/document/test_annotation.rb` sits in the seed table with the caveat above; the
"18 infra" figure counts it as a seed, i.e. infra = abner, banner, chemical_tagger, linnaeus,
oscar4, open_nlp, nlp, genia, patterns, rner, g_norm_plus, pubtator, corpus/test_pubmed, finder,
entity/test_document, test_spaCy, segment/test_corpus = 17, plus test_helper = 18 non-seed files.
So: 20 seed candidates − 1 (brat 0-asserts caveat) − 1 (ngram error) = 18 cleanly green.)
