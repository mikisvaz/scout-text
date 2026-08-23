# Inventory: segment core (`lib/rbbt/segment.rb` + `lib/rbbt/segment/*`)

Source: `~/git/rbbt-text` @ HEAD `d6fc1d0ee50e7538ad8b294aed6eb24f9ecd1ffa` (read-only working tree).
All anchors are `file:line` in that tree. `Probe:` lines = results of `ruby -I lib` one-liners run in the
source repo (rbbt-util 6.0.5 installed as a shim over scout-essentials/scout-gear).

Files covered here (11): `lib/rbbt/segment.rb`, `segment/{annotation,named_entity,token,overlaps,
range_index,transformed,segmented,relationship,encoding,tsv}.rb`.

---

## 1. `lib/rbbt/segment.rb` (200 loc)

Purpose: defines the two central entity types `SegID` (string ids pointing at a document range) and
`Segment` (an annotated String with `offset`/`docid`), plus the module-level geometry algorithms
(sort/overlaps/split/align/relocate/index). It is the load-order root: lines 195-199 require
`range_index`, `overlaps`, `transformed`, `segmented`, `encoding` (NOT `token`, `named_entity`,
`relationship`, `tsv`).

### `SegID` (lines 5-46)
`extend Entity`, `self.annotation :corpus` (line 7). Id format: `"docid:begin..end"`, i.e.
5 colon-separated parts where parts 0-3 are the docid and part 4 the range (line 10, 14).

| method | anchor | behavior |
|---|---|---|
| `_parts` | segment.rb:9 | memoized `split(":")` |
| `range` | segment.rb:13 | `Range.new(*_parts[4].split("..").map(&:to_i))` |
| `docid` | segment.rb:17 | `DocID.setup(_parts[0..3] * ":")` |
| `offset` | segment.rb:21 | `range.begin` |
| `eend` | segment.rb:25 | `offset.to_i + length - 1` — **note: uses `length` of the id STRING**, so SegID.eend == range.end only when the id is a bare range; see Probe below |
| `segment_length` | segment.rb:29 | `range.end - range.begin + 1` |
| `property :segment` (single) | segment.rb:33 | resolves docid→document, returns `document[range]` as a Segment |
| `property :segid` | segment.rb:42 | self |

Probe (`ruby -Ilib -e 'require "rbbt/segment"; ...'`):
`SegID.setup("a:b:t:1:2..5")` → `_parts=["a","b","t","1","2..5"]`, `range=2..5`, `offset=2`,
`segment_length=4`, `eend` = 2 + length("a:b:t:1:2..5") - 1 = 2+13-1 = 14 (**not** 5). SegID is meant
to be consumed via `segment`/`range`, not via `eend`.

### `Segment` (lines 48-193)
`extend Entity`, `self.annotation :offset, :docid` (line 50). A Segment IS a String subclass-wise
entity: `segment_length == length` (52), `eend = offset.to_i + length - 1` (57), `alias end eend`
(61), `range = (offset.to_i..eend)` (63). All offset arithmetic is nil-tolerant (`offset.to_i`
everywhere), so segments with nil offset survive sorting but are skipped in some paths.

- `property :segid` (67): `[docid, range] * ":"` → `"namespace:code:type:digest:begin..end"`.
  `alias id segid` (71). `property :segment` (73) returns self.

Class methods (the "geometry engine", all operating on collections of Segments/SegIDs):

