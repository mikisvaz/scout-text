# Porting: from rbbt-text to scout-text

What came from where, what changed and why. The canonical evidence lives in
[`../../research/`](../../research/) (ported verbatim from the audit); this
page is the navigable summary.

## Provenance

- Source: `~/git/rbbt-text` 1.6.0, HEAD `d6fc1d0`, working tree **including
  the uncommitted `lib/rbbt/document.rb` fix** (the diff is preserved in
  `research/baseline/rbbt-text-uncommitted.diff`; the snapshot used for the
  port is `research/raw/`).
- Result: 34 of 43 lib files ported, 8 quarantined, 1 dropped outright;
  9 of 17 share assets shipped (8 install scripts quarantined).
- Every ported file carries a header comment naming its upstream origin and
  the plan row it implements, so `git grep "Ported from rbbt-text"` lists the
  full mapping. The master file mapping table is
  `research/porting-plan.md` (D2) and the checklist is
  `research/inventory-index.md`.

## Namespace and layout rules

- All top-level rbbt-text modules became `Scout::Text::*`
  (`Segment`, `DocID`, `Document`, `NER`, `TokenTrieNER`, `NamedEntity`,
  `Relationship`, `NLP`, `BagOfWords`, ...). Because Ruby resolves constants
  lexically, method bodies kept referring to the short names unchanged.
- File layout mirrors upstream: `lib/scout/text/segment.rb` from
  `lib/rbbt/segment.rb`, `lib/scout/text/ner/token_trieNER.rb` from
  `lib/rbbt/ner/token_trieNER.rb`, etc.
- Deliberate exceptions kept **global**, on purpose: `String#is_special?`,
  `String#downcase_first`, `String#arabic`, and the memoized globals
  `$greek`, `$inverse_greek`, `$stopwords` (the shipped SimpleDSL configs
  depend on them - U6).
- `Misc.greek_characters` reopens the **top-level `Misc`** from
  scout-essentials (the original design reopened the shared rbbt `Misc`).
- No rbbt-util dependency: the two vendored pieces
  (`support/simple_dsl.rb` from rbbt-util 6.0.5, `support/paths.rb`
  following scout-ai's dijkstra) carry provenance headers.

## Deliberate bug fixes (B1-B16)

Each fix is locked by a regression test named in `CHANGELOG.md`. Summary:

| id | fix |
|---|---|
| B1 | `nlp.rb` raised `NameError` at require (`LocalPersist` is rbbt-util); replaced with `Persist.persist` |
| B2 | `Corpus.claim` reset the whole registry on every call; now additive |
| B3 | greek triple-source + dotted-path bug; unified into `share/text/greek.tsv`, bracket path |
| B4 | spaCy `config` read undefined `targetconfig`; now returns the written tmp config path |
| B5 | `RegExpNER#split_on_matches` dead line made the true-branch return one chunk |
| B6 | `TF_IDF#best`/`KL#best` off-by-one on `:limit` |
| B8 | duplicate `event_extraction` definition in genia (first def dead) |
| B10 | `rnorm` entrez Hash branch read `@to_entrez` instead of the argument |
| B11 | `Misc.is_filename?` missing (ngram); inlined `String === file && File.exist?(file)` |
| B15 | bow/misc dead URL claim removed; stopwords now lazy, no share IO at require |
| B3/B12/B13/B14 | scout-swap verifications (FixWidthTable API, `:both` semantics, TC adapter) |

## Adopted decisions (U1-U7)

| id | decision |
|---|---|
| U1 | greek: single tsv, first-wins inverse collisions (`e` -> epsilon, `o` -> omicron; upstream was last-wins) |
| U2 | entrez/PubMed are **opt-in** adapters (`require` under `rescue LoadError`); core stays rbbt-free |
| U3 | dijkstra vendored locally (scout-ai is not a dependency) |
| U4 | GNormPlus ported behind a `:gnormplus`-tagged software claim |
| U5 | quarantine for the not-yet-revivable parts (see [Quarantine.md](Quarantine.md)) |
| U6 | global compat accessors kept (`$greek`, `$stopwords`, String helpers) |
| U7 | version 0.1.0; behavior deltas documented |

B13 is locked **as-found**: on scout-gear, `property :x => :both` makes a
property callable on an Array receiver but the block's `self` is the array
(no auto-collect). The shipped contract is `docs.collect{|d| d.prop}`.

## Preserved quirks (do not "fix" these)

- `SegID#eend` is computed from the **id string length**
  (`offset + self.length - 1`).
- `alias end eend`.
- `Token` default split keeps `;` attached to the preceding token.
- `NamedEntity#html` does not escape the segment text.
- `Relationship#html` backslash-newline layout.
- `Segment#id` == `segid` vs `SegmentAnnotation#id` == `annotid`.

## Optional-dependency guards

`stemmer` (patterns `stem:`), `rest-client` (pubtator) and `scout/python`
(spaCy) are rescue-wrapped at require: the module always loads and a clear
error is raised **on use**. Without an entrez resolver, `entrez_score` logs
low and skips disambiguation.

## Audit trail

`research/` is the forensic record (not maintained docs):

- `research/inventory-index.md` - master checklist: file tiers, test
  inventory, coverage matrix links.
- `research/porting-plan.md` - the plan itself: constraints, decisions D1-D8,
  the full file-mapping table, wave DAG, U1-U7, bug list.
- `research/synthesis-report.md` - the six-item report the audit strategy
  required (hallucinations, omissions, cross-repo attribution, ...).
- `research/ecosystem-attribution.md` - which repository actually implements
  each dependency symbol.
- `research/baseline/` - verbatim snapshot of the source state the port was
  made from (HEAD sha, uncommitted diff, raw tree).
