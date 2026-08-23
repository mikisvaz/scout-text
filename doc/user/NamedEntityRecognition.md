# NER family

*User guide - named entity recognition.*

Source: `lib/scout/text/ner/*.rb` (plan rows 16-34) + `lib/scout/text/relationship.rb`
(row 39). Tests: `test/unit/scout/text/ner/`, tagged integration under
`test/integration/scout/text/ner/`.

## NER base

`Scout::Text::NER` (`ner/NER.rb`) — thin base: subclasses implement
`match(text)`. `Segmented`/chunk dispatch: `Segmented#<ner>` runs the NER over
each chunk (`ner.rb` defines the `Segmented` hook).

## TokenTrieNER

Dictionary matcher over a token trie (`ner/token_trieNER.rb`):

- `TokenTrieNER.new(type = nil, file = nil, options)` — the lexicon is the
  positional `file` argument (a TSV path, or a Hash of token-chain →
  code/type loaded by `define`); options `:longest_match`, `:slack`,
  `:split_at`, `:no_clean`, `:stem`, `:persist`.
- `TokenTrieNER.clean(token, stem = false)` — downcases, removes `-`,
  upcase-only tokens keep case, optional `stemmer` stemming.
- `match(text)` walks tokens through the trie; `:END` nodes produce
  `NamedEntity`s with code/type; `:PROCS` nodes hold regexp/proc keys (used
  by patterns).
- Persistence: `Persist.persist_tsv` with the `:marshal` serializer module
  (`TSVAdapter.serializer_module(:marshal)`) — scout-gear's serializer
  registration takes a module, not a Symbol (W4 deviation d2).
- `token_trie.index` / `follow` / `find` are the internal walk helpers;
  `add_range`-style FWT indexing is not used here.

Tests: 26 assertions adapted from upstream `test_token_trieNER.rb`.

## RegExpNER

DSL-defined regexps (`ner/regexpNER.rb`, `include Scout::Text::SimpleDSL`):

```ruby
rner = Scout::Text::RegExpNER.new
rner.define_regexp 'Chemical' => /([A-Z][a-z]+(?:ate|ide|ium))/
rner.match("Calcium channels")
```

- Tokens: `define_regexp` (string or regexp patterns, `type` key), transforms
  in `transform.<kind>`, comparisons in `compare.<kind>` (SimpleDSL).
- **`split_on_matches`** semantics (B5 fix, locked): with
  `:split_on_matches => true` the text is split at matches and the produced
  chunks are returned instead of the entities — upstream's dead line 47 made
  the true-branch always return a single chunk; the port returns the correct
  chunk layout. With false (default) it returns the matched entities.
## Finder

Lexicon lookup + normalization (`ner/finder.rb`):

```ruby
f = Scout::Text::Finder.new('test/fixtures/lexicons/genes.tsv')
f.add_instance(other_lexicon, :namespace => 'OTHER')
f.find('BRAF').first.code
```

Each `Finder::Instance` wraps a `Normalizer` (rnorm) for TSV lexicons or a
`RegExpNER` for a Hash lexicon; matches become `Finder::Match` entities with
`format`/`namespace`/`score` (`token_score`). The Ensembl web-service variant
from upstream tests is `:network`-tagged (`test/integration/.../test_finder.rb`).

## Brat (standoff format)

`ner/brat.rb` — reads `.ann` standoff files:

```
T1	Gene 0 4	BRAF
R1	Relation Arg1:T1 Arg2:T2
```

`Scout::Text::Brat.process(text)` parses three line kinds — entity (`T`),
note (`#`, which back-fills `.code` on the referenced entity) and relation
(`R`) — into `NamedEntity`/`Relationship` annotations. Brat attribute (`A`)
and event (`E`) lines are **not** handled. The parser tolerates dangling
references (locked: the shipped fixture deliberately contains an `R2` whose
`Arg1:T10` is absent, mirroring what our trimmed fixture produces). Upstream
`test_brat.rb` had zero assertions; the port has 17 (fixture
`test/fixtures/brat/sample.ann`, trimmed from upstream's inline document
24 → 22 entities, T10/T21 dropped).

## GNormPlus (external)

`ner/g_norm_plus.rb` (adopted U4): gene/protein normalization via the
GNormPlus Java tool, installed through a software claim:

```ruby
Scout::Text.software.opt.GNormPlus.find.produce  # :gnormplus tagged, compiles Java
```