| method | anchor | signature | behavior |
|---|---|---|---|
| `Segment.sort` | segment.rb:77 | `sort(segments, inline = true)` | inline=true: stable comparator handling nil/nil-offset (0 / -1 / +1, lines 81-86), non-overlapping → by offset (87-88), overlapping → by segment_length ascending, i.e. inner-first (90). inline=false: `sort_by offset` then `.reverse` (94) |
| `Segment.overlaps` | segment.rb:98 | `overlaps(sorted_segments)` | input MUST be sorted; returns the members of any overlapping pair (102-105), by walking reversed and comparing `range.end > last` |
| `Segment.clean_sort` | segment.rb:110 | `clean_sort(segments)` | `sort` → drop nil-offset → delete the overlapping ones found by `overlaps` (keeps the inner/shorter, drops the outer) |
| `Segment.split` | segment.rb:120 | `split(text, segments, skip_segments = false)` | chunks text into Segment pieces at segment boundaries; `skip_segments=true` drops the segment bodies (143-147). Mutates nothing; builds fresh chunks with `Segment.setup(chunk, text_offset)` (137, 145, 156). Overlap case `offset < 0` → skip (133). Probe: `Segment.split("The gene TP53 is important.", [Segment.setup("TP53",9)])` → 3 chunks `"The gene "`, `"TP53"`, `" is important."` |
| `Segment.align` | segment.rb:163 | `align(text, parts)` | walks `text.index part` progressively (167-171) to set offsets on already-extracted substrings; returns the array; **mutates `parts` in place** (used by `Document.define`, document/annotation.rb:9) |
| `Segment.relocate` | segment.rb:175 | `relocate(segment, original, target, pad = 20)` | fuzzy re-anchoring between two versions of the same text: builds a whitespace-normalized context window (182-183), finds it in target (184), raises `"Context not found in original text"` (185) if absent, then sets `segment.offset` (186). Used by pubtator.rb:51 |
| `Segment.index` | segment.rb:190 | `index(*args)` | delegates to `Segment::RangeIndex.index` |

## 2. `lib/rbbt/segment/annotation.rb` (60 loc)

Requires `rbbt-util`, `rbbt/segment`, `rbbt/entity` (lines 1-3).

### `AnnotID` (lines 5-32)
String id for a *typed* annotation: `"segid:type:digest_of_info"` (line 15, 52).
`extend Entity`, `include SegID`, `annotation :corpus`. `_parts` (10) splits on ":".
`segid` = parts 0-4 (14), `type` = part 5 (18), `property :annotation` (22) resolves the segment and
re-setups it as SegmentAnnotation with its type, `property :annotid` = self (28).

### `SegmentAnnotation` (lines 34-59)
`extend Entity`, `include Object::Segment` (35-36), `annotation :type` (37).
- `property :segid` (39): accepts SegID or Segment (41-46), raises `"Unknown object"` (47) otherwise.
- `property :annotid` (51): `[segid, type, Misc.obj2digest(self.info)] * ":"`.
- `alias id annotid` (55) — for SegmentAnnotation, `id` is the *annotid* (typed+digested), unlike
  plain `Segment#id` == segid (segment.rb:71). Deliberate distinction.
- `property :annotation` (57) returns self.

## 3. `lib/rbbt/segment/named_entity.rb` (54 loc)

`module NamedEntity; extend Entity; include Segment; include SegmentAnnotation`
(lines 4-7), `self.annotation :entity_type, :code, :score` (9).
- `entity_type` (11): falls back to `annotation_values[:type]` — the SegmentAnnotation `type`
  and NamedEntity `entity_type` are interchangeable on read.
- `report` (15), `html` (25): renders a `<span class='Entity' ...>` with attr-entity-* attributes;
  title = `[entity_type, code] * " - "` (26).
- `entity` (40): resolves a code like `"Organism:9606"` into a typed entity via
  `Entity.formats` / `Entity.format` (45-49) — depends on external `rbbt-entity`-style format
  registrations; in scout this maps to `Scout::Entity` formats. Returns the raw string if no
  format matches.

Probe: `NamedEntity.setup("TP53", :offset=>4, :entity_type=>"Gene", :code=>["gene1"])` →
`entity_type "Gene"`, `code ["gene1"]`, `html` → `<span class='Entity' attr-entity-type='Gene'
attr-entity-code='gene1' ...>TP53</span>`.

## 4. `lib/rbbt/segment/token.rb` (23 loc)

`module Token; extend Entity; include Segment; self.annotation :original` (3-7).
Single class method `Token.tokenize(text, split_at = /[\s.,;:]/)` (9-22): scans with the regexp,
pushes `pre_match` and captures, tail at the end (19); each token is `Token.setup(token, :offset =>
start)`. Offsets are computed by accumulating `matchdata.end(0)` (15).

Probe: `Token.tokenize("TP53, is; here")` → `["TP53", ",", "is;", "here"]` (note `;` is not a split
char in the default regexp; the trailing `;` rides along). `Token.tokenize("a(b)c")` →
`["a", "(", "b", ")", "c"]`.

