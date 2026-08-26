# scout-text

Text-centered functionality for the Scout ecosystem, ported from
[rbbt-text](https://github.com/mikisvaz/rbbt-text) 1.6.0 (see
[doc/StartHere.md](doc/StartHere.md) for the documentation map,
[research/](research/) for the full porting record, and
[quarantine/README.md](quarantine/README.md) for what was deliberately not
ported).

scout-text provides:

- **Segment** primitives — offset-carrying String entities (`Segment`,
  `SegID`, `Token`, `NamedEntity`, `Transformed`, `Segmented`) with split /
  align / relocate / overlap operations and a `RangeIndex`.
- **Document / Corpus** — `Document` + `DocID` identifiers and a
  TokyoCabinet-backed `Corpus` with pluggable namespace claims.
- **NER** family — `NER` dispatch, `TokenTrieNER` (dictionary matching over a
  token trie), `RegExpNER` (DSL-defined regexps), `Finder` (lexicon lookup +
  normalization), `Brat` (standoff format I/O), `GNormPlus` / `Pubtator`
  (external services), `RNER` (CRF++ tagger), `Patterns` (chunk-pattern
  relation extraction).
- **NLP** — Gdep chunking (external), Geniass sentence splitting (external),
  spaCy bindings (optional).
- **Bag of words** — `BagOfWords`, TF-IDF / KL dictionaries, greek
  transliteration, stopwords.

rbbt-text is a text-processing library; it has **never** provided document
classification, and neither does this port.

## Documentation

Documentation is organized by audience, starting at
[doc/StartHere.md](doc/StartHere.md):

- **[user/](doc/user/)** - using scout-text: getting started, core
  concepts, and one topic guide per subsystem (segmentation, corpus, NER,
  NLP, bag-of-words, shipped assets).
- **[developer/](doc/developer/)** - extending scout-text: architecture,
  the rbbt-text porting record, the layered test suite, and quarantine.
- **[research/](research/)** - the forensic audit trail that produced this
  port (inventories, coverage matrix, wave execution logs). Point-in-time
  record, not maintained docs.

## Relationship to the Scout ecosystem

| gem | role |
|---|---|
| `scout-essentials` | runtime foundation: `Entity`/`Annotated`, `TSV`, `Path`/`Resource`, `Persist`, `Misc`, `Log` |
| `scout-gear` | persistence adapters (TokyoCabinet, `FixWidthTable`, `TSVAdapter`) and the `Entity` DSL used by Document annotations |
| `scout-rig` | **optional**: `ScoutPython` bridge used by `Scout::Text::SpaCy` when the gem is present |
| `rbbt-sources` | **optional adapters only**: `require 'scout/text/ner/rnorm/entrez'` or `scout/text/document/corpus/pubmed` will use `rbbt/sources/*` if installed; scout-text itself never requires rbbt-util |

Runtime dependencies: `scout-essentials`, `scout-gear`, `tokyocabinet`,
`stemmer`, `rest-client`. Optional: `scout-rig` (spaCy), `rbbt-sources`
(entrez/pubmed), `CRF++` native lib (rner), `pycall`+spacy (nlp).

## Install

```
gem install scout-text
```

From a checkout:

```
bundle install
rake test
```

## Usage sketch

```ruby
require 'scout/text'

# Segments carry offsets
s = Scout::Text::Segment.setup("BRAF is a kinase", 0)
s.offset            # => 0
s.segid             # => "<docid>:<offset>..<eend>", e.g. "TEST:test_doc1::900150983cd24fb0d6963f7d28e17f72:0..14"

# Tokenize (default split keeps ';' attached to its token)
Scout::Text::Token.tokenize("a; b c")

# NER over a lexicon trie
ner = Scout::Text::TokenTrieNER.new({'gene' => {'BRAF' => '001'}})
ner.match("BRAF is a kinase")

# Corpus with a claim
corpus = Scout::Text::Document::Corpus.setup('corpus_dir')
corpus.add_document(Scout::Text::Document.setup("Some text", 'TEST', '1', 'TEXT'))
corpus['TEST:1:TEXT']
```

Every example above is exercised by the test suite (see [doc/developer/Testing.md](doc/developer/Testing.md)).

## Assets

`Scout::Text` is a Resource with `pkgdir 'scout-text'`. Shipped share assets:

| asset | loaded by |
|---|---|
| `share/text/greek.tsv` | `Scout::Text::Greek`, `Misc.greek_characters` |
| `share/wordlists/stopwords` | `Scout::Text.stopwords` (lazy) |
| `share/rnorm/tokens_default` | `Scout::Text::Tokenizer` (SimpleDSL config) |
| `share/rnorm/cue_default` | `Scout::Text::CueIndex` (SimpleDSL config) |
| `share/rner/config.rb` | `Scout::Text::RNER` (SimpleDSL config) |
| `share/patterns/drug_induce_disease` | `Scout::Text::PatternRelExt` (data) |
| `share/install/software/{Gdep,Geniass,GNormPlus}` | software install claims (`:gdep`/`:geniass`/`:gnormplus` tagged) |

Bracket-path rule: always `Scout::Text.share.text["greek.tsv"]` — a dotted
`.text.greek.tsv` walks the *directory* chain, not the file (see
`research/ecosystem-attribution.md`).

## Tests

Three layers (see [doc/developer/Testing.md](doc/developer/Testing.md)): `test/unit` (offline, deterministic,
runs by default with `rake test`), `test/integration` (tag-gated:
`:network`, `:python`, `:gdep`, `:geniass`, `:crfpp`, `:gnormplus`,
`:tokyocabinet`), `test/system` (sparse end-to-end). Integration runs with
`rake test:integration` (defaults `TAGS=all`) and omit cleanly when a
dependency or the network is unavailable.

## What is NOT here

8 lib files, 1 bin, and 8 install scripts were quarantined (Java/rjb-based
NER tools with dead upstream URLs, plus one dead duplicate). See
`quarantine/README.md` for the per-file reasons and revival chains.
`lib/rbbt/segment/tsv.rb` was dropped entirely (it was fully commented out;
scout-gear `Persist::TSV` covers the serialization need).

## License

MIT (as rbbt-text). See LICENSE.
