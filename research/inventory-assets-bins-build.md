# Inventory: assets, bins, build (`share/*`, `bin/*`, Rakefile, gemspec, VERSION)

Source: `~/git/rbbt-text` @ HEAD `d6fc1d0ee50e7538ad8b294aed6eb24f9ecd1ffa` (read-only).
All sizes from `find share -type f -exec ls -la`.

---

## 1. `share/` assets — all 17 files

| file | size (B) | lines | loaded by (evidence) | notes |
|---|---|---|---|---|
| `share/install/software/ABNER` | 112 | 8 | `lib/rbbt/ner/abner.rb:4` claim | jar from `pages.cs.wisc.edu/~bsettles/abner/abner.jar`, `install_jar` helper |
| `share/install/software/BANNER` | 807 | 33 | `ner/banner.rb:4` claim | sourceforge zip 0.2 + `javac` build + `gene_model.bin` download |
| `share/install/software/ChemicalTagger` | 3077 | 96 | `ner/chemical_tagger.rb:6` claim | downloads chemicalTagger-1.0.2 jar **and compiles a `RbbtChemicalTagger.java` helper into it** (the Java source is embedded in the install script) |
| `share/install/software/GNormPlus` | 159 | 6 | `ner/g_norm_plus.rb:6` claim | `prepare_pkg` of NCBI GNormPlusJava.zip |
| `share/install/software/Gdep` | 2077 | 121 | `nlp/nlp.rb:19` claim | gdep-beta2.tgz; Makefile `-fPIC` patch; builds `libgdep.so` + a **rice** ext (`ruby/Gdep.cpp`: load_gdep/tag/gdep_is_loaded); models live inside the tarball |
| `share/install/software/Geniass` | 2363 | 141 | `nlp/genia/sentence_splitter.rb:5` claim | geniass-1.00.tar.gz; builds `libgeniass.so` + rice ext (`Geniass.cpp`: load_geniass/label/geniass_is_loaded) |
| `share/install/software/Linnaeus` | 762 | 19 | `ner/linnaeus.rb:7` claim | linnaeus-2.0 tar.gz + species-proxy-1.2 entity pack, rewrites `properties.conf` |
| `share/install/software/OSCAR3` | 534 | 16 | `ner/oscar3.rb:8` claim | oscar3-a5.tar.gz (2010 URL with mirror params) |
| `share/install/software/OSCAR4` | 384 | 13 | `ner/oscar4.rb:8` claim | maven `oscar4-all-4.0.1-with-dependencies.jar` |
| `share/install/software/OpenNLP` | 190 | 6 | `nlp/open_nlp/sentence_splitter.rb:7` claim | apache-opennlp-2.3.0-bin.tar.gz |
| `share/install/software/StanfordParser` | 369 | 15 | **NOTHING in lib/ claims it** | nlp.rb:16-17 has the claim commented out — dead asset |
| `share/patterns/drug_induce_disease` | 1312 | 22 | `ner/patterns.rb` (via user code; no in-repo loader) | 22 chunk patterns `NP[disease_NN] VP[induce_HVB] NP[drug_NN]` etc. |
| `share/rner/config.rb` | 1568 | 51 | `ner/rner.rb:40` (`Rbbt.share.ner['config.rb'].find`) | CRF feature definitions: isLetters/isUpper/.../prefix_3/suffix_4/token1-3/special + `context %w(special token2 isPunctuation isDelim)` + `window %w(1 2 3 -1 -2 -3)` |
| `share/rnorm/cue_default` | 444 | 11 | `rnorm/cue_index.rb` (via `Tokenizer`/`CueIndex` DSL) | 6 cue rules: equal/standard/cleaned/special/numbers/words (procs) |
| `share/rnorm/tokens_default` | 1810 | 88 | `rnorm/tokens.rb:167` (`Rbbt.share.rnorm.tokens_default.produce`) | token types (receptor/protein/roman/greek_letter/stopword/gene/dna/.../number/greek/special/promoter/similar/ase/in_end) + comparison scores + transforms. Uses `$stopwords`, `$greek`, `$inverse_greek`, `String#is_special?`, `String#arabic` |
| `share/text/greek.tsv` | 446 | 51 | `text/misc.rb:3` (`Misc.greek_characters`) | header `#: :type=:single` + `#Character\tGreek letter`; 49 data rows, BOTH cases (`Α/α`, `Β/β`, …); char → name |
| `share/wordlists/stopwords` | 934 | 1 | `bow/misc.rb:6` (`$stopwords`) | single line, whitespace-separated, ~400 words, `scan(/\w+/)`-parsed |

