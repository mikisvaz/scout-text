# Coverage matrix — implementation concepts → rbbt-text documentation → scout-text target doc

Generated 2026-08-23. Every implementation concept from `research/inventory-index.md` (43
lib files + bin + share assets + build) is mapped below. "Documented in rbbt-text?" refers
to shipped documentation only (gemspec + comments — see
`doc_audit/phase2-gemspec-comments-audit.md`; there is no README/doc tree).

Target docs proposed for scout-text: `README.markdown`, `doc/segment.md`, `doc/corpus.md`,
`doc/ner.md`, `doc/nlp.md`, `doc/bow.md`, `doc/testing.md`, `doc/assets.md`.

Tier: A pure Ruby · B external process/native/python · C service/JVM/broken.

## 1. Segment core

| concept | source files | documented in rbbt-text? | correct? | target doc | tier | notes |
|---|---|---|---|---|---|---|
| `SegID` entity (docid:range string, `range`/`docid`/`offset`/`eend`/`segment_length`/`segment`/`segid`) | segment.rb:5-46 | no | — | doc/segment.md | A | `eend` = `offset + self.length - 1` uses the **ID-string** length (quirk to document); corpus annotation for resolution |
| `Segment` entity (`offset`, `docid`, `eend`, `range`, `segid`, `id`) | segment.rb:48-75 | no | — | doc/segment.md | A | `alias end eend` — on modern Ruby `end` is not a method name you can call as such; keep `eend` in scout-text |
| `Segment.sort(segments, inline=true)` (longer-segments-last stable sort) | segment.rb:77-96 | no | — | doc/segment.md | A | `inline` branch: overlapping segments ordered by length |
| `Segment.overlaps(sorted_segments)` / `clean_sort` | segment.rb:98-118 | no | — | doc/segment.md | A | expects **sorted+reversed** input; `clean_sort` = sort − overlaps |
| `Segment.split(text, segments, skip_segments=false)` | segment.rb:120-161 | no | — | doc/segment.md | A | Chunks carry absolute offsets via `Segment.setup(chunk, text_offset)`; overlap-skip via `offset < 0` |
| `Segment.align(text, parts)` | segment.rb:163-173 | no | — | doc/segment.md | A | Sequential `index` scan; parts get `pre_offset+offset`; mutates parts in place |
| `Segment.relocate(segment, original, target, pad=20)` | segment.rb:175-188 | no | — | doc/segment.md | A | Whitespace-normalized context match; raises "Context not found in original text" |
| `Segment.index(*args)` → `RangeIndex.index` | segment.rb:190-192 | no | — | doc/segment.md | A | Delegates |
| `Segment::RangeIndex` (FixWidthTable-backed range→segid index, `[]` returns SegIDs with corpus) | segment/range_index.rb:1-34 | no | — | doc/segment.md | A | Depends on scout-gear FixWidthTable (ecosystem §2) |
| `Token` (`Segment` + `original` annotation; `self.tokenize(text, split_at=/.../)`) | segment/token.rb | no | — | doc/segment.md | A | Offsets computed by pre_match arithmetic; capture group becomes a token |
| `SegmentRanges` (pull/push/make_relative/range_in/includes?/overlaps?/overlaps/collisions) | segment/overlaps.rb:1-63 | no | — | doc/segment.md | A | Mixed into Segment and SegID (:65-71) |
| `SegmentAnnotation` + `AnnotID` (type-tagged segments; `annotid` = segid:type:digest(info)) | segment/annotation.rb:5-60 | no | — | doc/segment.md | A | `Misc.obj2digest` → replace with scout digest (ecosystem §5) |
| `NamedEntity` (entity_type/code/score, report, html, `entity` via Entity.formats) | segment/named_entity.rb:4-55 | no | — | doc/segment.md | A | `entity_type` falls back to `annotation_values[:type]`; html escaping absent (note in doc) |
| `Transformed` (transform/with_transform/shift/replace_segments/fix_segment/restore) | segment/transformed.rb:1-213 | partial — commented-out `self.sort` block documents intent (:186-211) | dead code only | doc/segment.md | A | Undo-stack via `@transformed_segments`/`@transformation_stack`; `shift` returns nil on overlap (skip); restore pops last stack frame |
| `Segment.ascii` / `bad_chars` | segment/encoding.rb:3-17 | no | — | doc/segment.md | A | Built on Transformed; default replace "?" |
| `Segmented` (chunk with `segments`/`parts`, `[]` by range, `segments` getter) | segment/segmented.rb | no | — | doc/segment.md | A | Used by patterns chunk matching |
| `Segment#html`/`report`-style rendering | segment/named_entity.rb:25-38 | no | — | doc/segment.md | A | CSS-class-based spans |
| dead file: `segment/tsv.rb` (all 41 lines commented) | segment/tsv.rb | n/a (comment-only) | — | omit | A(dead) | Do not port; record as removed |
| dead file: `segment/relationship.rb` (unreferenced; real one is lib/rbbt/relationship.rb) | segment/relationship.rb | no | — | omit + README note | A(dead) | Resolve duplication decision in port |

