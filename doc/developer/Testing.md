# Testing

*Developer guide - the layered test suite.*

Layout (plan D7):

```
test/
  test_helper.rb               # load paths + require 'scout-text' + repo-local tmp
  scout_text/tags.rb           # ScoutText::Tags (ENV['TAGS'])
  unit/test_helper.rb          # TAGS empty by default -> tagged tests omit
  unit/scout/text/...          # offline, deterministic
  integration/test_helper.rb   # TAGS defaults to 'all'
  integration/scout/text/...   # tag-gated, availability probes
  system/test_helper.rb
  system/...                   # sparse end-to-end (currently empty)
  fixtures/
```

## Layers

- `rake test` — `test/unit/**/test_*.rb` only, TAGS empty. **Green-by-default
  in any environment**: every tagged test self-omits. Current: 157 tests /
  565 assertions.
- `rake test:integration` — `test/integration/**/test_*.rb`, `TAGS` defaults
  to `all`. Availability probes (below) keep this green-by-default too —
  tests omit when the software/network is missing rather than erroring.
- `rake test:system` — end-to-end (empty layer, skips cleanly).
- `rake test:all` — chains the three.

## Tags

Mechanism: `def requires(*tags); omit "needs #{tags*" "}" unless tags.all?{|t| ScoutText::Tags.enabled?(t)}; end`
(`ScoutText::Tags.enabled?` reads `ENV['TAGS']`, comma list).

| tag | covers | availability probe |
|---|---|---|
| `:network` | Pubtator real fetch, PubMed adapter, Finder ensembl | TCPSocket connectivity check (omit, not error) |
| `:python` | spaCy real runs | spacy importable (PyCall rescue) |
| `:gdep` | NLP chunking over Gdep | `~/.scout-text/software/opt/Gdep` exists |
| `:geniass` | Geniass sentence splitting | `.../opt/Geniass` exists |
| `:crfpp` | RNER tagger training/running | CRFPP loadable |
| `:gnormplus` | GNormPlus real run | software path exists (`produce: false`) |
| `:tokyocabinet` | (contingency) TC-backed corpus | gem present — not needed, runs untagged |

Probes are **produce-free** (they only `File.exist?` / import-check, never
trigger an install).

## Fixture provenance policy

- `brat/sample.ann` — **trimmed** from the upstream test's inline document
  (24 → 22 entities; T10/T21 dropped). The dangling `R2 Arg1:T10` it leaves
  behind is deliberate: it locks parser tolerance of unresolvable
  references.
- `lexicons/genes.tsv` — small local lexicon (Finder/rnorm TSV branch).
- `pubtator/sample.txt`, `gnormplus/sample_output.tab` — **synthesized**
  from the documented response/output formats (no network capture, no real
  run). They lock parser logic only; live behavior is `:network`/
  `:gnormplus` tagged.
- spaCy tests use plain-Ruby fakes (doubles), not fixtures.

## Seed-test mapping (upstream → port)

| upstream test | ported to | wave |
|---|---|---|
| `test_segment.rb` | `unit/scout/text/test_segment.rb` | W1 |
| `segment/{encoding,overlaps,transformed,named_entity,annotation,range_index}.rb` | `unit/scout/text/segment/*` | W1 |
| `test_bow.rb`, `test_dictionary.rb`, `test_misc.rb` | `unit/scout/text/bow/*` (+ greek regression) | W2 |
| `test_document.rb`, `document/test_corpus.rb`, `document/test_annotation.rb` | `unit/scout/text/document/*` | W3 |
| `ner/{test_NER,test_regexpNER,test_token_trieNER,test_ngram_prefix_dictionary}.rb`, `test_brat.rb` | `unit/scout/text/ner/*` | W4 |
| `ner/test_rnorm.rb`, `rnorm/test_tokens.rb` | `unit/scout/text/ner/*` | W5 |
| `ner/test_patterns.rb`, `ner/test_rner.rb` | `unit/scout/text/ner/*` | W7 |
| `test_pubtator.rb`, `test_g_norm_plus.rb`, `corpus/test_pubmed.rb` | `unit/...` (offline) + `integration/...` | W8 |
| `nlp/test_nlp.rb`, `genia/test_sentence_splitter.rb`, `test_spaCy.rb` | unit load/fake tests + tagged integration | W6 |
| dropped: `entity/test_document.rb` (needs Genomics/TextMining), `segment/test_corpus.rb` (dead require) | — | — |
| quarantined alongside libs: abner/banner/chemical_tagger/linnaeus/oscar4/open_nlp tests | `quarantine/` | W0 |

New lock-in tests beyond the seeds: Token tokenize (`;` quirk), RangeIndex
round-trip (incl. memory mode), `alias end` callable, dictionary exact-limit
(B6), greek regression (U1/B3), stopwords laziness probe, multi-claim (B2),
TC round-trip (B14), `:both` array semantics (B13), `split_on_matches` (B5),
rnorm entrez seam (D4), `to_entrez` Hash branch (B10), nlp load (B1), genia
single-def (B8), spaCy config branch (B4), stemmer/REST/PY guards
(force-and-restore idiom).
