# Ecosystem attribution — where every external symbol rbbt-text depends on is implemented

Generated 2026-08-23 for the rbbt-text → scout-text port. Source: `~/git/rbbt-text` @
`d6fc1d0` (read-only). Attributee gems as installed (GEM_HOME `~/.rvm/gems/ruby-3.3.1`):

| gem | version | lib root |
|---|---|---|
| scout-essentials | 1.9.0 | `lib/scout/` |
| scout-gear | 10.12.2 | `lib/scout/` (TSV, Entity, KnowledgeBase, workflow, persist adapters) |
| scout-rig | 0.2.6 | `lib/scout/python*` (ScoutPython) |
| scout-ai | 1.2.6 | `lib/scout/network/` (Paths, entity) |
| rbbt-util | 6.0.5 | a **shim**: `lib/rbbt/*` mostly `Rbbt.require_instead 'scout/...'` onto the scout gems |
| rbbt-dm | 1.3.1 | `lib/rbbt/network/paths.rb` |
| rbbt-sources | 3.4.1 | `lib/rbbt/sources/{entrez,pubmed}.rb` |
| external | — | stemmer 1.0.1, pycall 1.5.2, tokyocabinet 1.32.0, rest-client; rjb NOT installed |

Usage counts from `grep -rn "\bSYM\b" lib/` (rbbt-text lib/, 43 files): Rjb 29, Open 24,
Entity 22, Misc 21, TSV 18, Log 18, TmpFile 8, Persist 5, SimpleDSL 4, Segmented 3,
RbbtPython 3, Path 2, TokyoCabinet 1, StreamIO 1, RestClient 1, FixWidthTable 1.

Classification legend: **implemented-here** (rbbt-text itself) · **scout-essentials** ·
**scout-gear** · **scout-rig** · **scout-ai** · **external gem** · **rbbt-repo** (stays in
the rbbt world; not ported by scout-text) · **needs-vendoring** (must be copied into
scout-text) · **unavailable** (nowhere in the target stack — port must avoid or reimplement).

## 1. Core Entity/annotation DSL

