Truncated (7359): # Wave W5 execution log — rnorm family + entrez seam (plan rows 31-33, D4/U2)

Companion evidence: `r<...7359 - c4266...>` (1a) | PASS | `1 tests, 3 assertions, 0 failures` |
| configs load via vendored SimpleDSL | PASS | cue_default: 6 rules, `:equal..:words`; tokens_default: `token_types("PDGFRalpha")` = `[["PDGFR", :special], ["alpha", :greek]]` |
| finder+rnorm branch locked | PASS | `test_find_tsv_lexicon_normalizer_branch` (integration, untagged): `find('SYN1')` = `['S000000029']`; doubled instance → 2 |
| `rake test` / `rake test:all` green | PASS | 121 tests / 465 assertions / 0 failures / 0 errors; integration 2 tests (1 omission); system skipped |
| entrez `require 'rbbt'` is the ONLY sanctioned one | PASS | `grep -rn -e "^\s*require 'rbbt" lib share` → exactly `lib/scout/text/ner/rnorm/entrez.rb:19`, inside `rescue LoadError`; NOT in main chain (comment-only mention in text.rb) |
| rbbt-text untouched | PASS | ` M lib/rbbt/document.rb` only |

## 5. Deviations

- d1 the `Log.low "Entrez resolver not registered; skipping entrez disambiguation for #{candidates.inspect[0,120]}"` skip line is NEW code prescribed by plan D4 (upstream had no Log call there and no `Misc.fingerprint`); wording corrected per W6 Critic D1.
- d2 shipped `tokens_default` rewritten from `$greek`/`$stopwords` globals to `Scout::Text::Greek.*`/`Scout::Text.stopwords` — same values as upstream's globals derive. **U1 caveat (W6 Critic D2):** `$inverse_greek["e"]/["o"]` differ from upstream — first-wins gives epsilon/omicron where upstream's last-wins gave eta/omega; only `transform.greek_letter` output values are affected.
- d3 SimpleDSL `config` semantics (CueIndex String / Tokenizer nil) asserted as-found.
- d4 entrez adapter requires the core module before reopening.

## 6. ScoutCoder notes / carry-forwards
- `CueIndex#config` returns the config-file **String** (SimpleDSL `load_config` stores the source under `:main`; `config` is not re-`find`ed). Tokenizer never sets `@config` at all — evidence of DSL evaluation is `@types`/`@order` + behavior. Both asserted.
- `Scout::Text::Entrez` accepts an object resolver via `resolver=` or a block via `resolver { ... }` (block wrapped in an adapter exposing get_gene/gene_text_similarity — see W6 Critic D4); reopening the module must happen after the core module exists (adapter requires the core first).
- W9: consider an `:entrez` integration test that runs the real rbbt-sources resolver (gem present) — deliberately NOT done now (would hit network).
