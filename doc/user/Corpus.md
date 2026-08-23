# Document, DocID and Corpus

*User guide - documents, docids and the corpus store.*

Source: `lib/scout/text/document.rb`, `document/annotation.rb`,
`document/corpus.rb`, `document/corpus/pubmed.rb` (plan rows 12-15). Tests:
`test/unit/scout/text/document/`.

## Document

```ruby
doc = Scout::Text::Document.setup(text, namespace, id, type, corpus = nil)
```

`Document` = `Segment` (offset 0, whole text) + `namespace`, `id`, `type`,
`corpus` annotations. The document *is* the text; segments inside it carry
offsets relative to it.

## DocID

`"namespace:id:type"` string extended with `Scout::Text::DocID`; annotated
with `corpus` so `DocID#document` resolves back to the text. `Document#docid`
is the digest-free identity — the triple joined with `:`.

## Corpus

`Scout::Text::Document::Corpus.setup(corpus_or_path)` extends a
TokyoCabinet BDB (or any object) with the corpus protocol:

- `add_document(document)` — stores by docid (idempotent: returns the stored
  one if present).
- `docids(*prefix)` — key listing with `namespace:` prefix support; returns
  `DocID`s annotated with the corpus.
- `documents(*prefix)` — resolved documents.
- `self[docid]` — lookup; forces external encoding; when missing, consults the
  **claims** registry; returns a `Document` annotated with the corpus.
- TC adapter calls (`read_and_close` / `write_and_close` / `prefix`) are
  provided by scout-gear's `TSVAdapter` (verified in W3: the calls
  exist there, no shim was needed).

### Claims

`Corpus.claim(namespace, &block)` registers a producer block for a namespace.
The first `corpus['NS:id:type']` miss invokes the block to produce the
document, which is then stored. Claims are **additive** since the B2 fix
(`@claims ||= {}`): registering a second namespace keeps the first — locked
by `test_corpus.rb#test_multiple_claims`. (Upstream 1.6.0 reset the registry
on each `claim`.)

### TokyoCabinet persistence

`setup` opens the given path as a BDB via scout-gear
`Persist.open_tokyocabinet(..., :single, "BDB")`, extends it with
`Document::Corpus` + `TSVAdapter`, and closes it. Round-trip over a
real TC db is locked by `test_corpus.rb#test_tokyocabinet_corpus_roundtrip`
(runs untagged; the `tokyocabinet` gem is a runtime dependency).

## Document annotations (`Document.define`)

`document/annotation.rb` (upstream rbbt/document/annotation.rb) provides the
document-level annotation DSL:

- `Document.define(type, &block)` — defines an annotation type for segments
  of that document: `doc.<type>` collects segments, `doc.<type>=` sets them;
  `Document.persist :annotation_type => type, :corpus => corpus` declares a
  persistence hook for an NER step.
- `Document.define_multiple(type, &block)` — array-valued variant
  (`document[:type]` / `document[:type]=`).
- `Document.persist_tsv(corpus, tsv_file, segments)` — back-fills segments
  from a persisted TSV.

### `:both` / `:multiple` property semantics (scout-gear Entity)

The property types work as in the rbbt Entity shim, with **one documented
delta** found while porting (locked in `test_annotation.rb` and recorded as
W3 deviation d1):

- `property :x => :both` makes the property callable on an **Array** receiver
  — but the block's `self` is the array, and **no auto-collect happens**. A
  `define` body written upstream-style (`self.split ...`) works on arrays
  because it *is* an array method call; but `docs.some_property` will not
  call the single-doc body per element. Use
  `docs.collect{|d| d.some_property}` — that is the shipped contract here.
- `:multiple` gives the plural collection form (`docs.<type>` collecting
  each document's annotations).

## Optional PubMed adapter

`lib/scout/text/document/corpus/pubmed.rb` (plan row 15, adopted U2): the
upstream require-time side effect became explicit.

```ruby
require 'scout/text/document/corpus/pubmed'
Scout::Text::Document::Corpus.register!   # adds the 'PMID' claim iff rbbt-sources is loadable
```

The file requires `scout/text/document/corpus`, then tries
`require 'rbbt/sources/pubmed'` inside `rescue LoadError`. When it loads,
`Corpus.register!` adds `add_pmid` and registers the `PMID` claim; when it
does not, the module is still loadable and simply registers nothing. The
live fetch is exercised only by the `:network`-tagged integration tests.