| symbol | used in (rbbt-text file:line) | implemented in | class | porting note |
|---|---|---|---|---|
| `Entity` (module, `extend Entity`) | segment.rb:6,50; document.rb:5,55; segment/annotation.rb:5,34; segment/named_entity.rb:5; ner/finder.rb:8; nlp/spaCy.rb:181,189 | scout-gear `lib/scout/entity.rb:8` (module Entity), re-exported by the rbbt-util shim `rbbt/entity.rb` (`Rbbt.require_instead 'scout/entity'`) | **scout-gear** (via rbbt-util shim) | API is compatible (`extend Entity`, `setup`, `property`, `annotation`); scout-text should require `scout-gear`'s Entity directly |
| `property` DSL | segment.rb:33,42,67,73; document.rb:34,39,65; segment/annotation.rb:22,28,39,51,57; document/annotation.rb:6,23,27,31,35,37,41,45,49,55,81,85,89,93,95,99,103,107 | scout-gear `lib/scout/entity.rb` (property/annotation defined next to `module Entity`) | **scout-gear** | `:single`/`:multiple`/`:both` arity modes used by document.rb:39 and document/annotation.rb:55 — verify these modes survive in scout-gear's Entity (they exist in the rbbt-util shim path) |
| `Annotation` (module) + `self.annotation` | nlp/nlp.rb:24,30 (GdepToken/GdepChunk `extend Annotation`, `self.annotation :num, :lemma...`); relationship.rb:4; segment/segmented.rb (via includes) | scout-essentials `lib/scout/annotation.rb:5` (`module Annotation`, `self.extended(base)` at :22) | **scout-essentials** | Straight swap `extend Annotation` → same; the `#===Annotation` marker convention is rbbt-util doc-only |
| `SegmentAnnotation` (rbbt-text's own) | segment/annotation.rb:34-60; included by segment/named_entity.rb:7, nlp/spaCy.rb:182,190 | rbbt-text itself (`lib/rbbt/segment/annotation.rb`) | **implemented-here** | Port as scout-text `SegmentAnnotation` including scout's `Segment` |
| `annotation_values` hash access | document.rb:17 (`corpus_path`), segment/named_entity.rb:12 | scout-gear Entity (`annotation_values` defined with Entity) | **scout-gear** | Keep the pattern for defaults (`annotation_values[:corpus] || DocID.default_corpus`) |
| `Entity.formats` / `Entity.formats.include?` | segment/named_entity.rb:45-48 (`NamedEntity#entity`) | scout-gear `lib/scout/entity.rb` (formats registry); the "Entity::FORMAT" tables live in rbbt-* source gems, NOT in scout-text | **scout-gear** + **rbbt-repo** | The `entity` method only works when some rbbt source gem registered a format; in scout-text it degrades to returning the code string. Document as optional |

## 2. Persistence

| symbol | used in | implemented in | class | porting note |
|---|---|---|---|---|
| `Persist.persist(name, type, options){}` | segment/range_index.rb:13 (`Persist.persist("Segment_index", :fwt, ...)`) | scout-essentials `lib/scout/persist.rb:32` (`def self.persist`) | **scout-essentials** | Same signature; `:fwt` engine name must exist on the scout side (see FixWidthTable below) |
| `Persist.open_tokyocabinet(path, write, serializer, type)` | document/corpus.rb (persist_corpus/document) | scout-gear `lib/scout/persist/tsv.rb` (tokyocabinet adapter, `persist_tsv` :72) — requires the `tokyocabinet` gem (installed 1.32.0) | **scout-gear** + **external gem** | rbbt-util 6.0.5's own `rbbt/persist.rb` has `LocalPersist` and most machinery commented out (:520-560) — the live code path is scout's. Keep the TC dependency explicit in scout-text's gemspec |
| `Persist.persist_tsv(file, nil, options, persist_options)` | ner/token_trieNER.rb:269 | scout-gear `lib/scout/persist/tsv.rb:72` | **scout-gear** | First arg is the "input digest source"; `data.serializer = :marshal` (trieNER :270) needs the adapter's serializer hook |
| `FixWidthTable.get / add_range / []` | segment/range_index.rb:23-25 (`FixWidthTable.get :memory, value_size, true`; `fwt.add_range index_data`) | scout-gear `lib/scout/persist/engine/fix_width_table.rb` (`class FixWidthTable` :1, `.get` :58, `add_range` :151, `get_range` :187, `get_point` :234); TSV adapter wraps it at `lib/scout/persist/tsv/adapter/fix_width_table.rb:1-40` | **scout-gear** | Range-index port is therefore nearly free: same engine, `extend Segment::RangeIndex` pattern works as-is. Note scout's engine also offers `add_range_point` (:141) and `get_range(pos, return_idx)` |
| `Persist::MEMORY`/write-toggle (`index.write?/read/write`) | token_trieNER.rb:125,140 | scout-essentials `lib/scout/persist.rb` (read/write toggling) | **scout-essentials** | `merge` in trieNER toggles write/read on a Persisted TSV — scout Persist supports the same toggle |
| `TokyoCabinet::HDB` | token_trieNER.rb:191 (`not TokyoCabinet::HDB === index`) | external gem `tokyocabinet` 1.32.0 | **external gem** | Guard stays; it discriminates persisted (TC-backed) vs in-memory trie indexes |

## 3. TSV

| symbol | used in | implemented in | class | porting note |
|---|---|---|---|---|
| `TSV.open(path, opts)` | ner/rnorm.rb:118, ner/finder.rb:30, token_trieNER.rb:298, ner/brat.rb:10 (TSV.traverse), segment/tsv.rb (dead) | scout-gear `lib/scout/tsv/open.rb` | **scout-gear** | `:type => :flat`, `:unnamed => true` both exist in scout TSV |
| `TSV.setup(obj, opts)` | rnorm.rb:112 | scout-gear `lib/scout/tsv.rb` | **scout-gear** | `TSV.setup(lexicon, :fields => [], :type => :flat, :unnamed => true, :defaul_value => [])` — note the typo'd `:defaul_value` (sic, missing t); check scout TSV tolerates unknown keys |
| `TSV#add_field(&block)` | rnorm.rb:113 | scout-gear TSV (`add_field` in `lib/scout/tsv/attach.rb` family) | **scout-gear** | Used to append the key as a "Term" column; straightforward |
| `TSV#process(field){}` | rnorm.rb:121 | scout-gear TSV process | **scout-gear** | Used for `use_keys` option |
| `TSV.traverse` | brat.rb:10 | scout-gear `lib/scout/tsv/open.rb:93` (`traverse`) | **scout-gear** | `:type => :array` traversal for brat line parsing |
| TSV instance attrs `unnamed=`, `namespace`, `key_field`, `with_unnamed`, `with_monitor`, `through`, `chunked_values_at`, `monitor=` | rnorm.rb:109; finder.rb:21,23,31,32; token_trieNER.rb:150,288,299; ngram_prefix_dictionary.rb:67-69 | scout-gear TSV (all present; `chunked_values_at` in `lib/scout/tsv/*`) | **scout-gear** | `with_monitor` is an rbbt-era nicety — verify scout TSV keeps it, else drop the progress log |

## 4. Resource / Rbbt.claim / share / software / pkgdir

| symbol | used in | implemented in | class | porting note |
|---|---|---|---|---|
| `Rbbt.claim(path, :install, file_or_url)` | nlp/nlp.rb:19 (Gdep); nlp/genia/sentence_splitter.rb:5 (Geniass); nlp/open_nlp/sentence_splitter.rb:7,10; ner/brat.rb:4; ner/abner.rb:11; ner/banner.rb; ner/linnaeus.rb; ner/oscar3.rb:7; ner/oscar4.rb; ner/chemical_tagger.rb:7; ner/g_norm_plus.rb:7-10 (block form) | scout-essentials `lib/scout/resource/produce.rb:6` (`Resource#claim(path, type, content=nil, &block)`) — the rbbt-util shim `rbbt/resource.rb` is `Rbbt.require_instead 'scout/resource'` | **scout-essentials** | `Scout.claim` exists (probe: `Scout.respond_to?(:claim) == true` after `require "scout-essentials"`). Rename `Rbbt.claim` → `Scout.claim` |
| `Rbbt.share.<sub>` (data assets) | bow/misc.rb:4,6 (wordlists); text/misc.rb:3 (share.text.greek.tsv); ner/rnorm/tokens.rb:167 (share.rnorm.tokens_default); ner/rnorm/cue_index.rb:17 (share.rnorm.cue_default); ner/rner.rb:40 (share.ner['config.rb']); + all the `Rbbt.share.install.software.*.find` reads in the claim lines above | scout-essentials Resource + `lib/scout/resource/scout.rb` (`module Scout; extend Resource; self.pkgdir = 'scout'; end`) | **scout-essentials** | Probe: `Scout.share.text["greek.tsv"]` → Path (`find` → `~/.scout/share/text/greek.tsv`). **`Scout.share.text.greek.tsv` is WRONG** — method_missing joins as subdirs (`share/text/greek/tsv`), same trap as on the rbbt side. Ported code must use `Scout.share.text["greek.tsv"]`. The original `text/misc.rb:3` has exactly this bug shape and only "works" because `Misc.greek_characters` is used through methods that don't call `.find` — see §8 probe |
| `Rbbt.software.opt.<Name>` | same claim lines (`.produce.find`, `produce.ruby[...]`, `produce.lib`) | scout-essentials `lib/scout/resource/software.rb` (`Resource.install` :7, `set_software_env` :99) | **scout-essentials** | `Rbbt.software` → `Scout.software`; the install-script helper functions (`install_jar`, `get_pkg`, `uncompress_pkg`, `pre_cmd`, `$OPT_DIR`...) come from rbbt-util's install rake helpers, **not** shipped — scout's `Resource.install` parses the script differently. Each `share/install/software/*` script needs re-validation (12 scripts) |
| `Rbbt.pkgdir / Rbbt.etc / Rbbt.datadir / Rbbt.tmp` | bow/misc.rb:40 (`Rbbt.datadir`), g_norm_plus.rb, corpus defaults | scout-essentials `lib/scout/resource/path.rb` (pkgdir etc.); `Scout.pkgdir == "scout"` | **scout-essentials** | `Rbbt.datadir/wordlists/consonants` (bow/misc.rb:40-42) → `Scout.data/wordlists/consonants` — that asset is NOT shipped in rbbt-text's share (17 files don't include it), so `CONSONANTS` stays empty unless we vendor a consonant list |
| `Path` objects + `find/produce/produce_and_find` | cue_index.rb:18; tokens.rb:168; spaCy.rb (no Path use) | scout-essentials `lib/scout/path.rb` (+ `path/find.rb`) | **scout-essentials** | Same API (`find`, `find_with_extension`, `produce`, `read`) — probe listed them on `Scout.share` |

