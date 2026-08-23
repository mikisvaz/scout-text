# Inventory: bow + text/misc + relationship (`lib/rbbt/bow/*`, `lib/rbbt/text/misc.rb`, `lib/rbbt/relationship.rb`)

Source: `~/git/rbbt-text` @ HEAD `d6fc1d0ee50e7538ad8b294aed6eb24f9ecd1ffa` (read-only).

---

## 1. `lib/rbbt/bow/misc.rb` (91 loc) — Tier A

Load order side effects happen at **require time**:
- `Rbbt.share.wordlists.trigger_terms.define_as_url "http://zope.bioinfo.cnio.es/hpylori/..."` (4) —
  registers a URL for a *missing* share asset (`share/wordlists/trigger_terms` is not in the repo);
  only materialized if someone produces it.
- `$stopwords = Rbbt.share.wordlists.stopwords.read.scan(/\w+/)` (6) — **reads
  `share/wordlists/stopwords` eagerly** (the file is ONE line, 934 bytes, ~400 words).
- `$greek = { "alpha" => "a", ... }` (8-33) — 24-entry name→letter hash.
- `$inverse_greek` (35-36) — NOTE: built with `$greek.each{|l,s| $inverse_greek[s] = l}`, and since
  `$greek` maps 24 names onto only ~20 distinct letters, collisions lose entries (e.g. `$greek
  ["eta"]="e"` overwrites `$greek["epsilon"]="e"`); probe: `$inverse_greek["β"]` → nil (it only has
  latin letters as keys), `$inverse_greek` keys are the *letters* `["a","b","g",...]`.
- `class String` extensions (38-90):
  - `CONSONANTS = []` populated only if `Rbbt.datadir/wordlists/consonants` exists (39-42) — that
    file is NOT in share/, so the "too many consonants" heuristic at 63 always fires on 3+ consonant
    runs not in an empty list.
  - `is_special?` (45-68): the gene-name heuristic (only-consonants; contains spaces → false;
    length < 3 → false; digit+letter; `[A-Z]{2,}`; caps-mix; dashed word; 3+ consonant run).
  - `downcase_first` (71-76), `arabic` (80-89: I/II/III/IV/V/X → 1/2/3/4/5/10, else nil).

**Duplication finding**: `$greek` (24 pairs, name→latin-letter) vs `share/text/greek.tsv` (49 rows,
greek-char→name, e.g. `β\tbeta`, with both cases `Α/α`) serve different directions and are
**inconsistent in coverage**: tokens.rb uses `$greek`/`$inverse_greek` (tokens.rb:174-175, 184),
pubtator.rb:47-48 and `Misc.greek_characters` use the tsv. A port should unify (see
inventory-assets-bins-build.md for the tsv layout).

Probe: `$greek.keys.first(3)` → `["alpha","beta","gamma"]`; `$greek["beta"]` → `"b"`;
`Misc.greek_characters.class` → Hash, `Misc.greek_characters["β"]` → `"beta"`, keys include both
`"Α"` and `"α"`.

## 2. `lib/rbbt/bow/bow.rb` (89 loc) — Tier A (needs `stemmer`)

`module BagOfWords`:
- `words(text)` (16-26): `nil` → `[]`; **raises** `"Stopword list not loaded. Have you installed the
  wordlists? (rbbt_config prepare wordlists)"` if `$stopwords.nil?` (18); `text.scan(/\w+/)`
  downcased+stemmed (20), filtered by stopwords, `length > 2`, `/[a-z]/` (21-25).
- `bigrams(text)` (29-42): words + adjacent pairs (36).
- `count(terms)` (46-50), `terms(text, bigrams = true)` (55-62), `features(text, terms, bigrams =
  nil)` (67-71) — `count.values_at(*terms)` (70) so missing terms are nil, `weighted_features(text,
  weights)` (73-76).
- `class String#words/#bigrams` shortcuts (79-88).
`require 'stemmer'` at line 2 — the porter stemmer monkey-patch on String (`"brca1".stem`). Probe:
with stemmer present the words pipeline works; without it `NoMethodError` (verified: after only
`require "rbbt/bow/misc"`, `"brca1".stem` raised).
Test: test/rbbt/bow/test_bow.rb → 4 tests / 5 assertions PASS.

