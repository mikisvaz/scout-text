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
share/patterns/drug_induce_disease             # data asset 1/6
share/rner/config.rb                           # data asset 2/6
share/rnorm/cue_default                        # data asset 3/6
share/rnorm/tokens_default                     # data asset 4/6 (dropped `require 'rbbt/util/misc'` per plan D2)
share/text/greek.tsv                           # data asset 5/6
share/wordlists/stopwords                      # data asset 6/6
share/install/software/{Gdep,Geniass,GNormPlus}  # 3 install scripts (9 share files total)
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
test/unit/scout/text/support/test_simple_dsl_smoke.rb   # 3 tests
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
| `rake test` green (unit layer) | **PASS** | `7 tests, 9 assertions, 0 failures, 0 errors, 0 pendings, 0 omissions, 100% passed` (smoke tests for vendored SimpleDSL/Paths; includes the shipped-config `load_config` test from the Critic D1 repair) |
| `rake test:integration` green (all omitted) | **PASS** | "no test files under test/integration (skipping layer)", exit 0 |
| Vendored SimpleDSL loads + include-able | **PASS** | `class DSLProbe; include Scout::Text::SimpleDSL` OK; `Scout::Text::SimpleDSL::ConfigFileMissingError` reachable; shipped `tokens_default` loads via `load_config(:main, file)` on a real host class (tokens + comparisons captured by `hook_method`) — locked by `test_simple_dsl_smoke.rb` (Critic D1 repair: the old `instance_eval(Open.read(file))` probe was wrong — SimpleDSL defines no `method_missing` outside `parse`) |
| `Scout::Text::Paths.dijkstra` on tiny graph | **PASS** | `{a=>[b,c], b=>[c], c=>[]}` → `dijkstra(g,'a','c')` == `['c','a']`; unreachable target → nil |
| `grep -rn "require 'rbbt" lib share` empty | **PASS** | no matches (grep exit 1) |
| Quarantine README covers 8 lib + bin + 8 install scripts + tsv.rb drop | **PASS** | `quarantine/README.md` (one reason line each + revival chain pointers; heading fixed to 8 by Critic D3 repair) |
| `git -C ~/git/rbbt-text status --porcelain` still only ` M lib/rbbt/document.rb` | **PASS** | exactly that one line |

`rake test:all` also passes: `7 tests, 9 assertions, 0 failures, 0 errors`,
integration/system layers "no test files … (skipping layer)", exit 0.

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
7. **Critic repairs applied post-review** (NEEDS_WORK → this state):
   - D1: `test_shipped_tokens_default_loads_through_dsl_semantics` rewritten to
     drive `load_config(:main, file)` through a real capturing host class (the
     `tmp/dsl_config_probe.rb` pattern), since `instance_eval(Open.read(file))`
     cannot work — SimpleDSL defines no `method_missing` outside `parse`/`hook_method`.
   - D2: `require 'fc'` in `support/paths.rb` wrapped in `begin/rescue LoadError`
     as the file header claimed; verified with a `Kernel#require` stub probe that
     `require 'scout-text'` loads with fc unavailable (dijkstra then raises
     NameError on use — soft failure, spaCy is optional).
   - D3: `quarantine/README.md` heading 7 → **8** and the contradictory count
     note rewritten (`find quarantine/lib -name '*.rb' ! -name 'test_*' | wc -l` → 8).
   - D4: one-line NOTE in `paths.rb` that `weighted_dijkstra`/`random_weighted_dijkstra`
     reference upstream's `PriorityQueue` (fc under a different name) and are unused here.
   - D5 (wording): share asset count corrected to **9** (6 data + 3 install
     scripts) here and in the plan's W0 row (`research/porting-plan.md`).
   - Harness fix found while re-running: `ruby -Ilib -Itest f1 f2` executed only
     the **last** file's suite under test-unit; `run_test_layer` now requires every
     layer file through one `ruby -e` process. This is why counts went 4 → 7
     (paths smoke + dsl smoke were being collected separately before).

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
