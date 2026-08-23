# Spot-check log: reference doc vs live rbbt-text (HEAD d6fc1d0ee50e7538ad8b294aed6eb24f9ecd1ffa, plus uncommitted doc.rb change)

All commands run read-only against `~/git/rbbt-text` (working tree). `wc -l` = physical lines.
LOC = physical lines unless noted. file:line anchors point at the working tree.

## SC-1 segment.rb exists, defines SegID + methods (offset, range, self.sort, self.overlaps, self.split, self.align, self.index)
RESULT: **OK with nuance**
Evidence:
- `ls lib/rbbt/segment.rb` -> exists; `wc -l` -> 200
- SegID: `lib/rbbt/segment.rb:5 module SegID`; methods `_parts`(9), `range`(11), `docid`(17), `offset`(22), `eend`(26), `segment_length`(30), `property :segment`(34), `property :segid`(41)
- Segment: `lib/rbbt/segment.rb:46 module Segment`; `self.sort`(67), `self.overlaps`(95), `self.clean_sort`(108), `self.split`(115), `self.align`(157), `self.relocate`(169), `self.index`(190)
- Nuance: `self.overlaps`, `self.sort`, `self.split`, `self.align`, `self.index` are defined on `module Segment` (NOT SegID) as claimed in the task wording; SegID gets `range`/`offset` and (via includes) `SegmentRanges`. `self.index` delegates to `Segment::RangeIndex.index` (`lib/rbbt/segment/range_index.rb:9`).

## SC-2 lib/rbbt/segment/tsv.rb entirely commented out
RESULT: **OK**
Evidence: `wc -l lib/rbbt/segment/tsv.rb` -> 41; `grep -vc '^\s*#' tsv.rb` -> 0 non-comment/non-blank lines; file starts `#module Segment`.

## SC-3 transformed.rb exists (~200 loc) with Transformed.transform and with_transform
RESULT: **OK with nuance (213 not ~200)**
Evidence: `wc -l lib/rbbt/segment/transformed.rb` -> 213; `module Transformed`(1); `self.transform`(3); `self.with_transform`(13); `shift`(27); `replace_segments`(64); `fix_segment`(139); `restore`(156).

## SC-4 document/corpus.rb uses Persist.open_tokyocabinet and a claims DSL
RESULT: **OK with nuance (claims DSL is single-namespace, not a registry)**
Evidence: `lib/rbbt/document/corpus.rb:7 Persist.open_tokyocabinet(corpus, false, :single, "BDB")`; `:44-53` reads `Document::Corpus.claims`; `:58-63` defines `self.claims` accessor + `def self.claim(namespace, &block)` which RE-INITIALIZES `@claims = {}` each call (only one namespace claimable at a time). Reference doc's "claims registry" → adjusted to "single-namespace claim".

## SC-5 ner/token_trieNER.rb is ~328 loc
RESULT: **OK (exactly 328)**
Evidence: `wc -l lib/rbbt/ner/token_trieNER.rb` -> 328; class TokenTrieNER(7); `self.tokenize`(44); `index_for_tokens`(109); `process`(145); `follow`(184); `find_fail`(200); `find`(213); `initialize`(257); `merge`(281); `match`(307); persistence via `Persist.persist_tsv(file,...)`(269).

## SC-6 rnorm requires rbbt/sources/entrez
RESULT: **OK**
Evidence: `lib/rbbt/ner/rnorm.rb:5 require 'rbbt/sources/entrez'` (rbbt-sources gem: `/…/rbbt-sources-3.4.1/lib/rbbt/sources/entrez.rb`). Also requires `rbbt/bow/bow.rb`(6) and rnorm/tokens.rb requires `rbbt/util/simpleDSL`(1).

## SC-7 spaCy.rb requires rbbt/network/paths and uses RbbtPython
RESULT: **OK**
Evidence: `lib/rbbt/nlp/spaCy.rb:4 require 'rbbt/util/python'`; `:5 require 'rbbt/network/paths'`; `:27 RbbtPython.run :spacy do`; `:41/:77 RbbtPython.iterate`. `RbbtPython` is REAL code in rbbt-util 6.0.5 (`lib/rbbt/util/python.rb:9 module RbbtPython`, 152 lines, + run/paths/script/util).

## SC-8 bin/get_ppis.rb requires files that do not exist in lib/ (list exists/missing)
RESULT: **FIXED (doc said only 3 missing; 5 are missing)**
Evidence: `grep -n require bin/get_ppis.rb`:
- line 3 `rbbt-util` → gem OK
- line 4 `rbbt/corpus/corpus` → **MISSING** lib/rbbt/corpus/corpus.rb
- line 5 `rbbt/corpus/sources/pubmed` → **MISSING** lib/rbbt/corpus/sources/pubmed.rb
- line 7 `rbbt/sources/pubmed` → **MISSING** locally (provided by rbbt-sources gem)
- line 9 `rbbt/ner/token_trieNER` → **EXISTS**
- line 11 `rbbt/ner/chemical_tagger` → **EXISTS** (but requires rjb)
- commented: `rbbt/annotations/relationships/ppi`(6), `rbbt/ner/annotations`(8), `rbbt/ner/annotations/transformed`(10) → all MISSING

