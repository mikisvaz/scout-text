# Inventory: NER (`lib/rbbt/ner/*`, 16 files)

Source: `~/git/rbbt-text` @ HEAD `d6fc1d0ee50e7538ad8b294aed6eb24f9ecd1ffa` (read-only).
Tier legend: A = pure Ruby portable; B = external process/native ext but self-contained;
C = external service / needs Java(rjb) / broken.

---

## 1. `lib/rbbt/ner/NER.rb` (24 loc) — Tier A
`class NER` base with a single method `entities(text, protect = false, *args)` (6):
- `Segmented === text and not protect` → `match(text.split_segments(false), *args)` (12-14)
- `Segmented === text and protect` → `match(text.split_segments(true), *args)` (16-18)
- else `match(text, *args)` (19)
`match` is abstract (subclasses implement). Requires segment, named_entity, segmented (1-3).
Probe: ran test/rbbt/ner/test_NER.rb → 1 test, 1 assertion, PASSED.

## 2. `lib/rbbt/ner/token_trieNER.rb` (328 loc) — Tier A
Token-prefix-trie dictionary NER; the workhorse.
- `self.clean(token, stem = false)` (8): len>3 → downcase, `sub(/-/,'')`, optional `stemmer`
  (`stem`, `:double` → `stem.stem`) (13-19); len<=3 untouched (23-25). **Requires `stemmer` gem lazily
  (14).**
- `self.prepare_token(token, start, extend_to_token = true, no_clean = false, stem = false)` (28).
- `self.tokenize(text, extend_to_token = true, split_at = nil, ...)` (44): default split
  `/\s|(\(|\)|[-."':,;])/ `(45), iterative `text.match(split_at)` loop pushing pre_match + capture
  (48-53), accumulating start via `matchdata.end(0)`.
- `module EnumeratedArray` (62-94): `pos`, `last?`, `advance`, `back`, `next`, `peek`, `left?` —
  cursor over the token array.
- `class Code` (97-107): `[type, code] * ":"` string wrapper.
- `self.index_for_tokens(tokens, code, type = nil, slack = nil)` (109): recursive nested hash
  `{token => {...}, :END => [Code,...]}`; slack pro creates both branches (116-117).
- `self.merge(index1, index2)` (124): recursive trie merge, dedups :END by `to_s` (130), honors
  `write`/`read` (125, 140) so it works over a persisted TSV too.
- `self.process(index, hash, type = nil, slack = nil, split_at = nil, no_clean = false, stem = false)`
  (145): iterates a TSV/Hash (`through` or `each`, 150), name defaults to the key when values empty
  (154-156), skips names `< 2` chars (159), tokenizes names (161), builds sub-tries and merges in
  chunks of `hash.size/100` (147, 170-174).
- `self.follow(index, head)` (184): exact key else `index[:PROCS]` proc-keyed match (191-196) — this
  is how patterns.rb injects predicate tokens.
- `self.find(index, tokens, longest_match = true, slack = nil, first = true)` (213): recursive
  longest-match walk; `find_fail` (200) handles slack retry + `tokens.back`.
- `self.make_match(match_tokens, type, codes)` (244): rebuilds the matched string with original
  spacing (246-250), returns `NamedEntity.setup(match, :offset, :entity_type, :code, :type)` (253).
- `initialize(type = nil, file = nil, options = {})` (257): options `:longest_match, :no_clean,
  :slack, :split_at, :persist` (258-259) plus `:stem` (264); `@index = Persist.persist_tsv(file, nil,
  options, persist_options)` (269) with `:marshal` serializer (270) — so big lexicons persist to
  disk via scout-gear's Persist::TSV equivalent.
- `merge(new, type = nil)` (281): TokenTrieNER / TSV (with_monitor) / Hash / String(path →
  `TSV.open(new, :flat)`) (283-304).
- `match(text)` (307): tokenize or accept token array (308), loop `while tokens.left?` calling
  `find`, else `tokens.advance` (314-323).
- **Bug note**: `initialize` sets `@slack = slack` (260) — the second positional arg of
  `initialize` is `file`, so `TokenTrieNER.new(nil, slack_proc, {})` would set `file = slack_proc`;
  the working usage is `TokenTrieNER.new(type, file, options)` with `:slack` in options
  (258-259 pulls it via `Misc.add_defaults`). patterns.rb:112 passes slack via options attr, fine.

