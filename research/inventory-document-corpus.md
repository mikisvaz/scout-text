# Inventory: document & corpus (`lib/rbbt/document.rb` + `lib/rbbt/document/*`)

Source: `~/git/rbbt-text` @ HEAD `d6fc1d0ee50e7538ad8b294aed6eb24f9ecd1ffa` (read-only).
NOTE: this repo has ONE uncommitted modification in `lib/rbbt/document.rb` (captured in
`research/baseline/rbbt-text-uncommitted.diff`); anchors below are for the WORKING TREE (i.e. with
the fix applied), which is the state we must port.

Files covered here (4): `lib/rbbt/document.rb`, `document/annotation.rb`, `document/corpus.rb`,
`document/corpus/pubmed.rb`.

---

## 1. `lib/rbbt/document.rb` (77 loc)

Two entities: `DocID` (string document id) and `Document` (the annotated text).

### `DocID` (lines 4-52)
`extend Entity`, `self.annotation :corpus` (5-6). Id format: `"namespace:code:type:digest"` —
`Document#docid` builds it at line 62 as `[namespace, code, type, digest] * ":"` where
`digest = Misc.digest(self)` (59).
- class-level `attr_accessor :default_corpus` (8-10) — a process-wide fallback corpus used by
  `corpus_path` (17) when no per-id corpus annotation exists.
- `id` (12) = self. `corpus_path` (16) = `annotation_values[:corpus] || DocID.default_corpus`.
- `corpus` (20-31) — **the uncommitted-fix zone**: `@corpus_index ||= case corpus_path`
  branching on `Path`/`String` → `Document::Corpus.setup corpus_path.find` (24-26). Working tree
  says `case corpus_path` (line 22); committed HEAD says `case corpus_path.path`. Lines 40 in the
  original called `self.get_corpus[...]`, now `self.corpus[...]`.
- `property :to` (34): `namespace, code = self.split(":")` then builds a `DocID` for
  `"namespace:code:title"` — used to switch to the title-only view of a doc.
- `property :document => :both` (39-51): single → `text = self.corpus[self]` (47), splits the id
  (48) and `Document.setup(text, :namespace, :code, :type, :corpus)` (49); array → maps
  `self.corpus[docid]` (43) and `Document.setup(docs, :corpus => corpus)` (45).
- Lines 72-77: commented-out `String#docid` experiment (dead).

### `Document` (lines 54-70)
`extend Entity`, `self.annotation :namespace, :code, :type, :corpus` (55-56).
- `docid(corpus=nil)` (58): digest of self text (59), falls back to `self.corpus` (60), returns
  `DocID.setup([namespace, code, type, digest] * ":", :corpus => corpus)` (62).
- `property :to` (65): `docid.to(type).document`.
- `alias id docid` (69).

Probe evidence this is a plain persistence map: `Document::Corpus#[]` (corpus.rb) reads the
tokyocabinet store keyed by the docid string.

## 2. `lib/rbbt/document/corpus.rb` (68 loc)

Requires `rbbt-util` and `rbbt/tsv` (1-2).

`Document::Corpus.setup(corpus)` (6-9): `corpus = Persist.open_tokyocabinet(corpus, false, :single,
:string)` — **read-only TokyoCabinet HDB** (write=false), serializer `:string`. So the corpus is a
flat `docid → text` store.

Instance API (lines 11-55, generated via `class << corpus` in setup):
- `[](*args)` (14-16) → `super`, i.e. HDB get; `add` (19-21) → `super`, HDB put.
- `get_docid(type, name, content = nil, &block)` (24-36): the resolver. If the docid key exists
  (`include?`, 27) returns it; otherwise consults the registered claims (30-33) —
  `@claims[id.split(":").first]` (31) called with `(id, type, update)` (32) — and if still absent
  runs `content || block` (35) to build the text, storing it with the digest check.
- `add_pmid` style helpers live in `document/corpus/pubmed.rb`.

`self.setup` also defines the DSL (lines 38-67):
- `attr_accessor :claims` (62)
- `claim(namespace, &block)` (63-66): **`@claims = {}` at line 64 wipes any previously registered
  claim** — single-namespace registry only. `pubmed.rb:60` is the only `claim` call in the repo, so
  in practice only "PMID" exists; a port should turn this into an additive registry.

## 3. `lib/rbbt/document/annotation.rb` (111 loc) — the annotation DSL