## SC-9 bow/misc.rb contains $greek hash AND share/text/greek.tsv exists (duplication)
RESULT: **OK (duplication confirmed)**
Evidence: `lib/rbbt/bow/misc.rb:8 $greek = {` (24 `=>` pairs in lines 8-34, builds `$inverse_greek` at :35-36); `share/text/greek.tsv` exists, 51 lines (49 non-comment data rows, format `Α<TAB>Alpha`). Also `lib/rbbt/text/misc.rb:2-3 Misc.greek_characters` reads the SAME tsv via `Rbbt.share.text.greek.tsv` → triple-source-of-truth.
Extra finding: `lib/rbbt/bow/misc.rb:4 Rbbt.share.wordlists.trigger_terms.define_as_url "http://zope.bioinfo.cnio.es/..."` → `share/wordlists/` contains ONLY `stopwords`; `trigger_terms` is never present in-tree.

## SC-10 gem list claims
RESULT: **OK with nuance**
Evidence (`gem list` on ruby 3.3.1): scout-essentials 1.9.0, scout-gear 10.12.2, scout-rig 0.2.6, scout-ai 1.2.6, rbbt-util 6.0.5, rbbt-dm 1.3.1, rbbt-sources 3.4.1, stemmer 1.0.1, pycall 1.5.2, rest-client 2.1.0, RubyInline 3.14.0, method_source 1.1.0, tokyocabinet 1.32.0. `gem list rjb` → EMPTY (absent, as claimed).
Nuance: doc omitted rbbt-sources 3.4.1 (needed for entrez/pubmed) → added.

## SC-11 file/LOC counts
RESULT: **FIXED**
Evidence:
- `find lib -type f | wc -l` -> **43** files
- `find lib -type f -print0 | xargs -0 wc -l | tail -1` -> **4302** physical LOC (3530 non-blank, 3319 non-blank-non-comment)
- `find test -type f | wc -l` -> **38** files (37 `test_*.rb` + `test_helper.rb`)
- reference doc claimed "~106 files, ~3538 LOC in lib/" → wrong: 106 is the WHOLE-repo file count (105 tracked + 1 ignored gem in pkg/), and 3538 undercounts lib/ physical LOC (that number ≈ non-blank lines). Fixed to: lib/=43 files/4302 LOC; repo=105 tracked files; tests=38 files.

## SC-12 version
RESULT: **OK**
Evidence: `cat VERSION` -> `1.6.0` (no newline). gemspec `rbbt-text.gemspec` is jeweler-generated; gemspec name `rbbt-text` (Rakefile:6).

## SC-13 README/doc/*.md/*.rdoc absence
RESULT: **OK**
Evidence: `find ~/git/rbbt-text -path .git -prune -o \( -iname 'README*' -o -iname '*.md' -o -iname '*.rdoc' -o -type d -name doc \) -print` → nothing. Top level: `.git .gitignore .vimproject LICENSE Rakefile VERSION bin lib pkg share test` + `rbbt-text.gemspec`.

## SC-14 uncommitted diff (corpus_path/get_corpus → corpus)
RESULT: **OK**
Evidence: `git status --porcelain` → ` M lib/rbbt/text.rb`… actually ` M lib/rbbt/document.rb`; `git diff` → 2 hunks, 3+/3-:
- hunk @@ -19,7: `case corpus_path.path` → `case corpus_path`
- hunk @@ -40,11: two `self.get_corpus[...]` → `self.corpus[...]`
Saved verbatim to `research/baseline/rbbt-text-uncommitted.diff`. Matches the claim.

## SC-15 rjb-bound NER list
RESULT: **FIXED (g_norm_plus is NOT rjb; genia is NOT rjb)**
Evidence: `grep -l 'rjb' lib/rbbt/ner/*.rb lib/rbbt/nlp/**/*.rb` → abner, banner, chemical_tagger, linnaeus, oscar3, oscar4 (ner) + open_nlp/sentence_splitter (nlp). `grep -c rjb` on genia/sentence_splitter.rb and g_norm_plus.rb → 0 each.
- g_norm_plus: java via `CMD.cmd_log("java …GNormPlus.jar…")` (`lib/rbbt/ner/g_norm_plus.rb:70`) + `Rbbt.claim Rbbt.software.opt.GNormPlus, :install`(:6) → external java process, not rjb.
- genia/sentence_splitter: `Rbbt.claim … Geniass`(:5) + `require …Geniass.so`(:182) → native C .so extension, not rjb.
Reference doc listed both as rjb-bound → corrected.