Probes:
- `TokenTrieNER.new(nil, {}, {})` + merge a flat TSV `{"gene1"=>["TP53","BRCA1"]}` type "Gene" →
  `match("The TP53 gene and BRCA1 protein")` → `["TP53","BRCA1"]`; index keys `["tp53","brca1"]`.
- `match("The TP53 gene")` → offset 4, `range 4..7`, `code ["gene1"]`, `entity_type "Gene"`.
- 26 assertions in test/rbbt/ner/test_token_trieNER.rb PASS locally (pure Ruby + TSV).

## 3. `lib/rbbt/ner/regexpNER.rb` (104 loc) — Tier A
`class RegExpNER < NER; include SimpleDSL` (4-5). Requires `rbbt/util/simpleDSL` (2) —
**unported helper; 92-loc file in rbbt-util that must be vendored** (see inventory-index.md).
- `self.match_regexp(text, regexp, type = nil)` (7): loop `text.match(regexp)`; named captures →
  code `"k=v;k2=v2"` (16); positional captures → uses capture 1 as the entity (23-24); plain →
  whole match (30). Offsets accumulate via `start +=` (21, 27, 35).
- `self.match_regexp_list(text, regexp_list, type = nil, split_on_matches = false)` (42): **line 47
  `chunks = Segment.split(text, [])` unconditionally overwrites the split_on_matches computation on
  line 46** — dead option / latent bug.
- `self.match_regexp_hash(text, regexp_hash, split_on_matches = false)` (57): per type → list.
- `initialize(regexps = {})` → `@regexps` array of pairs (76-78).
- `token_score(*args)` → 1 (80) — duck-types the Normalizer API for Finder.
- DSL: `__define_regexp_hook` / `define_regexp` (88-90, loads a config file), `add_regexp` (92).
- `match(text)` (96): match_regexp_hash then re-setup as NamedEntity with `:code => m.code || m`
  (99) — note `:type` (not entity_type) is set here.
Probe: hash form `RegExpNER.new("Gene"=>[/TP53|BRCA\d/])` → `match("The TP53 gene and BRCA1 protein")`
→ `["TP53","BRCA1"]`; DSL form needs a config *file* path (passing a String name raises
`SimpleDSL::ConfigFileMissingError` — verified). test_regexpNER.rb: 7 tests / 29 asserts PASS.

## 4. `lib/rbbt/ner/rner.rb` (229 loc) — Tier B (external CRF++)
Two classes: `NERFeatures` (feature/template generator, pure Ruby + SimpleDSL) and `NER`
(the CRF++ tagger wrapper).
- `NERFeatures.tokens(text)` (9): the CRF-oriented tokenizer regex (10-16).
- `define(name, *args, &block)` (23): regex default `/#{name}s?/i`; raises `"Wrong format"` (25).
- `initialize(file = nil, reverse = false, &block)` (34): default config
  `Rbbt.share.ner['config.rb'].find` (40) → **share/rner/config.rb is required at runtime**.
- `window`/`context`/`direction` DSL (49-71); `features(word)` (73); `template(window)` (96)
  emits CRF++ template text `U<feat>: %x[0,i]` + `B` (102-114).
- `text_features(text, positive = nil)` (118) / `tagged_features(text, mentions)` (131) — builds
  training rows; label coding 0/1/2 (124).
- `train(features, model)` (153): writes a temp template and **shells out**
  `system "#{Rbbt.datadir}/third_party/crf++/bin/crf_learn ..."` (157-158) → external CRF++ install.
