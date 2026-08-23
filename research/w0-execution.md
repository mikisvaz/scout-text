# W0 execution log — scaffolding wave

Date: 2025-08-23. Plan: `research/porting-plan.md` §D8 row W0, §3 D1-D7, §7
adopted decisions. Commit: `fddf436`.

## 1. Resource probe (first, per plan D1 "mandatory")

Findings recorded in `research/w0-resource-probe.md`. Summary:

- scout-essentials locates its own share via `module Scout; extend Resource;
  self.pkgdir = 'scout'` → `Scout.share` resolves through
  `Resource#method_missing` → `root`/libdir anchoring (gem-root `share/`),
  not a stored accessor.
- A module with `pkgdir 'scout-text'` defined in `lib/scout/text.rb`
  **anchors to repo-root `share/` when `lib` is on `$LOAD_PATH`** — same
  shape as `ScoutRender` (scout-camp) with `extend Resource`.
  Empirical: `Scout::Text.share.text['greek.tsv'].find` →
  `/bulk/mvazque2/git/scout-text/share/text/greek.tsv` (exists).
- Pre-asset copy, `find` fell through to `:user`
  (`~/.scout-text/share/...`) — that is the documented user-override
  location, not a resolution failure.
- **Conclusion: repo-root `share/` works; the `lib/share/` fallback from the
  plan is NOT needed.** All scout-family gems (scout-ai/camp/gear/essentials)
  ship share at gem root; our gemspec ships `Dir['share/**/*']`, so the
  installed-gem layout matches. Definitive post-install check deferred to W9
  (needs `gem build`, which the exec sandbox blocks; see §5 below).

## 2. Files created

```
lib/scout-text.rb                      # requires scout-essentials, scout-gear, scout/text
lib/scout/text.rb                      # Scout::Text resource (pkgdir 'scout-text') + support requires
lib/scout/text/support/simple_dsl.rb   # SimpleDSL vendored from rbbt-util 6.0.5 (verbatim, provenance header)
lib/scout/text/support/paths.rb        # Paths (dijkstra) vendored from scout-ai 1.2.6 (verbatim, provenance header)
share/patterns/drug_induce_disease
share/rner/config.rb
share/rnorm/cue_default
share/rnorm/tokens_default             # dropped `require 'rbbt/util/misc'` per plan D2
share/text/greek.tsv
share/wordlists/stopwords
share/install/software/{Gdep,Geniass,GNormPlus}
quarantine/README.md
quarantine/lib/rbbt/segment/relationship.rb
quarantine/lib/rbbt/ner/{abner,banner,chemical_tagger,linnaeus,oscar3,oscar4}.rb
quarantine/lib/rbbt/nlp/open_nlp/sentence_splitter.rb
quarantine/lib/rbbt/ner/test_{abner,banner,chemical_tagger,linnaeus,oscar4}.rb
quarantine/lib/rbbt/nlp/open_nlp/test_sentence_splitter.rb
quarantine/bin/get_ppis.rb
quarantine/share/install/software/{ABNER,BANNER,ChemicalTagger,Linnaeus,OSCAR3,OSCAR4,OpenNLP,StanfordParser}
VERSION                                # 0.1.0
Rakefile                               # Juweler + layered test tasks
test/test_helper.rb                    # $LOAD_PATH + require 'scout-text' + Persist::CONNECTIONS teardown
test/scout_text/tags.rb                # ScoutText::Tags gate (ENV['TAGS'])
test/unit/test_helper.rb
test/integration/test_helper.rb        # TAGS default 'all'
test/system/test_helper.rb
test/fixtures/README.md
test/unit/scout/text/support/test_simple_dsl_smoke.rb   # 2 tests
test/unit/scout/text/support/test_paths_smoke.rb        # 4 tests
.gitignore                             # + tmp/ (test persistence)
```

Vendoring provenance (both with headers): simpleDSL from rbbt-util 6.0.5
`lib/rbbt/util/simpleDSL.rb` (92 lines; only module nesting changed — diffed
against the installed gem copy, logic byte-identical); dijkstra from
**scout-ai 1.2.6** `lib/scout/network/paths.rb` (preferred per task note over
rbbt-dm 1.3.1; the two differ only in an added `breadth_first` and doc
comments in scout-ai).

## 3. Acceptance checks (plan §D8 W0)