## SC-16 Segment split semantics (SegmentSpan?)
RESULT: **FIXED**
Evidence: `grep -rn 'SegmentSpan' lib/` → none. `Segment.split` returns plain `Segment`-annotated strings (`lib/rbbt/segment.rb:115-155`, uses `Segment.setup(chunk, text_offset)`). No SegmentSpan class exists.

## SC-17 annotation.rb contents (words/knowlture?)
RESULT: **FIXED**
Evidence: `lib/rbbt/segment/annotation.rb` (60 lines) defines `AnnotID`(:5, `segid`,`type`,`annotation`,`annotid`) and `SegmentAnnotation`(:34, `segid`,`annotid`, `alias id annotid`, `annotation`). It does NOT define `words`, `knowlture`, `Segment.sort`, `Segment.overlaps`, and has no docid/corpus annotations of its own beyond AnnotID's `:corpus`. The reference doc's "AnnotID, SegmentAnnotation: type/docid/corpus, Segment.sort, Segment.overlaps, words, knowlture?" → corrected to the real API. `words` exists only in `lib/rbbt/bow/bow.rb:81 def words`; `knowlture` appears NOWHERE in lib/ (the "?" in the doc was justified: remove).

## SC-18 Token.regexp_split
RESULT: **FIXED**
Evidence: `grep -rn 'regexp_split' ~/git/rbbt-text` → no match. `lib/rbbt/segment/token.rb:9 def self.tokenize(text, split_at = /\s|(\(|\)|[-."':,])/, start = 0)` is the actual API.

## SC-19 NER base class API
RESULT: **FIXED**
Evidence: `lib/rbbt/ner/NER.rb` (23 lines): only `def entities(text, protect = false, *args)`(:6) handling Array/Segmented; NO class methods, NO merge helpers. Subclasses implement `match`.

## SC-20 segment/relationship.rb vs relationship.rb duplication
RESULT: **OK (documented nuance)**
Evidence: `lib/rbbt/segment/relationship.rb` (7 lines): `module Relationship; extend Entity; annotation :segments, :type` — a DIFFERENT, near-duplicate of `lib/rbbt/relationship.rb` (24 lines): `extend Annotation; annotation :segment, :terms, :type; def text/html`. Brat uses the latter (`lib/rbbt/ner/brat.rb:2`). Worth flagging as dead/ambiguous code for the port.

## SC-21 tests purity
RESULT: **OK with nuance**
Evidence: pure-ruby (no rjb/python in test bodies): test_token_trieNER, test_rner, test_rnorm, test_transformed (uses rexml/document), test_overlaps, test_document, test_segment(test/rbbt/test_segment.rb), etc. Integration-needed: abner/banner/oscar4/genia/open_nlp/spaCy/g_norm_plus/linnaeus/chemical_tagger (java/python/REST). NOTE `test/test_spaCy.rb` requires `rbbt/document/corpus` too; `test/rbbt/ner/test_pubtator.rb` is REST+corpus; `test/rbbt/ner/test_brat.rb` uses `Rbbt.claim Brat` software. No `test/data` dir (`find test -type d` shows only directories).

## SC-22 ecosystem mapping claims
RESULT: **OK with additions**
Evidence:
- rbbt-util 6.0.5 `lib/rbbt/annotations.rb`, `rbbt/entity.rb`, `rbbt/tsv.rb`, `rbbt/persist.rb` are shims (`Rbbt.require_instead 'scout/annotation'` etc.).
- `SimpleDSL` (`rbbt-util/lib/rbbt/util/simpleDSL.rb`, 92 lines, NOT a shim) is absent from scout-essentials/gear/rig/ai/camp/web (checked `gem contents` greps) → vendoring still needed.
- `Persist.open_tokyocabinet` exists in scout-gear 10.12.2 `lib/scout/persist/tsv/adapter/tokyocabinet.rb:13`.
- `FixWidthTable` in scout-gear (`lib/scout/persist/engine/fix_width_table.rb`) — used by `Segment::RangeIndex` via `FixWidthTable.get :memory` (`lib/rbbt/segment/range_index.rb:23`).
- `ScoutPython` in scout-rig 0.2.6 `lib/scout/python.rb:8`.
- `scout/network/paths.rb` exists in scout-ai 1.2.6 (`lib/scout/network/paths.rb`) as claimed.
- `Scout.claim`-equivalent: scout-essentials `lib/scout/resource/produce.rb:6 def claim(path, type, content = nil, &block)`; `Scout.share`/pkgdir via `lib/scout/resource.rb:61`.