Additional runtime data referenced but **NOT shipped** (would 404/raise at produce time):
- `Rbbt.share.wordlists.trigger_terms` (bow/misc.rb:4 URL is a dead CNIO zope server)
- `Rbbt.datadir/wordlists/consonants` (bow/misc.rb:40)
- `Rbbt.datadir/third_party/crf++/...` (rner.rb:157, 171)
- `Rbbt.datadir/ner/model/BC2` (rner.rb:174)
- `Rbbt.share.databases.COSTART/CTCAE/Polysearch` (bin/get_ppis.rb:21-23)

## 2. `bin/get_ppis.rb` (52 loc) — BROKEN (5 stale requires)

Requires at lines 3-11:
| require | exists in lib/? |
|---|---|
| `rbbt-util` | gem ✔ |
| `rbbt/corpus/corpus` | ✘ (no `lib/rbbt/corpus/` at all) |
| `rbbt/corpus/sources/pubmed` | ✘ |
| `rbbt/sources/pubmed` | ✔ gem (rbbt-sources) |
| `rbbt/ner/token_trieNER` | ✔ |
| `rbbt/ner/chemical_tagger` | ✔ (but rjb) |
| commented: `rbbt/annotations/relationships/ppi`, `rbbt/ner/annotations`, `rbbt/ner/annotations/transformed` | ✘ |

Body uses an API that no longer exists: `Corpus.define_entity_ner` (13, 18 — no such method in
lib/rbbt/document/corpus.rb), `Corpus.new` (28), `corpus.add_pubmed_query` (30 — that API lives in
rbbt-sources' old Corpus), `doc.produce_diseases` (36), `Rbbt.share.databases.*` (21-23, unshipped).
Conclusion: this is a pre-refactor leftover, **not portable as-is**; its only value is as a usage
example of TokenTrieNER + ChemicalTagger. Tier C/broken.

## 3. Rakefile (56 loc)

- `Jeweler::Tasks` block (5-22): name `rbbt-text`, files `Dir['lib/**/*.rb','share/**/*']`, test
  files `Dir['test/**/test_*.rb']`, deps `rbbt-util >= 4.0.0`, `stemmer`, `json`.
- `Rake::TestTask :test` (29-34): `test.libs << 'lib' << 'test'`, pattern `test/**/test_*.rb`.
- rcov block (36-45, LoadError-guarded), `task :test => :check_dependencies` (47),
  `task :default => :test` (48), RDoc task (50-56).
A scout-text port would swap Jeweler for a plain gemspec + `rake test`/scout test conventions.

## 4. `rbbt-text.gemspec` — dependencies verbatim

```ruby
s.add_runtime_dependency(%q<rbbt-util>.freeze, [">= 4.0.0".freeze])
s.add_runtime_dependency(%q<stemmer>.freeze, [">= 0".freeze])
s.add_runtime_dependency(%q<json>.freeze, [">= 0".freeze])
```
Also: `s.executables = ["get_ppis.rb"]`, `s.version = "1.6.0"`, `s.files` lists all 44 lib files +
17 share files (61 entries), `s.test_files` lists the 38 test files. Author Miguel Vazquez,
homepage `http://github.com/mikisvaz/rbbt-util` (stale link).
**Only 3 runtime deps declared** — the real ones used in code are: `rbbt-util`, `stemmer`,
`rjb` (6 files), `rest-client` (pubtator), `inline` (ngram_prefix_dictionary), `pycall`
(spaCy via RbbtPython), plus `rbbt-sources` (pubmed/entrez/organism/kegg), `tokyocabinet` (via
Persist.open_tokyocabinet in corpus.rb:7), `CRFPP` (rner), `test-unit`. i.e. the gemspec is
optimistic; a scout-text port must declare its real subset per tier.

## 5. VERSION

`1.6.0` (single line, no trailing newline).

## 6. What "install" means in scout-text
`Rbbt.claim Rbbt.software.opt.X, :install, <path>` maps to scout's `Scout.claim Scout.software.opt.X,
:install, <path>` (resource API, scout-essentials `lib/scout/resource.rb`). The install scripts
rely on shell helpers (`install_jar`, `get_pkg`, `uncompress_pkg`, `opt_dir`, `build_dir`,
`move_opt`, `prepare_pkg`, `install_src`, `get_src`, `clean_build`, `$OPT_DIR`, `$OPT_JAR_DIR`,
`$OPT_BUILD_DIR`, `$OPT_SRC_DIR`) provided by rbbt-util's software install helper — **scout's
equivalent helper set must be confirmed before porting any :install claim** (scout-essentials
`scout/resource/software.rb` provides the claim mechanics; the bash helper library differs).