## 5. `lib/rbbt/segment/overlaps.rb` (71 loc) — `SegmentRanges`

Mixed into both `Segment` and `SegID` (65-71) so id-level and text-level objects share geometry.
All instance methods:
- `pull(offset)` (2) / `push(offset)` (12): offset translation when moving between coordinate
  spaces; nil-offset propagates as nil.
- `make_relative(segments, &block)` (22): push offset / yield / pull offset — used for nested
  annotations (sentence-relative vs document-relative).
- `range_in(container = nil)` (32): raises `"No offset specified"` (33); handles Segment container
  (35-36) and Integer container (37-38), else own range.
- `includes?(segment)` (44), `overlaps?(segment)` (49), `overlaps(segments)` (54) — plain
  predicate/select helpers.
- `self.collisions(main, secondary)` (58): members of `secondary` overlapping any of `main`.

## 6. `lib/rbbt/segment/range_index.rb` (34 loc) — `Segment::RangeIndex`

`index(segments, corpus = nil, persist_file = :memory)` (9): builds a
`FixWidthTable.get :memory, value_size, true` with `add_range` (23-24) mapping
`segid → [range.begin, range.end]`, wrapped in `Persist.persist("Segment_index", :fwt, ...)` (13).
Result is `extend`ed with `Segment::RangeIndex` and given `.corpus` (29-30). `[]` (4) overrides to
`SegID.setup(res, :corpus => corpus)` so lookups return SegIDs.

Dependencies to port: `FixWidthTable` exists in scout-gear
(`scout/persist/tsv/adapter/fix_width_table.rb`, `.../engine/fix_width_table.rb`) — check exact API
(`get`, `add_range`, prefix flag) at port time.

## 7. `lib/rbbt/segment/transformed.rb` (213 loc) — `Transformed`

In-place text transformation with offset bookkeeping, the engine behind masking/unmasking.
- `Transformed.transform(text, segments, replacement = nil, &block)` (3): extends text and
  `replace_segments` (8). Mutating; returns text (10).
- `with_transform(text, replace_segments, replacement = nil)` (13): transform → `yield` →
  `restore(segments, true)` (22). Result must be an Array of Segments or it becomes `[]` (20).
  Probe: `Transformed.with_transform("The TP53 gene", [Segment.setup("TP53",4)], "GENE"){ Token.tokenize(t).length }`
  → returns `[]` (not the count) because the block returned an Integer; the *text* is restored.
  Probe: `Transformed.transform(t2, segs, "GENE")` → t2 becomes `"The GENE gene"`, then
  `t2.restore([Segment.setup("GENE",4)], true)` → `["TP53"]` and t2 back to `"The TP53 gene"`.
- State: `attr_accessor :transformed_segments, :transformation_stack` (25). `@transformed_segments`
  is `{segment.object_id => [orig_range, diff, updated_text, updated_range, size]}` (131);
  `@transformation_stack` is a stack of arrays of object ids (136).
- `shift(segment_o)` (27): computes [begin_shift, end_shift] for a range against the accumulated
  transformations, walking `@transformed_segments.sort_by{|id,info| info.last}` (32). Returns nil
  for inside/partial-overlap cases (48-55) and raises `"Unknown overlaps: ..."` (57).
- `replace_segments(segments, replacement = false, strict = false, &block)` (64): accepts Segment
  or String segments (74-81, Strings are scanned and aligned), filters by shift/offset validity
  (83-90), then for each `Segment.clean_sort`-ordered segment (92) computes updated range/text
  (102-107), warns `"Range outside of segment: ..."` and skips on nil (109), replaces the text
  (129) and records the transformation (131). `diff = new.length - segment.segment_length` (127).
- `fix_segment(segment, range, diff)` (139): case on before/after/includes; raises
  `"Segment overlaps with transformation: ..."` (150).
- `restore(segments = [], first_only = false)` (156): pops the stack (160), rewrites text
  (`self[new_range] = text`, 165), fixes the passed segments via `fix_segment`, and on failure
  `Log.low "Skipped: " + $!.message` (172) and drops the segment.
- Lines 186-211 are a fully commented-out `self.sort` (dead code).