| check | result | evidence |
|---|---|---|
| `ruby -Ilib -e "require 'scout-text'; puts Scout::Text.pkgdir"` → `scout-text` | **PASS** | stdout `scout-text` |
| `Scout::Text.share.text['greek.tsv'].find` exists | **PASS** | `/bulk/mvazque2/git/scout-text/share/text/greek.tsv`, `.find.exist?` → true |
| `rake test` green (unit layer) | **PASS** | `4 tests, 4 assertions, 0 failures, 0 errors` (smoke tests for vendored SimpleDSL/Paths) |
| `rake test:integration` green (all omitted) | **PASS** | "no test files under test/integration (skipping layer)", exit 0 |
| Vendored SimpleDSL loads + include-able | **PASS** | `class DSLProbe; include Scout::Text::SimpleDSL` OK; `Scout::Text::SimpleDSL::ConfigFileMissingError` reachable; shipped `tokens_default` loads through DSL semantics (`tokens` + `comparisons` keys) — locked by `test_simple_dsl_smoke.rb` |
| `Scout::Text::Paths.dijkstra` on tiny graph | **PASS** | `{a=>[b,c], b=>[c], c=>[]}` → `dijkstra(g,'a','c')` == `['c','a']`; unreachable target → nil |
| `grep -rn "require 'rbbt" lib share` empty | **PASS** | no matches (grep exit 1) |
| Quarantine README covers 7 lib + bin + 8 install scripts + tsv.rb drop | **PASS** | `quarantine/README.md` (one reason line each + revival chain pointers) |
| `git -C ~/git/rbbt-text status --porcelain` still only ` M lib/rbbt/document.rb` | **PASS** | exactly that one line |

`rake test:all` also passes (3 layers, 2 skipped as empty), exit 0.

## 4. Deviations from plan (and why)

1. **`Persist.cachedir = Path.setup('tmp/test/persistence')` NOT implemented.**
   Plan D7 asked for it, but scout-essentials 1.9.0 has no class-level
   `Persist.cachedir=` writer; cache locations are per-resource (each Resource
   derives its own `cache`). Instead: `Scout::Text.tmp` resolves repo-local
   (`tmp/`, now gitignored) and wave code will pass repo-local paths where
   persist dirs are needed. Recorded in `research/w0-resource-probe.md` §5.
2. **Rakefile test glob excludes `test_helper.rb`.** `Dir["test/unit/**/test_*.rb"]`
   matches the helper files themselves; running them as test files produced
   "No tests to run" errors. Added `.reject { |f| File.basename(f) == 'test_helper.rb' }`.
3. **Two scaffolding smoke test files added** (`test_simple_dsl_smoke.rb`,
   `test_paths_smoke.rb`). Plan W0 said "rake test green on empty suite"; a
   truly empty suite was green but proved nothing about the vendored code, so
   the W0 probes were locked in as unit tests instead of one-off commands.
   This makes W0 self-verifying on every later run.
4. **`Paths.dijkstra` no-target branch is broken upstream** (scout-ai and
   rbbt-dm both): `end_node.include?(v)` raises NoMethodError on nil when
   `end_node` is nil. NOT fixed — vendored verbatim per D3b; spaCy only ever
   calls it with an explicit target (`Paths.dijkstra(graph, source_id, [target_id])`,
   spaCy.rb:159). Deviation note written into the test file instead of a test.
5. **`.gitignore` extended** (tmp/, *.orig, .vimproject) and repo-local git
   identity set (repo had none) to enable the required commit.
6. **`LICENSE.txt` → `LICENSE` rename** pre-dated this wave (staged `R` entry);
   kept as-is, not my change to reverse.

## 5. Tooling notes / blocked items

- `gem build` could not run in this sandbox (bwrap blocks it; large stderr
  trace saved nowhere, it was env plumbing, not our code). The installed-gem
  share-resolution verification is deferred to W9 audit, where a build is
  possible outside exec. `gem.files` is set from `Dir['lib/**/*.rb'] +
  Dir['share/**/*']` so the gem layout will match every other scout-family
  gem (share at gem root).
- `test-unit` 3.6.1 used (repo had no test framework pinned; plan D7's tag
  gate is written against test-unit's `omit`, verified working).
- Dev-dep `shoulda` left in the Juweler block as instructed; not installed
  here, harmless (only referenced when running its tasks).