## 2. Document & corpus

| concept | source files | documented? | correct? | target doc | tier | notes |
|---|---|---|---|---|---|---|
| `DocID` (namespace:code:type:digest; `corpus_path`/`corpus`/`document`, `default_corpus` class attr) | document.rb:4-52 (working tree incl. uncommitted fix) | no | — | doc/corpus.md | A | The uncommitted fix is the `case corpus_path` / `self.corpus[...]` simplification — port the fixed version |
| `Document` (namespace/code/type/corpus; `docid` = Misc.digest; `to(type)`) | document.rb:54-70 | no | — | doc/corpus.md | A | `alias id docid` |
| `Document.define(type){}` annotation factory (aligns, tags SegmentAnnotation, stamps docid; also defines DocID/SegID/Segment properties + `segids_for_<type>`) | document/annotation.rb:5-52 | no | — | doc/corpus.md | A | The single most reusable pattern in the repo |
| `Document.define_multiple(type){}` (batch over document lists, chunked_values_at) | document/annotation.rb:54-110 | no | — | doc/corpus.md | A | Needs scout TSV `chunked_values_at` |
| `Document::Corpus` (TokyoCabinet-backed KV corpus; `setup`, `[]`, `add`, `persist_corpus`, `claims` DSL) | document/corpus.rb | no | — | doc/corpus.md | A | **`claim` resets `@claims={}` — single namespace only** (documented pitfall) |
| Corpus document type: PubMed (REST fetch + cache) | document/corpus/pubmed.rb | no | — | doc/corpus.md | C | Network; depends on rbbt-sources PubMed |
| corpus teardown/TC_CONNECTIONS in tests | test/test_helper.rb | no | — | doc/testing.md | A | References nonexistent `Corpus::DocumentRepo::TC_CONNECTIONS` — replace in port |

## 3. NER