Requires `rbbt/segment`, `rbbt/segment/annotation` (1-2).

### `Document.define(type, &block)` (lines 5-52)
Registers an annotation producer for a document type. For a given `type` (e.g. `:sentences`,
`:gene`):
1. `send :property, type do |*args, **kwargs|` (6): runs the block (7), then
   `Segment.align(self, segments)` **only if** the segments lack offsets (9-11), then stamps each
   segment with `SegmentAnnotation.setup(segment, :type => type.to_s)` unless already typed (13-15),
   then sets `s.docid = docid` on all (17-18). Returns segments.
2. `DocID.property type` (23): `self.document.send(type)` — docid-level shortcut.
3. `SegID.property type` (27) and `Segment.property type` (31): `self.overlaps(self.docid.send(type))`
   — pull the annotation for whatever range you overlap.
4. `seg_type = "segids_for_" + type.to_s` (35): a parallel family —
   `Document#segids_for_x` returns `SegID.setup(...collect{|s| s.segid})` (37-39),
   `DocID#segids_for_x` (41), `SegID#segids_for_x` / `Segment#segids_for_x` via overlaps (45-51).

So each `Document.define :foo` creates **8 methods** across 4 modules (foo on Document/DocID/SegID/
Segment + segids_for_foo on the same 4).

### `Document.define_multiple(type, &block)` (lines 54-110)
Batch variant: `send :property, type => :multiple do |list|` (55). `list = self if Array === self`
(56), block gets the whole list (57), `doc_segments.chunked_values_at(list)` if Hash (59), then the
same align/setup/docid stamping per document (61-78). Plus the same 6 extra methods (81-109).
Used by e.g. spaCy batch calls (see inventory-nlp.md).

### Error behavior
No raising anywhere in this file; a mis-typed block returning strings without offsets triggers
`Segment.align` which silently skips parts it cannot find (segment.rb:167-168 `next if offset.nil?`).

## 4. `lib/rbbt/document/corpus/pubmed.rb` (64 loc)

Requires `rbbt/sources/pubmed` (1) — **external gem `rbbt-sources`**, not part of rbbt-text.

- `PUBMED_NAMESPACE = "PMID"` (4).
- `add_pmid(pmid, type = :title_and_abstract, update = false)` (5-…): resolves the text via
  `Entrez.get_pubmed`-style helpers from rbbt-sources (uses `Entrez.pm_id`/`get_article`), then
  `add_docid ... :update => update`. Title/abstract assembly is delegated to rbbt-sources'
  `Entrez.get_article(pmid).title/abstract`.
- `add_pmids(pmids, type)` (55-58): maps add_pmid.
- `self.claim "PMID" do |id,type,update| self.add_pmid(id, type, update) end` (60-63): the only
  claim registration in the repo. `get_docid` (corpus.rb:31) dispatches here for any docid whose
  namespace is "PMID".

**External dependency chain**: `rbbt/sources/pubmed` → `rbbt-sources` gem → NCBI eutils
(`http://eutils.ncbi.nlm.nih.gov/entrez/eutils/efetch.fcgi`, verified by running
test/rbbt/document/corpus/test_pubmed.rb which failed with
`ConcurrentStreamProcessFailed ... efetch.fcgi?db=pubmed...`). Network-dependent; tier C unless a
local pubmed cache is provided.

## Tests (from test/ scan + runs)
- document.rb → test/rbbt/test_document.rb (1 assert, PASSED locally),
  test/rbbt/entity/test_document.rb (requires `Genomics`/`TextMining` workflows + `rbbt/entity/pmid`
  → NOT runnable here, infrastructure).
- annotation.rb → test/rbbt/document/test_annotation.rb (20 asserts; **fails to load here** at
  line 7 → `require 'rbbt/ner/abner'` → `cannot load such file -- rjb`; so this test transitively
  pulls the Java stack — keep that in mind when porting: the annotation DSL test is NOT a pure seed).
- corpus.rb → test/rbbt/document/test_corpus.rb (3 asserts, PASSED),
  test/rbbt/segment/test_corpus.rb (**LoadError**: `cannot load such file -- rbbt/segment/corpus`
  — dead require, file does not exist in lib/).
- pubmed.rb → test/rbbt/document/corpus/test_pubmed.rb (1 assert, FAILED here: network to
  eutils.ncbi.nlm.nih.gov blocked/failed).