## 3. `lib/rbbt/bow/dictionary.rb` (189 loc) — Tier A (pure Ruby)

Three classes:
- `Dictionary` (1-12): term-count accumulator with a **dead `add(terms, &block)`** — block unused,
  and `@terms[term] += count` expects a Hash of term=>count.
- `Dictionary::TF_IDF` (14-116): `initialize(options)` limit default 500_000 (17-20); `add(terms)`
  (29-40) drops unseen terms once the vocabulary exceeds the limit (30-32); `df` (42), `tf` (50),
  `idf` (58), `tf_idf` (67); `best(options)` (76-103) caches per-options via `Misc.obj2digest`
  (77-79), selects terms by df window `[low, high]` (87-89), scores
  `@terms[term]/num_docs * log(1/df)` (93), `limit` truncation via `Hash[*best.sort...
  .slice(0, limit-1).flatten]` (98) — note `limit-1` off-by-one and `Hash[*...]` which fails on odd
  flattened lengths in modern Ruby for large sets; `weights` (105-114) = log(num_docs/docs[term]).
- `Dictionary::KL` (118-189): two TF_IDF dicts (pos/neg); `add(terms, c)` (130-133) routes `:+`/`'+'`;
  `kl` (135-152) with 0.000001/0.999999 clipping (144-147); `best(options)` (154-184) same clipping
  and `limit-1` truncation; `weights(options)` = best (186-188).
Test: test/rbbt/bow/test_dictionary.rb → 4 tests / 29 assertions, **1 failure** locally (existing
upstream failure, not environmental — worth re-checking which assert at port time).

## 4. `lib/rbbt/text/misc.rb` (5 loc) — Tier A

```ruby
module Misc
  def self.greek_characters
    @@greek_characters ||= Rbbt.share.text.greek.tsv
  end
end
```
Re-opens the global `Misc` to add `greek_characters`, memoized, reading `share/text/greek.tsv` **as
a TSV object** (not a hash) via the `Rbbt.share` resource. Consumers: pubtator.rb:47. Requires
`rbbt/text/misc` explicitly (pubtator.rb:4) — nothing else loads it.

## 5. `lib/rbbt/relationship.rb` (24 loc) — Tier A, and the collision with `segment/relationship.rb`

```ruby
module Relationship
  extend Annotation
  self.annotation :segment
  self.annotation :terms
  self.annotation :type
  ... def html ...
```
Used by `ner/brat.rb:2` (loads entities + relationships from .ann files, `Relationship.setup([tf,tg]
* "~" + "#" + type, ...)`) and by `ner/patterns.rb:117` (`match.extend Relationship`).

**Overlap/duplication**: `lib/rbbt/segment/relationship.rb` (4 loc) declares a *different*
`module Relationship` with `extend Entity; annotation :segments, :type` and no methods. It is
required by NOTHING (patterns.rb:4 has it commented out; no other require in lib/ or test/).
Resolution at port time:
- keep `lib/rbbt/relationship.rb` (functional, Annotation-based, has `html`),
- drop `lib/rbbt/segment/relationship.rb` (dead),
- OR merge their annotations (`:segment`, `:terms`, `:type`, `:segments`) into one entity.
The safest port = keep the Annotation one; the Entity one has zero users.

## 6. Cross-file dependency notes
- `bow/misc.rb` globals (`$stopwords`, `$greek`, `$inverse_greek`, `String#is_special?`) are
  consumed by: `rnorm/tokens.rb` (174-175, 184 via GREEK_RE/GREEK_LETTER_RE), `share/rnorm/
  tokens_default` (stopword/greek_letter/greek rules), `share/rner/config.rb` (`special do |w|
  w.is_special? end`), `rner.rb:205` (`mention.join(" ").is_special?`), `bow/bow.rb` ($stopwords).
  So **bow/misc must be ported before rnorm/rner**, or the globals replaced by a proper module.
- `String#arabic` (bow/misc.rb:80) is consumed by `share/rnorm/tokens_default`
  (`transform.roman do |t| [t.arabic, :number] end`).
- `stemmer` gem is required by bow.rb:2, patterns.rb:8, and lazily by token_trieNER.rb:14 — in a
  scout port either vendor a stemmer or make it optional (token_trieNER already guards with
  `if stem`).
