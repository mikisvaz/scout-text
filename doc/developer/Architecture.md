# Architecture

*Developer guide - module map, data flow, extension points.*

Module map, data flow and extension points of scout-text. Source of truth:
`lib/scout/text.rb` and the files it requires.

## Module tree

```
Scout::Text  (Resource, pkgdir 'scout-text')          lib/scout/text.rb
├── Segment / SegID / SegmentRanges                    lib/scout/text/segment.rb
│     ├── SegmentAnnotation / AnnotID                  segment/annotation.rb
│     ├── NamedEntity (Segment + Annotation)           segment/named_entity.rb
│     ├── Token                                        segment/token.rb
│     ├── Segmented                                    segment/segmented.rb
│     ├── Transformed (offset-preserving mutation)     segment/transformed.rb
│     ├── RangeIndex                                   segment/range_index.rb
│     └── encoding helpers (ascii / bad_chars)         segment/encoding.rb
├── Document / DocID                                   lib/scout/text/document.rb
│     ├── Document::Annotation                         document/annotation.rb
│     └── Document::Corpus (+ pubmed adapter)          document/corpus.rb, corpus/pubmed.rb
├── NER (dispatch base)                                ner/NER.rb
│     ├── TokenTrieNER                                 ner/token_trieNER.rb
│     ├── RegExpNER                                    ner/regexpNER.rb
│     ├── Finder + rnorm normalizer family             ner/finder.rb, ner/rnorm.rb, ner/rnorm/*
│     ├── Brat (standoff I/O)                          ner/brat.rb
│     ├── RNER (CRF++)                                 ner/rner.rb
│     ├── Patterns (chunk patterns)                    ner/patterns.rb
│     ├── GNormPlus / Pubtator (external)              ner/g_norm_plus.rb, ner/pubtator.rb
│     └── NGramPrefixDictionary                        ner/ngram_prefix_dictionary.rb
├── NLP (Gdep chunking)                                nlp/nlp.rb
│     ├── Genia::SentenceSplitter                      nlp/genia/sentence_splitter.rb
│     └── SpaCy (optional python)                      nlp/spacy.rb
├── BagOfWords / Dictionary::TF_IDF / Dictionary::KL   bow/bow.rb, bow/dictionary.rb
├── Greek / stopwords                                  bow/misc.rb, text/misc.rb
└── support: SimpleDSL (vendored), Paths.dijkstra (vendored)
                                                      support/simple_dsl.rb, support/paths.rb
```

## Data flow

```
text
 │  Document.setup(text, ns, id, type, corpus)
 ▼
Document ──docid──► Corpus (TokyoCabinet / Hash, TSVAdapter)
 │  Token.tokenize / Segment.split
 ▼
Segments (Token | Segmented chunks | NamedEntity)
 │  NER.entities / match / add_entities
 ▼
NamedEntity[]  ──► Brat standoff, RangeIndex, Transformed views
 │  BagOfWords / Dictionary::TF_IDF
 ▼
feature vectors / counts
```

Key seams in the flow:

1. **Entities are annotated Strings**, not wrapper objects (scout-gear
   `Entity`). `Document` is itself a `Segment` at offset 0; NER results are
   Segments whose offsets are document-relative.
2. **The corpus is a TSVAdapter store** keyed by the four-part docid
   (`namespace:id:type:digest`). `Document::Corpus.claim(namespace, &block)`
   registers a lazily-computed fallback namespace (additive in this port;
   see Porting.md B2).
3. **NER dispatch** (`NER#entities`) handles arrays of Segments and
   `Segmented` chunks by re-basing offsets into each chunk, then re-basing
   matches back to the document.

## Extension points

- **New NER**: subclass `Scout::Text::NER`, implement `match(text, *args)`
  (single) or `entities(text, *args)` (segment-aware); the base class does
  the dispatch for you.
- **New corpus namespace**: `Document::Corpus.claim("MyNS") { |id, type| ... }`
  on the corpus class - fetches from anywhere when the corpus misses.
- **Lexicon-based normalizers**: the `rnorm` family is built on the vendored
  `SimpleDSL`; config files under `share/rnorm/` define
  `tokens`/`transform`/`compare`/`template` phases. Drop a new config file
  and point `Finder`/`Rnorm` at it.
- **Transformation views**: `Transformed.transform` / `with_transform` /
  `restore` give reversible, offset-preserving text mutation; any operation
  that rewrites text (masking, transliteration, ascii-folding) should use it
  instead of `String#sub`, otherwise offsets rot.
- **Software claims**: `Scout::Text.software.opt.<Name>` plus a script under
  `share/install/software/<Name>` declares an external tool; the test suite
  probes the install dir to gate the tagged integration tests.

## Dependencies (what is provided where)

| symbol | provided by | used for |
|---|---|---|
| `Resource`, `Path`, `Persist`, `Misc`, `Log`, `IndiferentHash` | scout-essentials | base machinery everywhere |
| `TSV`, `TSVAdapter`, `FixWidthTable`, `Entity`/`Annotated` DSL | scout-gear | corpus store, RangeIndex, all annotations |
| `ScoutPython` | scout-rig (optional) | `SpaCy` python bridge |
| `rbbt/sources/*` | rbbt-sources (optional) | entrez/pubmed adapters, opt-in via `rescue LoadError` |

scout-text never requires `rbbt-util`. The two opt-in adapters are
`lib/scout/text/ner/rnorm/entrez.rb` and
`lib/scout/text/document/corpus/pubmed.rb`.

Two small pieces are vendored locally with provenance headers
(`SimpleDSL` from rbbt-util 6.0.5, `Paths.dijkstra` following scout-ai's
shape) so the gem has no rbbt-util dependency; see Porting.md.

Related docs: [Porting.md](Porting.md) for where each file came from and the
behavior deltas; [Testing.md](Testing.md) for the layered suite; the audit
evidence in [`../../research/`](../../research/).
