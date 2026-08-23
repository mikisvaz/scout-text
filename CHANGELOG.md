# CHANGELOG — scout-text 0.1.0 vs rbbt-text 1.6.0

Behavior changes vs the upstream source (working tree @ d6fc1d0). Every entry
is locked by a test; the locking test is named. `research/porting-plan.md`
§6 is the canonical prescription list.

## Deliberate bug fixes

- **B6 — dictionary `best` limit off-by-one.** `TF_IDF#best` /
  `KL#best` sliced `0, limit - 1`, so `best(:limit => 1)` returned nothing
  and the upstream test asserting exactly `limit` terms failed. Now
  `slice(0, limit)`; safe pair-wise Hash reconstruction replaces
  `Hash[*flat]`. Lock: `test_dictionary.rb` exact-limit + the previously
  failing upstream assertion.
- **B2 — `Corpus.claim` reset the claims registry.** `@claims = {}` on each
  call meant a second claim wiped the first. Now `@claims ||= {}` (additive).
  Lock: `test_corpus.rb#test_multiple_claims`.
- **B5 — `RegExpNER` `split_on_matches` dead branch.** A dead line made the
  true-branch always return a single chunk. Deleted; the port returns the
  correct chunk layout. Lock: `test_regexpNER.rb#test_split_on_matches`.
- **B10 — `rnorm` entrez Hash branch read the ivar.** `@to_entrez` instead
  of the `to_entrez` argument. Fixed. Lock: `test_rnorm.rb`
  Hash-branch test.
- **B1 — `nlp.rb` failed at require.** `extend LocalPersist` +
  `local_persist_dir` are rbbt-util-only and raised `NameError`. Deleted;
  caching now uses `Persist.persist(Digest::MD5.hexdigest(input), :string,
  :prefix => 'nlp', :dir => Scout::Text.tmp.nlp.find)`. Lock:
  `test_load.rb`.
- **B8 — duplicate `event_extraction` in genia.** The first (dead) def was
  deleted; one remains. Lock: source-scan assertion + behavior test.
- **B4 — spaCy `config` undefined `targetconfig`.** Now reads the tmp
  target actually written by `spacy init fill-config` and returns its path.
  Lock: `test_spacy.rb#test_config_target_branch` (CMD.cmd stubbed).
- **B3 — greek triple-source + path bug.** One table
  (`share/text/greek.tsv`, extended with a transliteration column) now
  derives `$greek`, `$inverse_greek` and `Misc.greek_characters`.
  `text/misc.rb` reads it via the bracket path (the dotted
  `Rbbt.share.text.greek.tsv` never resolved). `Misc.greek_characters`
  returns a Hash, not a Path. Lock: `test_greek.rb` (35 assertions).
- **B15 — bow/misc dead claim + eager stopwords.** The `trigger_terms` URL
  claim is gone; stopwords load lazily from the shipped asset (no share IO
  at require). Lock: clean-load probe.
- **B11 — `Misc.is_filename?` missing** (ngram). Replaced inline with
  `String === file && File.exist?(file)`. Lock: ngram suite 0 errors.
- **B12/B13/B14 — scout-swap verifications** (FixWidthTable API, `:both`
  semantics, TC adapter calls): no drift found except B13 below.

## Behavior changes from adopted decisions

- **U1 — greek unification delta.** `$inverse_greek` collisions now resolve
  **first-wins** (`e → epsilon`, `o → omicron`); upstream's literal hash was
  last-wins (`e → eta`, `o → omega`). Only `transform.greek_letter`
  outputs are affected. Documented in the tsv header and `doc/user/BagOfWords.md`.
- **U2 — entrez/PubMed are opt-in adapters.** Upstream required
  `rbbt/sources/entrez` at load of rnorm. The port keeps the core rbbt-free;
  `require 'scout/text/ner/rnorm/entrez'` /
  `scout/text/document/corpus/pubmed` register the resolvers/claims only
  when rbbt-sources is present. Without a resolver, `entrez_score` logs low
  and skips disambiguation (returns best codes).
- **U3 — vendored `Scout::Text::Paths.dijkstra`** (spaCy path search) —
  scout-ai is not a dependency.
- **U4 — GNormPlus ported behind a `:gnormplus`-tagged software claim.**
- **U5 — quarantine** (see below).
- **U6 — global compat accessors.** `$greek`/`$inverse_greek`/`$stopwords`
  are lazy globals; `String#is_special?/#downcase_first/#arabic` stay
  global (needed by shipped SimpleDSL configs).
- **U7 — version 0.1.0** (new gem identity, behavior deltas exist).

## Other deltas

- **B13 (`:both` array semantics, locked as-found).** On scout-gear,
  `property :x => :both` makes the property callable on an Array receiver
  but the block's `self` is the array — **no auto-collect**. Use
  `docs.collect{|d| d.prop}`; that is the shipped contract (upstream
  examples relied on it). Deviation W3 d1.
- **SpaCy `config` guard** — now funnels through `require_python!` (before:
  missing bridge would surface as a `NameError` deep in the method).
  Behavior change, W7 D5.
- **Optional-dependency guards** — `stemmer` (patterns `stem:`),
  `rest-client` (pubtator), `scout/python` (spaCy) all raise informative
  errors **on use** instead of at require. Locks: force-and-restore tests.
- **`tokens_default` shipped config rewritten** from `$greek`/`$stopwords`
  globals to `Scout::Text::Greek.*` / `Scout::Text.stopwords` accessors
  (semantics identical; the globals still work).
- **ngram helpers in plain Ruby** — upstream RubyInline C (`is_stop_letter`,
  `fast_start_with`) replaced with Ruby.
- **brat dead software claim dropped** (`Rbbt.claim Rbbt.software.opt.Brat`
  installed nothing used); parser now has 17 real assertions.
- **`bin/get_ppis.rb` quarantined** (5 missing requires; usage example only).
- **`Segment::Transformed.sort` dead commented block dropped**; ditto the
  commented `String#docid` block in `document.rb` and dead `self.sort` in
  `transformed.rb`.
- **rnorm `:defaul_value` typo dropped** (upstream misspelling).
- **Entrez registry block form** (`Scout::Text::Entrez.resolver { ... }`)
  now actually registers (upstream-ported reader/writer collision fixed in
  W6 D4).

## Preserved quirks (NOT changes — noted so nobody "fixes" them)

- `SegID#eend` uses the **id-string length** (`offset + self.length - 1`).
- `alias end eend` kept (needed by `relocate`-style code).
- `Token` default split keeps `;` attached to the preceding token.
- `NamedEntity#html` does not escape the segment text.
- `Relationship#html` backslash-newline layout reproduced verbatim.
- `Segmented#[]` range lookup semantics.

## Quarantine (U5)

8 lib files, `bin/get_ppis.rb`, 8 install scripts moved to `quarantine/`
(mirroring source paths, unshipped, with reasons + revival chains in
`quarantine/README.md`); `lib/rbbt/segment/tsv.rb` dropped outright
(entirely commented out; scout-gear `Persist::TSV` covers it).
