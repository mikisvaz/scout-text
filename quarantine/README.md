# Quarantine — rbbt-text files NOT ported to scout-text

Contents are moved here (never shipped in the gem; the gemspec files list is
`Dir['lib/**/*.rb'] + Dir['share/**/*']` and does not include `quarantine/`), mirroring
the upstream source paths so a future revival is a plain `git mv` back plus a require.
Corresponding upstream test files are copied *beside* the quarantined libs (they cannot
run here without their Java/model dependencies) so revival has seeds.

Governing plan: `research/porting-plan.md` §3 D5 (mechanics), §3 D2 (per-file decisions),
§4 (bug list), §7 U5 (adopted). Revival chains with full reasoning live in
`research/inventory-ner.md` and `research/inventory-nlp.md`.

## lib/ (7 quarantined files)

| quarantined file | reason | revival chain |
|---|---|---|
| `lib/rbbt/segment/relationship.rb` | **Dead code**: zero requires anywhere in rbbt-text; collides with the live `lib/rbbt/relationship.rb` (plan §4 B9). Dropped as the dead Entity-flavored duplicate; the Annotation one is ported to `lib/scout/text/relationship.rb`. | `research/inventory-segment-core.md` §relationship (B9); revive only if the Entity variant is ever required, after removing the name clash. |
| `lib/rbbt/ner/abner.rb` | rjb (Java bridge) is absent here; install script fetches a 2010-era jar URL that no longer resolves. | `research/inventory-ner.md` §ABNER; requires rjb + a reachable jar mirror + ABNER model. |
| `lib/rbbt/ner/banner.rb` | rjb; requires javac build at install time; sourceforge BANNER 0.2 only. | `research/inventory-ner.md` §BANNER; requires rjb + JDK + working sourceforge mirror. |
| `lib/rbbt/ner/chemical_tagger.rb` | rjb; install compiles a Java helper into a jar locally. | `research/inventory-ner.md` §ChemicalTagger; requires rjb + JDK + Oscar chemistry jars. |
| `lib/rbbt/ner/linnaeus.rb` | rjb; depends on the Linnaeus entity pack download. | `research/inventory-ner.md` §Linnaeus; requires rjb + Linnaeus dictionary pack. |
| `lib/rbbt/ner/oscar3.rb` | rjb; install URL is dead. | `research/inventory-ner.md` §OSCAR3; no known live mirror — likely permanently dead. |
| `lib/rbbt/ner/oscar4.rb` | rjb; fetches a maven jar. | `research/inventory-ner.md` §OSCAR4; requires rjb + maven artifact access. |
| `lib/rbbt/nlp/open_nlp/sentence_splitter.rb` | rjb; additionally **claims model `da-sent.bin` but the install script actually downloads the English `en-ud-ewt` model** — model-name mismatch recorded here per plan §4 B7 (no code fix; quarantined). | `research/inventory-nlp.md` §OpenNLP; requires rjb + OpenNLP jars; fix the model name on revival (correct name: the en-ud-ewt sentence model actually downloaded). |

Note: that is **8 lib entries in the plan's count** (7 quarantine-copied + the dead
`segment/relationship.rb`, which is also copied above); the plan's D2 summary counts
"8 files" for the lib quarantine — file #9 of the mapping table — and treats
`segment/tsv.rb` separately as a **drop**, not a quarantine (see below).

## bin/

| quarantined file | reason | revival chain |
|---|---|---|
| `bin/get_ppis.rb` | **Broken as shipped**: 5 missing requires, pre-refactor Corpus API, unshipped databases upstream. Kept verbatim as a usage example only (plan §4 B16 — no fix attempted). | `research/inventory-bow-misc.md` / `research/inventory-assets-bins-build.md` §bin; revive by porting to the scout Corpus API and adding the missing requires. |

## share/install/software/ (8 quarantined install scripts)

All are rjb/service/dead-URL based (plan D2 share table). None is shipped.

| quarantined script | reason |
|---|---|
| `share/install/software/ABNER` | rjb; dead 2010 jar URL (see abner.rb). |
| `share/install/software/BANNER` | rjb; javac build; sourceforge 0.2 (see banner.rb). |
| `share/install/software/ChemicalTagger` | rjb; compiles Java helper into jar (see chemical_tagger.rb). |
| `share/install/software/Linnaeus` | rjb; entity pack (see linnaeus.rb). |
| `share/install/software/OSCAR3` | rjb; dead URL (see oscar3.rb). |
| `share/install/software/OSCAR4` | rjb; maven jar (see oscar4.rb). |
| `share/install/software/OpenNLP` | rjb; model-name mismatch (see open_nlp/sentence_splitter.rb, B7). |
| `share/install/software/StanfordParser` | **Dead asset**: claimed by no file in rbbt-text (nothing requires or installs it). |

Ported instead (NOT here): `share/install/software/{Gdep,Geniass,GNormPlus}` — copied to
the shipped `share/install/software/` in W0, script re-validation deferred to W8 per plan
(U4 gates GNormPlus behind the `:gnormplus` tag).

## Dropped (not copied anywhere)

- `lib/rbbt/segment/tsv.rb` — **entirely commented out** upstream; serialization of
  segments is covered by scout-gear `Persist::TSV`. Recorded here per plan D2 row 11;
  no revival chain needed (any need is served by scout-gear TSV adapters directly).

## Test files quarantined beside their libs

`test_abner.rb`, `test_banner.rb`, `test_chemical_tagger.rb`, `test_linnaeus.rb`,
`test_oscar4.rb`, `open_nlp/test_sentence_splitter.rb` (relative to
`quarantine/lib/rbbt/…`). They require their Java/model dependencies and cannot run in
this environment; kept as revival seeds only.
