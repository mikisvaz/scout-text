# Bag of words, dictionaries, greek, stopwords

*User guide - bag-of-words and lexical utilities.*

Source: `lib/scout/text/bow/{misc,bow,dictionary}.rb`, `lib/scout/text/text/misc.rb`
(plan rows 40-43). Tests: `test/unit/scout/text/bow/`.

## BagOfWords

`Scout::Text::BagOfWords` (`bow/bow.rb`):

- `BagOfWords.words(text)` — tokens **minus stopwords**, filtered to
  `word.length > 2`, optionally stemmed (`stem: true`). Note the header
  comments upstream were wrong on two counts and were corrected in the
  port: the stopwords come from the `bow/misc` wordlist asset (not from
  inside `bow.rb`), and the length filter is `> 2` (not `>= 3`).
- `BagOfWords.count(text)` — token → frequency hash.
- `stem:` uses the `stemmer` gem, rescue-wrapped at require: absence raises
  an informative error **on use**, the module still loads.
- String helpers stay **global** (adopted U6): `String#is_special?`,
  `String#downcase_first`, `String#arabic`. They are needed by the shipped
  SimpleDSL configs (`rnorm/tokens_default`, `rner/config.rb`).

## Dictionary (TF-IDF / KL)

`Scout::Text::Dictionary::TF_IDF` and `Scout::Text::Dictionary::KL` (`bow/dictionary.rb`) rank terms
from a document × term TSV.

```ruby
tf_idf = Scout::Text::Dictionary::TF_IDF.new(tsv)
tf_idf.best(:limit => 10)   # exactly 10 terms
```

- **B6 fix (locked)**: upstream `slice(0, limit - 1)` was an off-by-one in
  both `TF_IDF#best` and `KL#best` — `best(:limit => 1)` returned 0 terms
  and the upstream test asserting exactly `limit` terms failed. The port
  uses `slice(0, limit)`; the upstream failing assertion is now green and a
  dedicated exact-limit lock-in exists.
- Reconstruction of the sliced Hash uses safe pair-wise building instead of
  upstream's `Hash[*flat]` (which mis-shapes on odd data).

## Greek (single-table, adopted U1)

One authoritative table: `share/text/greek.tsv` — 3 columns
(`Character`, `Greek letter`, `Transliteration`), 49 rows (24 upper + 24
lower + final sigma `ς`), example row `β  beta  b`.

`Scout::Text::Greek` (`bow/misc.rb`) derives everything from it:

- `Scout::Text::Greek.greek` — letter name → transliteration (`beta → b`),
  exposed as the lazy global `$greek`.
- `Scout::Text::Greek.inverse_greek` — transliteration → letter name
  (`b → beta`), exposed as `$inverse_greek`. **Ordering rule: first row
  wins** on collisions, so `e → epsilon` (not eta) and `o → omicron` (not
  omega) — upstream's literal hash was last-wins, so those two entries
  differ. This is the only behavior delta of the U1 unification (documented
  in the tsv header and CHANGELOG); it affects only
  `transform.greek_letter` outputs.
- `Misc.greek_characters` (`text/misc.rb`) — character → letter name
  (`β → beta`), also derived from the tsv, returning a Hash (not a Path).
  **B3 fix**: it reads `Scout::Text.share.text["greek.tsv"]` (bracket
  path); upstream's dotted `Rbbt.share.text.greek.tsv` silently returned a
  non-existent path. Locked: `Misc.greek_characters["β"] == "beta"` and the
  result is a Hash/TSV, deterministic `$inverse_greek`, `$greek`
  round-trips.

`text/misc.rb` reopens the **top-level `Misc`** (scout-essentials) — the
plan originally said `Scout::Misc`, but that constant does not exist in
scout-essentials 1.9.0 and would shadow the real `Misc` (W2 deviation d2,
corrected).

## Stopwords (lazy, adopted U6)

`Scout::Text.stopwords` memoizes the shipped wordlist
(`share/wordlists/stopwords`, 184 entries) on first use and mirrors it into
the `$stopwords` global. **Nothing reads share/ at require time** — locked
by a clean-load probe (require performs no share IO; `$stopwords`/`$greek`
are nil until first use). Upstream required the wordlist eagerly and
errored with a confusing "have you installed the wordlists?" message; the
port replaces that with the shipped asset itself.

`CONSONANTS` stays an **empty allow-list** (the upstream asset was never
shipped) — documented; can be vendored later if needed.

## Other `bow/misc` pieces

- `BagOfWords::TriggerTerms` — dead URL claim removed (B15); the term list
  is now caller-provided.
- `String#arabic` — converts ROMAN NUMERALS to arabic integers (`"I"` → 1,
  `"V"` → 5, `"X"` → 10; simple romans only, `nil` otherwise); `#is_special?`
  and `#downcase_first` are used by the tokenizer transforms.
