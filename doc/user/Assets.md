# Assets

*User guide - shipped data assets.*

`Scout::Text` is a Resource with `pkgdir 'scout-text'`. Nine share assets are
shipped (the other eight upstream install scripts are quarantined):

| # | asset | loader | notes |
|---|---|---|---|
| 1 | `share/text/greek.tsv` | `Scout::Text::Greek`, `Misc.greek_characters` | 3 columns, 49 rows; single source of truth for greek (adopted U1); collision order first-wins |
| 2 | `share/wordlists/stopwords` | `Scout::Text.stopwords` (lazy) | 184 entries; mirrored into `$stopwords` on first use |
| 3 | `share/rnorm/tokens_default` | `Scout::Text::Tokenizer` | SimpleDSL config; rewritten to `Scout::Text::Greek.*` / `Scout::Text.stopwords` accessors (no `$greek`/`$stopwords` globals, no rbbt require) |
| 4 | `share/rnorm/cue_default` | `Scout::Text::CueIndex` | SimpleDSL config |
| 5 | `share/rner/config.rb` | `Scout::Text::RNER` | SimpleDSL config (`tokens`/`transform`/`compare`/`template`) |
| 6 | `share/patterns/drug_induce_disease` | `Scout::Text::PatternRelExt` | data-only pattern file |
| 7 | `share/install/software/Gdep` | `Scout::Text.software.opt.Gdep` | install claim; `:gdep` tagged |
| 8 | `share/install/software/Geniass` | `Scout::Text.software.opt.Geniass` | install claim; `:geniass` tagged |
| 9 | `share/install/software/GNormPlus` | `Scout::Text.software.opt.GNormPlus` | install claim; `:gnormplus` tagged (U4) |

## Accessing assets

```ruby
Scout::Text.share.text["greek.tsv"].find      # => Path to the file
Scout::Text.share.rnorm["tokens_default"].find
Scout::Text.share.wordlists["stopwords"].find
```

**Bracket-path rule**: always `share.<dir>["<file>"]`. A dotted
`share.text.greek.tsv` walks the directory chain (and the *file*
`share/text/greek.tsv` as an intermediate step), not the file — the upstream
`text/misc.rb` bug (B3) came exactly from this. See
`research/ecosystem-attribution.md` §7.

From a checkout with `lib` on `$LOAD_PATH`, `Scout::Text.share` anchors to
the repo root's `share/` (verified in W0's resource probe,
`research/w0-resource-probe.md`); from an installed gem it anchors to the
gem root (the gemspec ships `Dir['share/**/*']`).

## Install scripts

The three shipped install scripts are byte-identical to upstream's and were
re-validated against the scout-essentials 1.9.0 install helper set (W8 §4):

- every script sources `"$INSTALL_HELPER_FILE"` (passed by
  `Resource.install` as `$1` from scout-essentials
  `share/software/install_helpers`);
- helpers used: `get_pkg` (L71), `uncompress_pkg` (L80), `prepare_pkg`
  (L444) — all present; `move_binaries`/`add_to_path` (absent upstream of
  the helper file) are referenced by **none** of the three;
- Gdep additionally runs a plain `make` in the unpacked tree; GNormPlus uses
  `prepare_pkg` only.

Gdep and Geniass compiles could not be exercised in the porting sandbox
(no compiler for the Gdep tree, missing build dir for Geniass) — their
tagged integration tests carry availability probes and omit cleanly; the
revival chain is recorded in `research/inventory-nlp.md`.
