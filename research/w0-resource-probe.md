# W0 resource probe — how scout-essentials locates share assets, and whether
repo-root `share/` resolves for `pkgdir 'scout-text'`

Date: 2025-08-23. Mandated by `research/porting-plan.md` D1 ("W0 verification
(mandatory)"). Environment: Ruby 3.3.1, scout-essentials 1.9.0, scout-gear 10.12.2.

## 1. How scout-essentials itself locates share assets

- `gem contents scout-essentials | grep -i share` →
  `/home/mvazque2/.rvm/gems/ruby-3.3.1/gems/scout-essentials-1.9.0/share/...`
  (color palettes etc.). Assets live in a **repo-root `share/` directory inside
  the gem**, referenced via the Resource/Path system.
- `scout-essentials/lib/scout/resource/scout.rb` defines the top resource:

  ```ruby
  module Scout
    extend Resource
    self.pkgdir = 'scout'
  end
  Resource.default_resource = Scout
  Path.load_path_maps(Scout.etc["path_maps"])
  ```

- `Scout.share` is **not a stored method** — it goes through
  `Resource#method_missing` (resource.rb) → `root.send(name)` → the Resource
  `root` is a Path over the gem's libdir; `share` then resolves via Path
  `method_missing` → `join(name)` — i.e. `libdir/../share`.
  Empirically: `Scout.share.find` →
  `/home/mvazque2/.rvm/gems/ruby-3.3.1/gems/scout-essentials-1.9.0/share`
  (String path, exists).

## 2. Path maps for a custom pkgdir ('scout-text')

`scout-essentials/lib/scout/resource/util.rb` builds the search order for a
pkgdir (from `Resource.relocate`/`identify`): roughly

1. `current` — current working directory
2. `user` — `~/.scout-text/…`
3. `global`/gem install location for the pkgdir
4. plus `Path.path_maps` entries from `etc/path_maps`

Empirical probe (module with `pkgdir 'scout-text'`, `lib` on `$LOAD_PATH`,
running from the checkout — initial run *before* assets were copied):

```
Scout::Text.pkgdir       : scout-text
Scout::Text.libdir       : (repo lib/scout/text.rb dir)
path unlocated           : "share/text/greek.tsv"
find                     : "/home/mvazque2/.scout-text/share/text/greek.tsv"  (where=:user)
exists?                  : false
```

So with no local asset, `find` falls through to the **user** location, i.e.
repo-root `share/` was NOT consulted for a pkgdir resource the way
`Scout.share` (default resource) resolves its own gem-root share.

## 3. Resolution adopted: `libdir`-anchored share (repo-root `share/` + lib on $LOAD_PATH)

Re-probe after copying assets to repo-root `share/` (the layout rbbt-text and
every installed scout-family gem uses — scout-ai `share/server`, scout-camp
`share/views`, scout-gear `share/{color,software,templates}`, all found at gem
root, NOT under `lib/`):

```
$ ruby -Ilib -e "require 'scout-text'; puts Scout::Text.share.text['greek.tsv'].find"
/bulk/mvazque2/git/scout-text/share/text/greek.tsv

$ ruby -Ilib -e "require 'scout-text'; puts Scout::Text.share.text['greek.tsv'].find.exist?"
true
```

Mechanism: `lib/scout/text.rb` sets `self.pkgdir = 'scout-text'` inside
`module Scout::Text; extend Resource`, same shape as `Scout` itself; the
Resource `root`/libdir machinery then anchors `share` relative to the
defining file's libdir (repo `lib/scout/text.rb` → repo root), exactly like
`ScoutRender` (scout-camp `lib/scout/render/resource.rb`: `extend Resource`
+ `self.subdir = 'share/views'`).

## 4. Conclusion

- **Repo-root `share/` IS resolvable** when `lib` is on `$LOAD_PATH` (checkout
  dev mode) — no `lib/share/` fallback needed. Assets therefore live at
  repo-root `share/` (and are shipped at gem root by
  `gem.files = Dir['share/**/*']` in the Juweler block), matching every other
  scout-family gem and the plan D1 bracket-rule examples
  (`Scout::Text.share.text["greek.tsv"]`, `…share.rnorm["tokens_default"]`,
  `…share.rner["config.rb"]`).
- Installed-gem resolution (best effort, recorded per plan D1): the gemspec
  ships `share/**/*` at gem root, the same physical layout as
  scout-essentials/scout-ai/scout-camp/scout-gear, whose own share assets do
  resolve after install (`gem contents` shows root-level `share/`). Definitive
  post-`gem install` verification deferred to W9 final audit (gem build
  happens then).
- The initial `:user` fallback hit (`~/.scout-text/…`) only occurred while the
  local asset was absent; it is the documented produce-fallback for user
  overrides, not a resolution failure.

## 5. Other API probes recorded for later waves

- `Persist::CONNECTIONS` exists (scout-essentials persist.rb:31) → teardown
  closes connections. `Persist.cachedir=` does **not** exist as a class writer
  (plan D7 note about `Persist.cachedir = Path.setup('tmp/test/persistence')`
  is NOT implementable as written); test cache stays repo-local via
  `Scout::Text.tmp` / repo-local Path objects at call sites instead.
- `Scout.tmp` resolves to repo `tmp/` in checkout (added to .gitignore).
- `fc` gem present via `priority_queue_cxx17 0.3.5` (`require 'fc'` OK) —
  needed by vendored `Scout::Text::Paths` (dijkstra). Not added as hard runtime
  dep; spaCy is optional (`:python` tagged) per plan D3b.
