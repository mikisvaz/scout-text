# NLP

*User guide - NLP utilities (Gdep, Geniass, spaCy).*

Source: `lib/scout/text/nlp/nlp.rb`, `nlp/genia/sentence_splitter.rb`,
`nlp/spacy.rb` (plan rows 35, 36, 38). Tests: unit fakes in
`test/unit/scout/text/nlp/`, real runs `:gdep` / `:geniass` / `:python`
tagged in `test/integration/scout/text/nlp/`.

## Gdep chunking (`nlp.rb`)

`Scout::Text::NLP` wraps the Gdep dependency parser for chunk extraction:

- `NLP.chunk_sentences(text)` / `NLP.chunks(text)` — run Gdep over sentences
  and assemble NP/VP chunks as `Segmented` segments (this is what the
  patterns NER consumes).
- Chunks are **persisted**: `Persist.persist(Digest::MD5.hexdigest(input),
  :string, :prefix => 'nlp', :dir => Scout::Text.tmp.nlp.find)`.
- **B1 fix**: upstream `extend LocalPersist` + `local_persist_dir` raised
  `NameError` at require time under scout (LocalPersist lives in rbbt-util).
  Both were deleted and the `local_persist(...)` call replaced by the
  `Persist.persist` form above. Locked by `test/unit/scout/text/nlp/test_load.rb`
  (bare require raises nothing). The upstream cache name `:Chunks` was
  dropped in favor of the digest + prefix scheme.
- Software claim: `Scout::Text.software.opt.Gdep` (install script
  `share/install/software/Gdep`). Compiling Gdep needs a C++ toolchain;
  the tagged tests omit unless the software is installed (availability
  probe).

## Geniass sentence splitting

`nlp/genia/sentence_splitter.rb` — GENIA Sentence Splitter over a software
claim (`Scout::Text.software.opt.Geniass`).

- `returnFeatures(...)`, `process_labels(...)` are pure-Ruby helpers and are
  unit-tested offline.
- `event_extraction` (chunk → event) had a **duplicate definition** upstream
  (B8): the first def was dead and silently shadowed. The port keeps exactly
  one (`grep -c 'def event_extraction' == 1`, asserted in the unit test) and
  tests the surviving behavior. The upstream `\?` escape inside its regex is
  restored byte-identically (W7 D3).
- Real splitting runs are `:geniass`-tagged with an availability probe.

## spaCy (optional python)

`nlp/spacy.rb` (renamed from upstream `spaCy.rb`): spaCy token/dependency
access over a python bridge.

- Bridge is **optional** (adopted D3c): `require 'scout/python'` (scout-rig
  `ScoutPython`) inside `rescue LoadError`; absence sets
  `PY_BRIDGE_MISSING` and every entry point funnels through
  `require_python!` which raises a clear `RuntimeError`. The module itself
  always loads — including `SpaCy.config` (guard added in W7 D5) and the
  graph helpers.
- `SpaCy.tokens(text)` / `SpaCy.segments(text)` — token segments with
  offsets; `SpaCy.chunk_dep_graph(text)` / `SpaCy.paths(text)` build the
  dependency graph and shortest dependency paths.
- **Path search is vendored**: `Scout::Text::Paths.dijkstra`
  (`lib/scout/text/support/paths.rb`, from rbbt-dm's `rbbt/network/paths.rb`
  via scout-ai's scout version; `require 'fc'` rescue-wrapped —
  `weighted_dijkstra`/`random_weighted_dijkstra` reference upstream's
  `PriorityQueue` and are unused in this port). Adopted U3: scout-ai is NOT
  a dependency.
- **B4 fix**: `SpaCy.config(base, target)` builds a spaCy config via
  `CMD.cmd(:spacy, "init fill-config ...")`; upstream read an undefined
  `targetconfig` local. The port reads the tmp target actually written and
  returns its path (locked by stubbing `CMD.cmd` and checking file
  contents).
- Unit tests use **plain-Ruby fakes** (doubles implementing `__len__`,
  `__getitem__`, `idx`, `dep_`, ...) for the offset/dep/paths logic — no
  PyCall needed; the real python runs are `:python`-tagged (omit without
  the spacy module).

## Tag inventory

| tag | covers | availability probe |
|---|---|---|
| `:gdep` | NLP chunking over Gdep | `~/.scout-text/software/opt/Gdep` exists |
| `:geniass` | Geniass sentence splitting | `.../opt/Geniass` exists |
| `:python` | spaCy real runs | spacy importable (PyCall rescue) |