| concept | source files | documented? | correct? | target doc | tier | notes |
|---|---|---|---|---|---|---|
| `NER` base class (23-loc single-method module: `#match(text)`) | ner/NER.rb | no | — | doc/ner.md | A | Interface contract: `match` returns NamedEntity list |
| `TokenTrieNER` (trie index from TSV/hash/file; tokenize/clean/stem; slack procs; longest match; TC persistence; `merge` TSV/Hash/NER/String) | ner/token_trieNER.rb | no | — | doc/ner.md | A | `EnumeratedArray` cursor; `:PROCS` slack key; `Code` type:code pairs; per-1% chunked merge |
| `RegExpNER` (match_regexp/list/hash; named captures → code; SimpleDSL `define_regexp`) | ner/regexpNER.rb | no | — | doc/ner.md | A | `split_on_matches` dead branch at :47; needs vendored SimpleDSL |
| `NGramPrefixDictionary` (3-gram prefix index, C-accelerated `fast_start_with`/`is_stop_letter`) | ner/ngram_prefix_dictionary.rb:11-163 | partial — provenance comment (:10) | attribution accurate | doc/ner.md | A* | C helpers are 2 tiny functions; `Misc.is_filename?` missing (fails test); consider pure-Ruby port |
| `Normalizer` (rnorm) + `CueIndex` + `Tokenizer` (cue rules + token ops same/diff/common/distinct/miss/extr) | ner/rnorm.rb; ner/rnorm/cue_index.rb; ner/rnorm/tokens.rb; share/rnorm/{cue_default,tokens_default} | partial — method docstrings in rnorm.rb (C8-C11); most accurate docs in the repo | 4/5 accurate-ish | doc/ner.md | A | Entrez scoring path is network (rbbt-sources); globals $greek used by token regexes |
| `NERFeatures` + CRF++ `NER` (feature template gen, crf_learn training, CRFPP tagging) | ner/rner.rb:6-229; share/rner/config.rb | no | — | doc/ner.md | B | External CRF++ binary/gem; `#tokens` scan regex; reverse mode; model `BC2` not shipped |
| `Finder` (multi-instance lookup over TSV/Hash/file; `Finder::Match` entity) | ner/finder.rb | no | — | doc/ner.md | A | Normalizer or RegExpNER backends; tests need network (ensembl) |
| `PatternRelExt` (chunk-pattern relationship extraction over gdep chunks; token-trie of NP[...] patterns; slack on type != 'O') | ner/patterns.rb; share/patterns/drug_induce_disease | no | — | doc/ner.md | B | Requires Gdep extension (nlp) — transitively load-broken via LocalPersist |
| `Pubtator` (NCBI pubtator API POST, 3s rate limit, greek-normalized relocation) | ner/pubtator.rb | no | — | doc/ner.md | C | rest-client + network; uses Misc.greek_characters (path bug, ecosystem §7) |
| `Brat` (standoff T/R/# line parser → NamedEntity + Relationship; claims Brat install never used) | ner/brat.rb | no | — | doc/ner.md | A | 1 test with 0 assertions (unverified); drop the unused `Rbbt.claim Brat` |
| Java/JVM NERs: abner, banner, linnaeus, oscar3, oscar4, chemical_tagger | ner/{abner,banner,linnaeus,oscar3,oscar4,chemical_tagger}.rb; share/install/software/{ABNER,BANNER,Linnaeus,OSCAR3,OSCAR4,...} | partial — abner.rb:7-8 header only | header accurate | doc/ner.md (quarantine section) | C | rjb absent from environment; each claims its own jar install |
| `GNormPlus` (java subprocess, GNormPlusJava zip, config files, tmpdirs) | ner/g_norm_plus.rb; share/install/software/GNormPlus | no | — | doc/ner.md (quarantine) | C | Subprocess not rjb; heavy external model |

## 4. NLP

| concept | source files | documented? | correct? | target doc | tier | notes |
|---|---|---|---|---|---|---|
| `NLP` Gdep subprocess parsing (gdep_parse_sentences, gdep_chunks, merge_vp_chunks, NEW_LINE_MASK) | nlp/nlp.rb | no | — | doc/nlp.md | B | **Load-broken**: `extend LocalPersist` (nlp.rb:13) — module commented out in rbbt-util 6.0.5 |
| GdepToken / GdepChunk annotation types | nlp/nlp.rb:23-33 | no | — | doc/nlp.md | B | `extend Annotation` (scout-essentials) |
| gdep native extension path (`gdep_parse_sentences_extension`) | nlp/nlp.rb:122-146 | no | — | doc/nlp.md | B | `Gdep.so` require; used by gdep_chunk_sentences |
| `SpaCy` (tokens/chunks/segments/chunk_segments/dep_graph/chunk_dep_graph/paths/config) | nlp/spaCy.rb | no | — | doc/nlp.md | B | RbbtPython → ScoutPython; `config` reads undefined `targetconfig` (latent bug); depends on rbbt/network/paths (rbbt-dm) or scout-ai |
| `SpaCyToken` / `SpaCySpan` entities | nlp/spaCy.rb:180-194 | no | — | doc/nlp.md | B | annotation-driven (TOKEN_PROPERTIES) |
| Geniass sentence splitter (feature gen + native .so + subprocess variant + offset walker) | nlp/genia/sentence_splitter.rb | partial — provenance comment (:261) | accurate | doc/nlp.md | B | duplicate `event_extraction` def (:95 dead, :118 live) |
| OpenNLP sentence splitter (rjb + forked sentDetect with 5s watchdog) | nlp/open_nlp/sentence_splitter.rb | no | — | doc/nlp.md (quarantine) | C | rjb; model claim says `da-sent.bin` but URL is en-ud-ewt; kill -9 watchdog |

## 5. BOW / misc / relationship

| concept | source files | documented? | correct? | target doc | tier | notes |
|---|---|---|---|---|---|---|
| `BagOfWords` (words/bigrams/count/terms/features/weighted_features; String#words/bigrams) | bow/bow.rb | **yes** — module header (:4-10) + per-method comments | header accurate; 2 method comments wrong (C3 length filter, C4 stopwords provenance) | doc/bow.md | A | Only subsystem with real docs; fix the 2 errors when copying |
| `Dictionary` / `Dictionary::TF_IDF` (df/tf/idf/tf_idf/best/weights; term_limit) | bow/dictionary.rb | partial (via bow.rb header mention) | — | doc/bow.md | A | `limit-1` off-by-one (1 failing test); `Hash[*...]` reconstruction |
| `Dictionary::KL` (kl/best/weights pos-neg) | bow/dictionary.rb:118-188 | partial (via bow.rb header) | — | doc/bow.md | A | same epsilon hack as TF_IDF.best |
| `$stopwords` / `$greek` / `$inverse_greek` / wordlists claims | bow/misc.rb:4-36; share/wordlists/stopwords; share/text/greek.tsv | no | — | doc/bow.md + doc/assets.md | A | Dead-CNIO URL claim; greek 3-source duplication |
| `String#is_special?` heuristics (+ CONSONANTS from datadir) | bow/misc.rb:38-90 | **yes** — one-line docstrings per method | accurate | doc/bow.md | A | Consonant allowlist asset never shipped |
| `Misc.greek_characters` | text/misc.rb:1-5 | no | — | doc/bow.md | A | **path bug** `share.text.greek.tsv` (ecosystem §7); fix to `share.text["greek.tsv"]` |
| `Relationship` entity (`text`/`terms`/`type`; html) | relationship.rb:1-24 | no | — | doc/ner.md | A | String `term~term#type` encoding used by brat |

## 6. Assets, bins, build

| concept | source files | documented? | correct? | target doc | tier | notes |
|---|---|---|---|---|---|---|
| share data assets (wordlists/stopwords 1 line; text/greek.tsv 51 rows; rner/config.rb 51 loc; rnorm/cue_default 11; rnorm/tokens_default 88; patterns/drug_induce_disease 6) | share/** | no | — | doc/assets.md | A | 6 data assets; loaders are bow/misc.rb, text/misc.rb, rner.rb, cue_index.rb, tokens.rb, patterns.rb |
| share install scripts (12: ABNER, BANNER, Brat, ChemicalTagger, Gdep, GNormPlus, Geniass, Linnaeus, OSCAR3, OSCAR4, OpenNLP, StanfordParser) | share/install/software/* | no | — | doc/assets.md | B/C | StanfordParser claimed by nothing; helper fns (install_jar/get_pkg) from rbbt-util install rake, absent in scout |
| `bin/get_ppis.rb` | bin/ | no | — | README (quarantine note) | C | 5 missing requires; NOT shipped in gemspec files |
| Rakefile (jeweler + rdoc/roodi/rcov legacy) | Rakefile | self-describing | partially (homepage bug propagates to gemspec) | omit/replace | A | scout-text uses its own Rakefile |
| gemspec (deps rbbt-util/stemmer/json; 43 lib + 17 share files; 38 test_files) | rbbt-text.gemspec | **yes** — it IS documentation | mostly accurate; description has unsupported "document classification"; homepage wrong | README (feature list) | A | See Phase 2 G1-G10 |
| VERSION | VERSION | yes | accurate (1.6.0) | README | A | — |

## 7. Omission classification

Of the 40 implementation concepts above:

| classification | count | which |
|---|---|---|
| **genuinely undocumented** (no shipped doc at all) | 33 | everything except: BagOfWords header+methods, String#is_special?/arabic/downcase_first docstrings, Dictionary (via bow header), rnorm method docstrings, abner header, provenance comments (ngram, genia), gemspec/VERSION |
| **intentionally internal** (dead code / disabled lines that carry no claim) | 4 | segment/tsv.rb (whole file), transformed.rb dead `self.sort`, patterns.rb disabled require, genia/oscar4 commented-out lines |
| **documented elsewhere** (in a *different* rbbt gem, not shipped here) | 2 | Entity/Annotation/property DSL semantics (rbbt-util docs convention), `Misc.greek_characters` greek.tsv contents (share asset, uncommented) |
| **should-be-documented** (public API with zero docs and non-obvious contracts) | 12 | Document.define factory, Corpus persistence + claim semantics, TokenTrieNER trie/:PROCS/slack, Transformed restore stack, RangeIndex, Segment.split/align/relocate, Normalizer.select resolution order, Document docid digest, NER match contract, PatternRelExt grammar (`NP[...]`), greek transliteration sources, quarantine list (rjb/service files) |

Documented-vs-not totals: **7/40 documented** (bow.rb ×3 concepts, bow/misc docstrings,
rnorm docstrings, gemspec, abner/provenance headers), of which **4 fully accurate**;
33/40 have no shipped documentation.

## 8. Documentation debt to carry into the scout-text doc rewrite

Bugs that the docs must state explicitly (they change observable behavior):

1. **nlp.rb load breakage** — `extend LocalPersist` (nlp.rb:13) + `local_persist_dir`
   (nlp.rb:14, '/tmp/crap') must be deleted/replaced; affects nlp.rb, genia, patterns.
2. **`Document::Corpus.claim` is a reset, not a registry** — every `claim` wipes previous
   claims; only pubmed registers. scout-text: either fix to a hash merge or document
   single-namespace.
3. **Three inconsistent greek sources** — `bow/misc.rb $greek` (24 pairs),
   `share/text/greek.tsv` (51 rows, both cases), `$inverse_greek` (collapses eta/epsilon
   to "e"). Plus the `Rbbt.share.text.greek.tsv` dotted-path bug making
   `Misc.greek_characters` resolve to a directory chain. Pick one source of truth +
   `Scout.share.text["greek.tsv"]` + regression test.
4. **spaCy.config reads undefined `targetconfig`** (spaCy.rb:173) — NameError on the
   no-target branch.
5. **regexpNER `split_on_matches` dead branch** (regexpNER.rb:47) — recomputed chunks
   ignore prior matches.
6. **dictionary.rb off-by-one** — `slice(0, limit-1)` (dictionary.rb:98,180) returns
   limit-1 terms; test_dictionary has 1 failing assertion today.
7. **open_nlp model mismatch** — claims `da-sent.bin`, URL downloads an English ud-model
   (open_nlp/sentence_splitter.rb:10 vs :17); plus rjb dependency.
8. **`Misc.is_filename?` missing** — ngram_prefix_dictionary.rb:139 raises NoMethodError
   (its own test errors); needs a scout replacement.
9. **bin/get_ppis.rb broken requires** (5 missing) — quarantine, do not ship.
10. **`brat` test asserts nothing** — parser unverified; also drops the unused
    `Rbbt.claim Brat` install.
11. **genia duplicate `event_extraction`** (:95 dead vs :118 live).
12. **`to_entrez` Hash branch reads `@to_entrez`** (rnorm.rb:55) instead of the argument.
13. **test_helper teardown references nonexistent constant** — replace in doc/testing.md.
14. **Quarantine rationale** — 9 Tier C files (abner, banner, chemical_tagger, linnaeus,
    oscar3, oscar4, open_nlp, pubtator, pubmed) + g_norm_plus + bin/get_ppis: why they are
    excluded (rjb absent / network / stale URLs), and what a revival would need
    (each one's exact external chain is in inventory-ner.md and ecosystem §4).
15. **SimpleDSL vendoring note** — 92 loc from rbbt-util, MIT, no scout equivalent; blocks
    regexpNER/rnorm/rner ports (ecosystem §5).
16. **Entity/Annotation split across gems** — scout-gear (Entity, TSV, persist adapters)
    vs scout-essentials (Annotation, Misc, Resource); scout-text must require explicitly
    (ecosystem §9.3).

## 9. Suggested scout-text doc tree

- `README.markdown` — what scout-text is (from the *corrected* feature list), install,
  quarantine list pointer, asset map.
- `doc/segment.md` — SegID/Segment/geometry/align/relocate/RangeIndex/Transformed/Token/
  NamedEntity/SegmentAnnotation (concepts 1-18 of §1).
- `doc/corpus.md` — DocID/Document/define/define_multiple/Corpus/PubMed + claim semantics.
- `doc/ner.md` — NER contract, TokenTrieNER, RegExpNER, NGramPrefixDictionary, rnorm,
  Finder, PatternRelExt, Relationship, brat; quarantine appendix.
- `doc/nlp.md` — Gdep pipeline (post-fix), SpaCy, sentence splitters.
- `doc/bow.md` — BagOfWords, Dictionary::TF_IDF/KL, is_special?, greek transliteration.
- `doc/assets.md` — the 6 data assets + 12 install scripts and their loaders.
- `doc/testing.md` — the 38-test inventory (inventory-index.md §Tests) → which become
  scout-text seeds vs which stay infrastructure-only.