`process(texts)` shells out and parses `PMID|t|`/`PMID|a|` headers plus
tab-separated `start <TAB> literal <TAB> code` mention rows. The parser is
locked offline against `test/fixtures/gnormplus/sample_output.tab`
(**synthesized** from the documented output format, not a captured file);
the real run is `:gnormplus`-tagged with an availability probe.

## Pubtator (external)

`ner/pubtator.rb` (B3 fix): NCBI PubTator REST annotations.

- `require 'rest-client'` is rescue-wrapped → `REST_AVAILABLE` flag +
  `require_rest!` raising an informative `RuntimeError` on use when the gem
  is absent (locked by force-and-restore of the flag).
- `pubtator_entities(pmids, concepts)` POSTs to the PubTator export API
  (`post_payload` is the single seam, stubbed in unit tests) and parses
  `PMID:...|t|`/`|a|` + mention rows.
- **Greek masking** (B3): entity text is matched with
  `Misc.greek_characters` transliteration applied (via
  `Scout::Text.share.text["greek.tsv"]`, bracket path), then mentions are
  `relocate`d onto the original text — the fixture exercises a
  greek-letter variant.
- Unit fixtures are **synthesized** from the documented response format; the
  live API is `:network`-tagged (with a connectivity probe).

## RNER (CRF++)

`ner/rner.rb`: a CRF++ sequence tagger + `NERFeatures` feature extraction.

- `require 'CRFPP'` is **lazy** — inside `NER#initialize`, so the module
  loads without the native binding; absence raises an informative
  `RuntimeError` (`CRFPP not available...`), not a `NameError`/`LoadError`
  (locked). `NER.new(nil)` raises "No model given" before that when no model
  path is supplied.
- Model config: `Scout::Text.share.rner["config.rb"]` (bracket path),
  loaded through the vendored SimpleDSL (`tokens`, `transform`,
  `compare`, `template`); `NERFeatures` unit tests cover the template
  golden output and the tokens regex.
- The upstream **BC2 model is not shipped** (license); training + tagger
  runs are `:crfpp`-tagged integration tests.

## Patterns

`ner/patterns.rb`: chunk-pattern relation extraction.

- `PatternRelExt.new(pattern_hash)` builds a `TokenTrieNER` over chunk
  patterns (`'NP[entity:Gene] with NP[entity:Gene]'`); `transform_key` /
  `transform_index` compile `NP[...]` tokens into `:PROCS` procs that test
  the chunk's contained segments (`chunk.segments`) for
  `NamedEntity`+code membership, and `[stem:x]` tokens into stemming procs.
- `match_chunks(chunks)` runs the trie over chunks (chunks are `Segment`s
  whose `segments` ivar holds their `NamedEntity`s) and extends matches with
  `Relationship`.
- **Stemmer is optional**: `STEMMER_MISSING` + a `NotImplementedError` guard
  in the `stem:` transform branch (force-and-restore locked).
- Full `match_sentences` needs Gdep chunks → `:gdep`-tagged integration.
- Shipped pattern data: `share/patterns/drug_induce_disease`.

## Relationship

`lib/scout/text/relationship.rb` (row 39): the **live** relationship module —
`Relationship` extends matched segments so they render the brat-style html
(`relationship.html` reproduces upstream's exact backslash-newline layout —
a quirk kept verbatim and pinned). The dead duplicate at upstream
`segment/relationship.rb` was quarantined (see below).

## Quarantine appendix

Not ported (moved to `quarantine/`, unshipped, mirroring source paths; see
`quarantine/README.md` for reasons + revival chains):

| file | why |
|---|---|
| `lib/rbbt/segment/relationship.rb` | dead duplicate of `lib/rbbt/relationship.rb` (zero requires); collides with the live one (B9) |
| `lib/rbbt/ner/{abner,banner,chemical_tagger,linnaeus,oscar3,oscar4}.rb` | rjb (Java bridge) based tools with dead/ancient download URLs |
| `lib/rbbt/nlp/open_nlp/sentence_splitter.rb` | rjb + OpenNLP model; model-name mismatch recorded (B7) |
| `bin/get_ppis.rb` | 5 missing requires, pre-refactor Corpus API (B16); kept as usage example |
| `share/install/software/{ABNER,BANNER,ChemicalTagger,Linnaeus,OSCAR3,OSCAR4,OpenNLP,StanfordParser}` | installs for the quarantined tools + one dead asset claimed by nothing |
| (dropped) `lib/rbbt/segment/tsv.rb` | entirely commented out; scout-gear `Persist::TSV` covers it |
