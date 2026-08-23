# Segment core

*User guide - segments, tokens and transforms.*

Source: `lib/scout/text/segment.rb` + `segment/{annotation,named_entity,token,overlaps,range_index,transformed,segmented,encoding}.rb`
(upstream `lib/rbbt/segment*.rb`, plan rows 1-8, 10). Tests:
`test/unit/scout/text/test_segment.rb`, `test/unit/scout/text/segment/`.

## The entity

A `Segment` is a String extended with `Scout::Text::Segment` — the string
itself carries position information relative to a source document:

```ruby
s = Scout::Text::Segment.setup("kinase", 8)
s.offset   # => 8
s.range    # => 8...14 (offset...offset+length)
s.eend     # => 13 (inclusive last offset)
```

- `Segment.setup(string, offset = nil, docid = nil)` annotates in place.
- `offset`/`docid` are the two annotations. `range`, `eend`,
  `segment_length` derive from them and the string length.
- `SegID` is the *identifier form*: `"docid:offset:eend"` (actually
  `docid:offset:len-1`). `SegID#segment` resolves back through the corpus
  annotation when one is attached.

### Ids: `segid` vs `annotid`

Two different ids exist and are **not** interchangeable:

- `Segment#segid` — positional id (`docid:range`), derived from the segment
  itself. `Segment#id` is aliased to `segid`.
- `SegmentAnnotation#annotid` — `segid:type:digest(info)`: a *typed* id that
  also digests the annotation values, so two annotations of the same span with
  different codes get different ids. `SegmentAnnotation#id` is aliased to
  `annotid`.

`AnnotID` is the entity form of an annotid string; `AnnotID#annotation`
resolves it back to a `SegmentAnnotation` via its segid + type.

## Class-level operations

- `Segment.sort(segments, inline = true)` — by default (`inline: true`)
  overlapping segments are ordered by length so nested ones sit adjacent to
  their container; `inline: false` falls back to a reverse offset sort.
- `Segment.overlaps(sorted)` — keeps segments overlapping the previous one
  (input must be `sort`ed and reversed). `Segment.clean_sort(segments)` =
  `sort` minus the overlapping ones.
- `Segment.split(text, segments, skip_segments = false)` — rewrites `text`
  into chunks carrying absolute offsets (`Segment.setup(chunk, text_offset)`).
  `skip_segments` controls whether each *matched* segment is emitted as its
  own chunk: `false` (default) yields `[pre, segment, pre, segment, ...]`;
  `true` yields only the between-segment text (segments skipped as chunks).
  Overlapping segments are always dropped via the negative-offset skip before
  chunking, regardless of this flag.
- `Segment.align(text, parts)` — inverse operation: sequentially `index`es
  parts into `text`, mutating each part to carry `pre_offset + offset`.
- `Segment.relocate(segment, original, target, pad = 20)` — finds the segment
  in `target` by whitespace-normalized context matching (±`pad` chars), raises
  `"Context not found in original text"` when it fails.
- `Segment.index(*args)` — delegates to `Segment::RangeIndex.index`.

## Overlaps

`SegmentRanges` is mixed into both `Segment` and `SegID`:

`pull`/`push` (expand/shrink a range), `make_relative`,
`range_in(other)`, `includes?(other)`, `overlaps?(other)`, `overlaps(list)`
(collect segments overlapping `self`). `SegmentRanges.collisions(main,
secondary)` is a **module-level** method (`SegmentRanges.collisions(...)`,
not `segment.collisions`) comparing two sorted collections.

## RangeIndex

`Segment::RangeIndex.index(segments, corpus = nil, persist_file = :memory)`
builds a `FixWidthTable` (scout-gear) mapping ranges → segids. `#[]` returns
`SegID`s annotated with the corpus. In-memory by default (`:memory`);
pass a path to persist. The FWT API used: `FixWidthTable.get(persist_file,
value_size, true)` + `add_range(data)`; on file mode the table is closed /
re-read around writes.

## Token

`Token` = `Segment` + `original` annotation.
`Token.tokenize(text, split_at = /\s|(\(\)|[-."':,])/, start = 0)` splits into
tokens; the pre-match arithmetic carries offsets, and **the capture group in
`split_at` becomes a token itself** (so a custom split can keep separators).
Default regex quirk (preserved from upstream): the semicolon is *not* in the
default split class, so `"a; b"` tokenizes to `["a;", "b"]` — `;` rides along
with the preceding token.

## Transformed

`Transformed` provides *offset-preserving* mutation through an undo stack
(`@transformed_segments` / `@transformation_stack`):

- `Transformed.transform(text, segments, replacement = nil, &block)` —
  replace the given segment(s) in `text` (a String or Proc `replacement`, or
  the block), recording the old values; returns the transformed text.
- `Transformed.with_transform(text, replace_segments, replacement = nil)` —
  transform, run the block, restore; yields the transformed text.
- `shift` — shift offsets of a segment to match the surrounding
  transformations; returns nil (skip) when the range overlaps an already
  transformed segment.
- `replace_segments(*segments, &block)`, `fix_segment(segment, &block)` —
  batch forms.
- `restore` — pops the last transformation stack frame.

Upstream shipped a commented-out `Segment::Transformed.sort` block (dead
code, upstream lines 186-211); it was dropped in the port.

## Segmented

`Segmented` is the chunk type produced by `Segment.split`: a Segment with a
`segments`/`parts` annotation holding the contained original segments.
`Segmented#[]` looks up by range. Used by the patterns NER (`match_chunks`).

## Encoding

`Segment.ascii(segment, replace = "?")` / `Segment.bad_chars(segment)` —
built on `Transformed`: `bad_chars` collects non-ASCII characters, `ascii`
replaces them via the transform stack (offsets stay correct).

## Deliberate quirks (preserved, locked by tests)

1. **`SegID#eend` uses the ID-string length.** `eend` on a SegID is
   `offset + self.length - 1` where `self` is the *id string*, not the
   segment text. For a real segment of the same span this coincidentally
   works only when lengths agree; the upstream behavior is kept verbatim and
   documented (test: `test/unit/scout/text/test_segment.rb`).
2. **`alias end eend`** — `end` is aliased to `eend` (needed by
   `Segment.relocate` and the range code paths). `end` *is* callable via an
   explicit receiver — `segment.end == segment.eend` — even though `end` is a
   reserved word when written as a bare method name. Kept verbatim.
3. **`Token` default split keeps `;`** with the preceding token (above).
4. **`NamedEntity#html` does not escape** the segment text (attribute
   quoting only). Kept; noted so nobody "fixes" it silently.
5. **`NamedEntity#entity` degrades to the raw code string** when no Entity
   format is registered for the entity type (scout-gear `Entity.formats`).

## NamedEntity

`NamedEntity` = `Segment` + `SegmentAnnotation` + annotations
`entity_type`, `code`, `score`. `entity_type` falls back to the `:type`
annotation. `report` renders a text summary; `html` renders the `<span
class='Entity' ...>` markup used by the brat/relationship views.
