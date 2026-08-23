# Core concepts

*User guide - the central abstractions.*

Source of truth: `lib/scout/text/segment.rb`, `document.rb`,
`segment/{annotation,named_entity,segmented}.rb`, `ner/NER.rb`.

## The one idea

A piece of text **is** a Ruby String. scout-text never wraps text in a
container object; it *annotates* the String with modules and instance
variables (the scout-gear `Entity`/annotation machinery). This means:

- every String method keeps working (`length`, `=~`, `split`, ...);
- annotations ride along on the very same object;
- `Scout::Text::Segment.setup("kinase", 8)` returns the **same string** it
  was given, now with an `offset`.

## The concepts

| Concept | What it is | How it is made |
|---|---|---|
| **Segment** | a String + its position inside a source document | `Segment.setup(str, offset = nil, docid = nil)`; annotations `offset`, `docid`; derived `range` (`offset...offset+length`), `eend`, `segment_length` |
| **Token** | a Segment + `original` (pre-cleanup text) | `Token.tokenize(text)` |
| **NamedEntity** | a Segment + `entity_type`, `code`, `score` | `NamedEntity.setup(str, :offset => o, :entity_type => t, :code => c)` |
| **Document** | a Segment spanning the whole text (offset 0) + `namespace`, `id`, `type`, `corpus` | `Document.setup(text, namespace, id, type, corpus = nil)` |
| **Corpus** | a store of Documents keyed by docid | `Document::Corpus.setup(hash_or_path)` |

Identifiers layer on top of those two shapes:

- **DocID** - `"namespace:id:type"` (the `Document#docid` *property*,
  however, returns the four-part `namespace:id:type:digest` form that the
  corpus uses as its storage key; `Document#id` is aliased to `docid`, so
  `doc.id == doc.docid`).
- **SegID** - `"docid:offset:eend"` for a segment; `SegID#segment` resolves
  back to the text through the corpus annotation.
- **AnnotID** - `"segid:type:digest(info)"`, the *typed* id produced by
  `SegmentAnnotation#annotid`; `AnnotID#annotation` resolves back to a
  `SegmentAnnotation`. `Segment#segid` and `SegmentAnnotation#annotid` are
  **not** interchangeable (one is positional only, the other digests the
  annotation values).

## How they compose

```
Corpus  --keys--> DocID --document--> Document (Segment @ offset 0)
                        |
                        +--> SegID --segment--> Segment (offset, docid)
                                                   |
                                                   +--> Token (+ original)
                                                   +--> NamedEntity (+ type, code, score)
                                                   +--> Segmented (+ segments: contained entities)
```

- A `Document` is itself a `Segment`, so document-level NER results are
  Segments whose offsets are relative to the whole text.
- `Segmented` is the chunk type produced by `Segment.split`: a Segment
  carrying the original segments it contains (`segments`/`parts`). The
  patterns NER consumes these chunks.
- NERs produce `NamedEntity`s; the `NER` base class dispatches over arrays
  of Segments and over `Segmented` chunks (`entities`), re-basing offsets
  automatically.

## Migrating from rbbt-text: the renaming table

Every `Rbbt*`/`Rbbt::*` constant became `Scout::Text::*`; the rest of the
API shape is unchanged. The common renames:

| rbbt-text | scout-text |
|---|---|
| `Segment` | `Scout::Text::Segment` |
| `Document`, `DocID` | `Scout::Text::Document`, `Scout::Text::DocID` |
| `Document::Corpus` | `Scout::Text::Document::Corpus` |
| `NER` (and subclasses `TokenTrieNER`, `RegExpNER`, `Finder`, ...) | `Scout::Text::NER`, `Scout::Text::TokenTrieNER`, ... |
| `RbbtNLPSentence`/`NLP` pieces | `Scout::Text::NLP`, `Scout::Text::NLP::Genia::SentenceSplitter`, `Scout::Text::SpaCy` |
| `BagOfWords`, `Dictionary` | `Scout::Text::BagOfWords`, `Scout::Text::Dictionary` |
| `Misc` helpers (greek, is_filename, arabic, ...) | top-level `Misc` (scout-essentials), extended by scout-text |

Full per-file mapping: [developer/Porting.md](../developer/Porting.md).

## Deliberate quirks to know about

These are upstream behaviors kept verbatim on purpose (each is locked by a
unit test; see [Segmentation.md](Segmentation.md) for details):

1. `SegID#eend` is computed from the **id string length**, not the segment
   text length.
2. `end` is aliased to `eend` (so `segment.end == segment.eend` works with
   an explicit receiver).
3. `Token.tokenize` default split keeps `;` attached to the preceding token.
4. `NamedEntity#html` does not escape the segment text.

Where the port intentionally *differs* from rbbt-text 1.6.0 (bug fixes,
greek unification), the delta is listed in
[developer/Porting.md](../developer/Porting.md) and `CHANGELOG.md`.