## 5. Util layer (rbbt-util shim → scout-essentials)

| symbol | used in | implemented in | class | porting note |
|---|---|---|---|---|
| `Misc.add_defaults` | rnorm.rb:137; token_trieNER.rb:258; finder.rb:29 | scout-essentials `lib/scout/misc/format.rb` (Misc.add_defaults); shim relay `rbbt/util/misc/refactor.rb:20` | **scout-essentials** | Same 2-arg form |
| `Misc.process_options` | rnorm.rb:138 | shim `Rbbt.relay_module_method Misc, :process_options, IndiferentHash, :process_options` (refactor.rb:20) | **scout-essentials** (IndiferentHash#process_options) | Consider rewriting call sites to `IndiferentHash.process_options` |
| `Misc.pull_keys` | token_trieNER.rb:268 | scout-essentials `lib/scout/misc/` (options helpers) | **scout-essentials** | Used to extract `:persist` sub-options |
| `Misc.digest` / `Misc.obj2digest` | document.rb:59 (`Misc.digest(self)`); segment/annotation.rb:52 (`Misc.obj2digest(self.info)`) | scout-essentials `lib/scout/misc/digest.rb` (`digest_str` :4, `digest` :53, `file_md5`); `obj2digest` is a **shim alias** (`Rbbt.relay_module_method Misc, :obj2md5, Misc, :digest` refactor.rb:17); `grep obj2digest` in scout-essentials → not defined | **scout-essentials** (digest) / `obj2digest` **unavailable as such** | Replace `Misc.obj2digest` with `Misc.digest_str`/`Misc.digest`. Verify `Misc.digest(self)` on an annotated String still digests content only (DocID digest semantics) |
| `Misc.to_utf8` | nlp/open_nlp/sentence_splitter.rb:69 | scout-essentials `lib/scout/misc/encoding.rb` | **scout-essentials** | Trivial |
| `Misc.in_dir` | nlp/genia/sentence_splitter.rb:189; nlp/nlp.rb:126 | scout-essentials `lib/scout/misc/filesystem.rb` | **scout-essentials** | Used to cd for native lib loading |
| `Misc.chunk(list, n){}` | ner/pubtator.rb:15 | scout-essentials `lib/scout/misc/` (chunk exists as `Misc.chunk`) | **scout-essentials** | Batch 1000 PMIDs per POST |
| `Misc.greek_characters` | text/misc.rb:1-5 (the definer), used by ner/pubtator.rb:47 | rbbt-text itself (`lib/rbbt/text/misc.rb`) | **implemented-here** | Port; also fix the `Rbbt.share.text.greek.tsv` path bug (see §4/§8) |
| `Misc.fingerprint` | segment/transformed.rb:150 | scout-essentials `lib/scout/log/fingerprint.rb` | **scout-essentials** | Error message only |
| `Misc.is_filename?` | ner/ngram_prefix_dictionary.rb:139 | **NOT FOUND in scout-essentials/scout-gear/scout-rig/scout-ai** (`grep -rln "is_filename?"` → none); in rbbt-util it is only inside the commented `LocalPersist` block | **unavailable** | The file's own test fails with `undefined method 'is_filename?' for module Misc` — replace with a simple `String === file && File.exist?(file)` check or scout's `Misc.is_filename?` if added later |
| `Misc.hash2md5` (internal) | — | shim internal | **scout-essentials** | n/a for port |
| `Open.read/write/open/mkdir` | nlp/open_nlp/sentence_splitter.rb:65; ner/g_norm_plus.rb:53-62; bow/misc.rb:41; brat.rb via TSV | scout-essentials `lib/scout/open.rb` (+ `open/`) | **scout-essentials** | Same API |
| `Open.write(fin, ...)` re-open semantics | genia/sentence_splitter.rb:259-260 | scout-essentials `lib/scout/open.rb` | **scout-essentials** | Keep |
| `TmpFile.tmp_file / with_file` | nlp/nlp.rb:102; genia:254-255; open_nlp:42; rner.rb:154; spaCy.rb:167 | scout-essentials `lib/scout/tmpfile.rb` | **scout-essentials** | Same API |
| `CMD.cmd("...")` | nlp/nlp.rb:104 (gdep); genia:256 (geniass); spaCy.rb:169 (`CMD.cmd(:spacy, "init fill-config ...")`) | scout-essentials `lib/scout/cmd.rb` | **scout-essentials** | scout's CMD has `cmd(bin, command, options)` form; `CMD.cmd(:spacy, "init ...")` maps fine. Note `spaCy.config` then reads an undefined `targetconfig` (latent bug) |
| `Log.debug/low/warn/severity` | token_trieNER.rb:284-303; transformed.rb:109,172; ngram:133-148; nlp.rb:158 | scout-essentials `lib/scout/log.rb` (+`log/color.rb`) | **scout-essentials** | Same API |
| `IndiferentHash` | only indirect via Misc.process_options | scout-essentials `lib/scout/indiferent_hash.rb` | **scout-essentials** | n/a direct |
| `SOPT` | — (not used in rbbt-text lib; bin/get_ppis.rb uses SOPT but bin is unshipped/broken) | scout-essentials `lib/scout/simple_opt.rb` | **scout-essentials** | Only relevant if get_ppis is ever resurrected |
| `StreamIO` | ngram_prefix_dictionary.rb:141 (`when StreamIO === file`) | scout-essentials `lib/scout/concurrent_stream.rb` (ConcurrentStream; StreamIO historically in `rbbt/util/open`) | **scout-essentials** | `grep "class StreamIO"` finds nothing in scout; check whether scout renamed it — if absent, replace with `ConcurrentStream === file || file.respond_to?(:gets)` |
| `NamedArray` | document/corpus.rb (annotation arrays) | scout-essentials `lib/scout/named_array.rb` | **scout-essentials** | Straight |
| `LocalPersist` | nlp/nlp.rb:13 (`extend LocalPersist`, `self.local_persist_dir = '/tmp/crap'`) | **commented out in rbbt-util 6.0.5** (`rbbt/persist.rb:520-560` whole module is comments) | **unavailable** | Root cause of the nlp.rb load breakage (NameError on require). Port must delete these 2 lines; `local_persist` call at nlp.rb:103 then needs scout's `Persist` + a cache dir, or just `Persist.persist(..., :memory)` |
| `SimpleDSL` | ner/regexpNER.rb:5 (include); ner/rnorm/tokens.rb:1,8; ner/rnorm/cue_index.rb (require rbbt/util/simpleDSL); ner/rner.rb:4,7 | **rbbt-util** `lib/rbbt/util/simpleDSL.rb` (92 loc, live code, NOT a shim — `grep simpleDSL` across all scout gems → no match) | **needs-vendoring** | Biggest single vendoring item. Copy `simpleDSL.rb` into scout-text (license-compatible: same author, MIT) or reimplement `parse`/`load_config`. Affects regexpNER, Tokenizer, CueIndex, NERFeatures |
| `RbbtPython` | nlp/spaCy.rb (require rbbt/util/python; run/iterate) | rbbt-util `rbbt/util/python.rb` requires `rbbt/util/python/{paths,run,util,script}` — these are rbbt-util-side; the **scout equivalent is scout-rig `lib/scout/python.rb` (`module ScoutPython`)** | **scout-rig** | `RbbtPython.run :spacy { spacy.load(lang) }` → `ScoutPython.run(:spacy){...}`; `RbbtPython.iterate chunks { }` → ScoutPython's `collect(iterator, options)` (:140) or `iterate`. Check scout-rig's binding helpers (`new_binding` :149, `binding_run` :153) |
| `pycall` | transitive via RbbtPython | external gem pycall 1.5.2 | **external gem** | Keep, via scout-rig |
| `Paths.dijkstra(graph, source, [target])` | nlp/spaCy.rb:159 (`require 'rbbt/network/paths'`) | **rbbt-dm** 1.3.1 `lib/rbbt/network/paths.rb` (`module Paths`, `def self.dijkstra`); a scout equivalent exists in **scout-ai** `lib/scout/network/paths.rb` | **rbbt-repo** / **scout-ai** | Port spaCy paths to scout-ai's Paths (verify its method surface: `Scout::Network::Paths`?). If scout-text must not depend on scout-ai, vendor the ~100-loc dijkstra |
| `Entrez.get_gene` / `Entrez.gene_text_similarity` | ner/rnorm.rb:5,63,68 | **rbbt-sources** 3.4.1 `lib/rbbt/sources/entrez.rb` (:87 `get_gene`, :132 `gene_text_similarity`) | **rbbt-repo** | rnorm's `entrez_score` is network-dependent (NCBI). Either vendor a thin Entrez client into scout-text or quarantine rnorm's entrez step |
| `PubMed` (corpus document type) | document/corpus/pubmed.rb (entrez/eutils REST) | **rbbt-sources** `lib/rbbt/sources/pubmed.rb` | **rbbt-repo** | Same decision as above; the corpus pubmed claimant is a thin REST wrapper |
| `stemmer` (`String#stem`) | bow/bow.rb:2,20,29(+42); ner/patterns.rb:8,40; token_trieNER.rb:14-18 (lazy) | external gem stemmer 1.0.1 | **external gem** | Only 3 files; consider optional require so scout-text core loads without it |
| `rest-client` (`RestClient.post`) | ner/pubtator.rb:5,25 | external gem rest-client (installed, rbbt-rest 1.9.1 also present) | **external gem** | Tier C; quarantine or move behind an adapter |
| `rjb` (`Rjb::import`) | ner/abner, banner, linnaeus, oscar3, oscar4, chemical_tagger (29 refs); nlp/open_nlp/sentence_splitter.rb:2,19-21 | **NOT INSTALLED** (`gem list rjb` → empty; `gem contents rjb` fails) | **unavailable** | All 7 files are Tier C / quarantined. Their tests fail at require (`cannot load such file -- rjb`) |
| `inline` (RubyInline, `inline do |builder|`, `builder.c_singleton`) | ner/ngram_prefix_dictionary.rb:7,16-44 | external gem RubyInline (installed) | **external gem** | C helpers are 2 tiny functions; either keep RubyInline or port to plain Ruby (slower, simpler, sandbox-friendlier) |
| `Rbbt.require_instead` (shim mechanism) | not used by rbbt-text directly | rbbt-util `lib/rbbt/refactor.rb` | **rbbt-repo** | scout-text must never rely on the shim; require scout gems directly |
| `Rbbt.relay_module_method` | not used directly | rbbt-util refactor.rb:15-20 | **rbbt-repo** | n/a |

## 6. String/core extensions rbbt-text relies on

| extension | used in | implemented in | class | porting note |
|---|---|---|---|---|
| `String#is_special?` | ner/rner.rb:205 (label state machine); bow/bow.rb comment | rbbt-text `bow/misc.rb:46` | **implemented-here** | Port with bow/misc; note `CONSONANTS` may stay empty (asset not shipped) |
| `String#stem` | bow/bow.rb:20; patterns.rb:40; trieNER | external gem stemmer | **external gem** | see stemmer row |
| `String#downcase_first`, `String#arabic` | bow/misc.rb:71,80 | rbbt-text | **implemented-here** | Trivial port |
| `Misc.greek_characters` consumers: `Transformed.with_transform(alignment, greek_characters.keys, ...)` | ner/pubtator.rb:48 | rbbt-text text/misc.rb | **implemented-here** | Needs the greek.tsv asset shipped (share/text/greek.tsv, 51 lines) |
| `$greek`, `$inverse_greek` globals | bow/misc.rb:8-36; ner/rnorm/tokens.rb:174-184; share/rnorm/tokens_default (regexes built at load) | rbbt-text | **implemented-here** | Turn into module constants in scout-text (no globals); keep the three-source inconsistency documented (bow hash 24 pairs vs share/text/greek.tsv 51 rows incl. both cases vs `$inverse_greek` silently collapsing eta→epsilon at "e") |
| `$stopwords` global | bow/bow.rb:18-22 | rbbt-text bow/misc.rb:6 | **implemented-here** | Make lazy: only read the wordlist when BOW is used |

## 7. Live probes backing the table (run 2026-08-23)

- `require "rbbt-util"` → `Rbbt.respond_to?(:share)` **true**, `Rbbt.respond_to?(:claim)` **true**,
  `defined?(Entity)` `"constant"`, `defined?(Annotation)` `"constant"` — the shim loads the scout
  stack behind the rbbt names.
- `require "scout-essentials"` alone → `Scout.respond_to?(:claim)` **true**, `Scout.pkgdir` `"scout"`,
  `Scout.share` → String `"share"` with `find/produce/read` methods (a Path).
  `Scout.respond_to?(:share)` is **false** only because `share` is `method_missing`, not a defined
  method — so `respond_to?` probes mislead; always probe the value.
- `Scout.share.text["greek.tsv"].find` → `/home/mvazque2/.scout/share/text/greek.tsv` (Path semantics OK);
  `Scout.share.text.greek.tsv` → joins as `share/text/greek/tsv` (WRONG — same bug shape as rbbt's).
- `cd ~/git/rbbt-text && ruby -Ilib -e 'require "rbbt"; p Rbbt.share.text.greek.tsv.find'` →
  `/home/mvazque2/.rbbt/share/text/greek/tsv` — reproduces the bug in the rbbt namespace too.
- `ruby -Ilib -e 'require "rbbt"; require "rbbt/text/misc"; p Misc.greek_characters'` → returns the
  String `"share/text/greek/tsv/keys/3/first"` when poked with `.keys.first(3)` — i.e.
  `Misc.greek_characters` in this tree resolves to a **Path-like string, not a TSV**, because of the
  dotted-path bug; pubtator's `greek_characters.keys` usage only survives because pubtator is Tier C
  (network) and is never exercised locally. **Fix when porting: `Rbbt.share.text["greek.tsv"]`.**
- `grep -rn "def is_filename?" <scout gems>` → none; rbbt-util has it only inside commented code.
- `grep -c "^\s*#" lib/` per file → the 197-comment census quoted in Phase 2.
- `gem list` for rjb → absent; tokyocabinet 1.32.0, stemmer 1.0.1, pycall 1.5.2 present.
- `grep -rln "module SimpleDSL" <scout gems>` → none; rbbt-util `lib/rbbt/util/simpleDSL.rb` is live
  non-shim code (the only reason rnorm/regexpNER/rner load today is that rbbt-util is installed).

## 8. Classification distribution (44 rows)

| classification | count | symbols |
|---|---|---|
| implemented-here (rbbt-text → becomes scout-text code) | 8 | SegmentAnnotation, Misc.greek_characters, String#is_special?, #downcase_first, #arabic, $greek/$inverse_greek, $stopwords, (brat Relationship string format) |
| scout-essentials | 19 | Annotation, Persist.persist, Persist.read/write toggle, Open, TmpFile, CMD, Log, IndiferentHash, Path/Resource/claim/share/pkgdir/software, Misc.{add_defaults,process_options,pull_keys,digest,to_utf8,in_dir,chunk,fingerprint}, NamedArray, StreamIO*, simple_opt/SOPT, concurrent_stream |
| scout-gear | 7 | Entity + property + annotation_values + formats, TSV (open/setup/traverse/process/add_field/attrs), Persist.persist_tsv, tokyocabinet adapter, FixWidthTable engine |
| scout-rig | 3 | ScoutPython (run/iterate/collect/binding), pycall glue, python paths/script helpers |
| scout-ai | 1 | network/paths (dijkstra) — alternative to rbbt-dm |
| external gem | 6 | stemmer, rest-client, pycall, RubyInline (inline), tokyocabinet, json(unused) |
| rbbt-repo (not ported) | 6 | rbbt-sources Entrez, rbbt-sources PubMed, rbbt-dm Paths, rbbt-util simpleDSL source (vendored instead), rbbt-util shim internals (require_instead/relay), Entity::FORMAT registries from rbbt source gems |
| needs-vendoring | 2 | SimpleDSL (92 loc), Entrez-lite client (if rnorm is to be saved without rbbt-sources) |
| unavailable | 3 | rjb (never installed), Misc.is_filename?, LocalPersist |

(*) StreamIO: scout renamed/reorganized — verify before relying on it.

## 9. Three attribution surprises worth calling out

1. **The greek.tsv path bug is a live, load-path-visible defect.** `Misc.greek_characters`
   (`lib/rbbt/text/misc.rb:3`) is written as `Rbbt.share.text.greek.tsv`, which under both
   rbbt-util and scout-essentials Path semantics resolves to the directory chain
   `share/text/greek/tsv`, not the file. Only the fact that pubtator is network-quarantined
   hides it. The scout-text port must use `Scout.share.text["greek.tsv"]` and add a test.
2. **`rbbt-util` 6.0.5 is a hollow shim, but not uniformly.** Most of it re-exports scout
   (`Rbbt.require_instead 'scout/entity'`), yet `simpleDSL.rb` and `util/python*` are real,
   live rbbt code — the parts rbbt-text leans on hardest for its DSL-driven files are
   precisely the parts with **no scout equivalent**. Porting rnorm/rner/regexpNER is not a
   rename job; it needs vendored SimpleDSL first.
3. **`Entity` lives in scout-gear, `Annotation` in scout-essentials.** The two halves of the
   property DSL that rbbt-text mixes freely (`extend Entity` on modules, `extend Annotation`
   on GdepToken/GdepChunk) come from different gems, and `Scout.share`/`Scout.etc` are
   `method_missing` on a Resource, so `respond_to?` checks lie. scout-text's requires must be
   explicit about which gem supplies what (gear for Entity/TSV/persist adapters, essentials
   for Annotation/Misc/Open/CMD/Resource).
