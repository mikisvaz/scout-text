Truncated (7359): # Wave W5 execution log — rnorm family + entrez seam (plan rows 31-33, D4/U2)

Companion evidence: `r<...7359 - c4266...>` (1a) | PASS | `1 tests, 3 assertions, 0 failures` |
| configs load via vendored SimpleDSL | PASS | cue_default: 6 rules, `:equal..:words`; tokens_default: `token_types("PDGFRalpha")` = `[["PDGFR", :special], ["alpha", :greek]]` |
| finder+rnorm branch locked | PASS | `test_find_tsv_lexicon_normalizer_branch` (integration, untagged): `find('SYN1')` = `['S000000029']`; doubled instance → 2 |
| `rake test` / `rake test:all` green | PASS | 121 tests / 465 assertions / 0 failures / 0 errors; integration 2 tests (1 omission); system skipped |
| entrez `require 'rbbt'` is the ONLY sanctioned one | PASS | `grep -rn -e "^\s*require 'rbbt" lib share` → exactly `lib/scout/text/ner/rnorm/entrez.rb:19`, inside `rescue LoadError`; NOT in main chain (comment-only mention in text.rb) |
| rbbt-text untouched | PASS | ` M lib/rbbt/document.rb` only |

## 6. ScoutCoder notes / carry-forwards
- `CueIndex#config` returns the config-file **String** (SimpleDSL `load_config` stores the source under `:main`; `config` is not re-`find`ed). Tokenizer never sets `@config` at all — evidence of DSL evaluation is `@types`/`@order` + behavior. Both asserted.
- `Scout::Text::Entrez.resolver=` accepts object or block; reopening the module must happen after the core module exists (adapter requires the core first).
- W9: consider an `:entrez` integration test that runs the real rbbt-sources resolver (gem present) — deliberately NOT done now (would hit network).