## 8. `lib/rbbt/segment/segmented.rb` (13 loc) — `Segmented`

`extend Annotation; self.annotation :segments` (5-6). Single method
`split_segments(skip_segments = false)` → `Segment.split(self, @segments, skip_segments)` (8-10).
Used by `NER#entities` (NER.rb:17) and patterns.rb:127.

## 9. `lib/rbbt/segment/relationship.rb` (4 loc) — DEAD/BROKEN

`module Relationship; extend Entity; self.annotation :segments, :type; end`. **Not required by
`segment.rb` nor by anything in lib/** (patterns.rb:4 has `#require 'rbbt/segment/relationship'`
commented out). It collides with `lib/rbbt/relationship.rb`, which defines `Relationship` with
`extend Annotation` and `annotation :segment, :terms, :type` + `html` (used by brat.rb:2,
patterns.rb:117). See inventory-bow-misc.md §5.

## 10. `lib/rbbt/segment/encoding.rb` (17 loc)

- `Segment.bad_chars(text)` (3): returns Segments for every non-ASCII char (5-9).
- `Segment.ascii(text, replace = nil, &block)` (13): defaults replace to `"?"` (15) and wraps in
  `Transformed.with_transform` (16). OpenNLP sentence splitter calls this
  (open_nlp/sentence_splitter.rb:36).

## 11. `lib/rbbt/segment/tsv.rb` (41 loc) — DEAD

Every line is commented out (`#module Segment ... #end`). It used to implement
`set_tsv_fields` / `add_tsv_fields` (former TSV serializer for annotations). No require of it
exists anywhere. Port decision: skip (or reimplement if scout needs TSV serialization of segments,
which scout-gear's `Persist::TSV` already provides).

---

## Dependencies (external to this file set)
- `rbbt-util`/`rbbt/entity` → in scout: `scout-essentials` `Entity`/`Annotation`
  (`lib/scout/entity.rb`, `lib/scout/annotation.rb`).
- `Persist.persist` + `FixWidthTable` (range_index.rb:13, 23) → scout-gear
  `scout/persist`, `scout/persist/tsv/adapter/fix_width_table.rb` (API names must be verified).
- `Log.warn/low`, `Misc.digest/obj2digest/fingerprint` → scout-essentials `Scout::Log`,
  `Scout::Misc`.
- No network, no subprocess, no C extension in this file set (pure Ruby). Tier A.

## Tests covering these files (from test/ scan)
- segment.rb → test/rbbt/test_segment.rb (19 asserts), test/rbbt/segment/test_overlaps.rb (14),
  test/rbbt/segment/test_encoding.rb (4)
- annotation.rb → test/rbbt/segment/test_annotation.rb (5), test/rbbt/document/test_annotation.rb (20)
- named_entity.rb → test/rbbt/segment/test_named_entity.rb (12)
- token.rb → covered indirectly via test/rbbt/ner/test_token_trieNER.rb (26)
- transformed.rb → test/rbbt/segment/test_transformed.rb (42 asserts, 16 tests)
- overlaps.rb → test/rbbt/segment/test_overlaps.rb (126 assertions in 4 tests)
- range_index.rb → test/rbbt/segment/test_range_index.rb (3)
- segmented.rb → indirectly via test/rbbt/ner/test_NER.rb, test_patterns.rb
- relationship.rb (segment/) → none (dead)
- tsv.rb → none (dead)
- encoding.rb → test/rbbt/segment/test_encoding.rb

Probe results summary (all with `ruby -I~/git/rbbt-text/lib`, rbbt-util shim installed):
- `Segment.split`, `Segment.align`, `Transformed.transform/restore`, `Token.tokenize`,
  `RegExpNER` hash & DSL config, `TokenTrieNER` (TSV merge + match, offset/code/entity_type all
  correct: `match("The TP53 gene")` → offset 4, code `["gene1"]`, entity_type "Gene") all work.
- `Misc.greek_characters` needs `require "rbbt/text/misc"` (segment.rb alone does not load it);
  `Segment.ascii`/`Transformed` need explicit `require "rbbt/segment/transformed"` — the
  bottom-of-file requires in segment.rb (195-199) DO cover transformed, so plain
  `require "rbbt/segment"` is sufficient.