- `class NER#initialize(model = nil)` (167): `require 'CRFPP'` fallback
  `File.join(Rbbt.datadir, 'third_party/crf++/ruby/CRFPP')` (169-172); default model
  `Rbbt.datadir + '/ner/model/BC2'` (174) — **not shipped in share/**, so a model must be produced.
- `extract(text)` (181): CRF++ tagger round-trip, label state machine 1/2/0 building mentions
  (198-216), `is_special?` heuristic gating (205), reverse re-joining (220-222).
Test test/rbbt/ner/test_rner.rb: 16 asserts; **LoadError locally** (its require path
`'../../test_helper'` misses `.rb`), i.e. the file itself is untested here.

## 5. `lib/rbbt/ner/rnorm.rb` (186 loc) + `rnorm/cue_index.rb` (80) + `rnorm/tokens.rb` (226) — Tier A (needs Entrez only for one scorer)
`class Normalizer` — dictionary-based mention normalizer (gene-name → id).
- `self.get_best(values, min)` (14): max-score ties above min, else [].
- `token_evaluate` / `token_score(code, mention)` (21-42): fast paths 100 exact / 90 ci / 80
  no-space (30-38), else `token_evaluate`; returns best `[value, name]`.
- `entrez_score(candidates, text, to_entrez = nil)` (49): **requires `rbbt/sources/entrez`**
  (line 5) → rbbt-sources gem + network (Entrez.get_gene, 63). Only used when `text` is given and
  >1 candidate remains (152-153).
- `appearence_order(candidates, mention)` (76): synonym-list position heuristic.
- `initialize(lexicon, options = {})` (106): TSV/Array/path → flat unnamed TSV (107-119); note
  `:defaul_value` typo at 112 (harmless, rbbt-util ignores unknown keys); `use_keys` adds the key as
  its own synonym (121-123); builds `CueIndex` (125-126) with `options[:max_candidates]`;
  `Tokenizer.new(options[:file])` (129) defaults to `share/rnorm/tokens_default` via
  tokens.rb:167.
- `match(mention)` (132) → `@index.match`; `select(candidates, mention, text = nil, options = {})`
  (136): defaults `:threshold 0, :max_candidates 20, :max_entrez 10, :keep_matches false` (137);
  aborts if `candidates.empty?` or `> max_candidates` (141-142); filters score ≤ threshold (145);
  entrez disambiguation only if `best_codes.length > 1 and text` (152).
- `resolve(mention, text = nil, options = {})` (179): match + select.

### `rnorm/cue_index.rb`
`class CueIndex; include SimpleDSL` (5-6). `LexiconMissingError` (8) raised when a cue config is
absent. `load(tsv, max_candidates = 20)` builds `{cue => [codes]}` from each synonym using the cue
definitions (equal/standard/cleaned/special/numbers/words — from `share/rnorm/cue_default`);
`match(mention)` (…) returns candidate codes for the first cue that hits, flattened.

### `rnorm/tokens.rb`
`class Tokenizer; include SimpleDSL` (7-8).
- `@@ignore_case` class toggle (11-19).
- `Operation` (22-77): comparisons `same/diff/common/distinct/miss/extr` scored per token type via
  `method_missing` capturing `token_type` + value (34-39), `eval(list1, list2)` (41).
- `Custom` (79-100): `compare.<type> do |l1,l2| ... end`.
- `Transform` (102-122): `transform.<type>` block or symbol; rewrites token pairs.
- DSL hooks `define_tokens`/`define_comparisons`/`main` (126-158); `initialize` loads
  `Rbbt.share.rnorm.tokens_default.produce` (167) — **share/rnorm/tokens_default is load-bearing**.
- `tokenize(word)` (176-187): roman-numeral tail split, number split, camelCase splits, greek
  prefix/suffix splitting via `$greek`/`$inverse_greek` globals from `rbbt/bow/misc` (174-175) —
  **hard dependency on bow/misc globals**.
- `type/token_types` (190-206), `evaluate_tokens` (210), `evaluate(mention, name)` (216-225).
Probes: test_rnorm.rb (10 asserts) and rnorm/test_tokens.rb (1) PASS locally.

## 6. `lib/rbbt/ner/finder.rb` (64 loc) — Tier A (+data)
`class Finder` — multi-lexicon lookup facade.
- `Finder::Match` entity (7-14): `annotation :format, :namespace, :score`.
- `Finder::Instance` (16-47): path/TSV/Hash → `Normalizer` (TSV/path) or `RegExpNER` (Hash); captures
  `tsv.namespace` / `key_field` as format (20-33).
- `find(name)` (59-63): concatenates results across instances.
Probe: test_finder.rb requires `rbbt/sources/organism`/`kegg` and hits ensembl biomart over the
network (failed here: `OpenURLError ... biomart/martservice`) — the class itself is pure Ruby.

## 7. `lib/rbbt/ner/patterns.rb` (134 loc) — Tier B (needs Gdep)
`class PatternRelExt` — chunk-pattern relation extraction over Gdep parse output.
- `simple_pattern(sentence, patterns, type = nil)` (11): RegExpNER over the transformed sentence.
- `transform_key(key)` (23): converts pattern keys to Procs — `[entity:...]` (25), `[code:...]`
  (31), `[stem:...]` (37, uses `stemmer`), bare `[...]` (42, uses `chunk.parts`); else the key.
- `transform_index` (52) collects Procs under `:PROCS` (59-60) — feeding TokenTrieNER.follow.
- `initialize(patterns, slack = nil, type = nil)` (91): patterns Hash/TSV/Array/String (92-99);
  `Token.tokenize(v, /(NP\[[^\]]+\])|\s+/)` (107); `prepare_chunk_patterns` (111); default slack
  `Proc.new{|t| t.type != 'O'}` (112).
- `match_chunks(chunks)` (115) → `match.extend Relationship` (117) — **requires
  lib/rbbt/relationship.rb** (the Annotation-based one), NOT segment/relationship.rb.
- `match_sentences(sentences)` (121): `NLP.gdep_chunk_sentences` (122) → Gdep native extension;
  `Segment.index` + `Segmented.setup` per chunk (125-127).
Data: `share/patterns/drug_induce_disease` (22 lines, NP[...]/VP[...]/NTG[...] chunk patterns).
Test: test_patterns.rb LoadError (NLP::LocalPersist missing in rbbt-util 6.0.5 — see
inventory-nlp.md).

## 8. `lib/rbbt/ner/brat.rb` (30 loc) — Tier A
`module Brat`: `Rbbt.claim Rbbt.software.opt.Brat, :install, "https://github.com/nlplab/brat.git"`
(4) — **claims an install but `load` never uses it**; load is a pure text parser.
`self.load(file)` (6): TSV.traverse over a .ann file; `T` lines → NamedEntity (15), `#` comment
lines attach `code` to the referenced entity (17-18), `R` lines → `Relationship.setup([tf,tg]*
"~"+"#"+type, :terms, :type)` (24). Requires `rbbt/relationship` (2).
Test: test_brat.rb runs but has **0 assertions**.

## 9. `lib/rbbt/ner/pubtator.rb` (66 loc) — Tier C (network)
`module Pubtator`; `PUBTATOR_URL = "https://www.ncbi.nlm.nih.gov/research/pubtator-api/publications/
export/pubtator"` (7). `self.pubtator_entities(pmids, concepts = ['gene'], alignments = nil)` (9):
- chunks pmids by 1000 (15) with a ≥3s throttle between calls (17-22),
- `RestClient.post(PUBTATOR_URL, {pmids:, concepts:}.to_json, json headers)` (25) →
  **`rest-client` gem + NCBI network**,
- parses `pmid|t|title` / `pmid|a|abstract` lines (28-31) and tab annotation lines (33-36) into
  NamedEntity,
- optional `alignments` re-anchoring: `Misc.greek_characters` masking (47-48) +
  `Segment.relocate(entity, text, alignment, 10)` (51), failures logged low and skipped (53-55).
Test: test_pubtator.rb requires corpus/pubmed → network.

## 10. `lib/rbbt/ner/ngram_prefix_dictionary.rb` (163 loc) — Tier A w/ RubyInline
`class NGramPrefixDictionary < NER` (11), "adapted from Ashish Tendulkar".
- `STOP_LETTERS`/`STOP_LETTER_CHAR_VALUES`/`LETTER_REGEXP` (12-14).
- **`inline do |builder| ... end` (16-44): RubyInline C extension** (`require 'inline'`, line 7) with
  `is_stop_letter` and `fast_start_with` (raw memcmp prefix test + boundary check).
- `process_stream`/`process_hash` (46-81): build `{3-gram => [[name, code], ...]}`.
- `self.match(index, text)` (84): scan by stop letters, byte offsets (98), C-accelerated prefix
  test (106).
- `initialize(file, type = nil, case_insensitive = false)` (128): TSV/Hash, Path, filename
  (`Misc.is_filename?` — **NoMethodError in the installed rbbt-util**, verified by running
  test_ngram_prefix_dictionary.rb → 1 error), StreamIO.
- `match(text)` (151): rebuilds the original casing when case_insensitive (157).
Port: replace the two C functions with plain Ruby (they are 10 lines of logic) → Tier A.

## 11-16. The Java/rjb six — Tier C (rjb NOT installed here; `gem list` has no rjb)
All follow the same shape: `require 'rjb'` + `Rbbt.claim Rbbt.software.opt.X, :install, <recipe>`
+ `Rjb::load`/`Rjb::import` + a class-method match. Exact chains:

| file | loc | claim / install | java classes imported | notes |
|---|---|---|---|---|
| `ner/abner.rb` | 59 | `share/install/software/ABNER` (jar from `pages.cs.wisc.edu/.../abner.jar`) | `abner.Tagger` | `match(text)` returns mentions w/ offsets; `entities` wraps it |
| `ner/banner.rb` | 88 | `share/install/software/BANNER` (sourceforge zip + javac build + gene_model.bin) | `banner.tagging.TaggedDocument`, `banner.tokenization.*` | builds NamedEntity with `entity_type 'GENE'`, docid |
| `ner/linnaeus.rb` | 39 | `share/install/software/Linnaeus` (tarball + species-proxy entity pack) | `se.lth.cs.nlp.linnaeus.*` | `entity_type "Organism"`, score = best_prob |
| `ner/oscar3.rb` | 69 | `share/install/software/OSCAR3` | `uk.ac.cam.ch.wwmm.oscar3.*` | chemistry CE |
| `ner/oscar4.rb` | 62 | `share/install/software/OSCAR4` (maven jar w/ deps) | `uk.ac.cam.ch.wwmm.oscar4.*` | chemistry CE |
| `ner/chemical_tagger.rb` | 36 | `share/install/software/ChemicalTagger` (downloads jar, then **compiles a Java helper class `RbbtChemicalTagger` inline** and jars it in) | the compiled helper | `NamedEntity.setup mention, offset, "Chemical Mention", nil, nil` (positional!) |

What a port/quarantine needs: `rjb` gem + a JVM + the jars (most URLs are 2010-era and likely dead —
e.g. sourceforge banner 0.2, oscar3-a5). None of these can load in this environment
(`cannot load such file -- rjb`, verified for abner via test_annotation.rb's transitive require).

## 17. `lib/rbbt/ner/g_norm_plus.rb` (111 loc) — Tier B (Java subprocess, NOT rjb)
`module GNormPlus`; `Rbbt.claim Rbbt.software.opt.GNormPlus, :install, share/install/software/GNormPlus`
(6) → `prepare_pkg` of the NCBI GNormPlusJava.zip. `self.match(text, persistence = nil, &block)` runs
the java tool through `CMD.job`/`CMD.cmd` (subprocess), parses the tab output into NamedEntities,
supports caching via `persistence`. No rjb anywhere (verified earlier: the file's only requires are
rbbt-util/segment/named_entity).
Test test_g_norm_plus.rb: 4 asserts, requires the built software (not present).

## 18. `lib/rbbt/ner/finder.rb` — see §6.

## Test matrix (run locally, `ruby -Ilib -Itest`, rbbt-util 6.0.5 shim)
| test | result |
|---|---|
| test_NER.rb | PASS (1/1) |
| test_regexpNER.rb | PASS (7 tests / 29 asserts) |
| test_token_trieNER.rb | PASS (9/26) |
| test_rnorm.rb, rnorm/test_tokens.rb | PASS (5/10, 1/1) |
| test_brat.rb | runs, 0 assertions |
| test_patterns.rb | LoadError `NLP::LocalPersist` (nlp.rb:13) |
| test_ngram_prefix_dictionary.rb | 1 error: `Misc.is_filename?` NoMethodError |
| test_rner.rb | LoadError (bad require path `'../../test_helper'`) |
| test_abner/banner/linnaeus/chemical_tagger/oscar3(4) | `cannot load such file -- rjb` |
| test_g_norm_plus.rb | needs built GNormPlus software |
| test_pubtator.rb | network (NCBI) |
| test_finder.rb | network (ensembl biomart) via rbbt-sources |
