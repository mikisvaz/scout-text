# Inventory: NLP (`lib/rbbt/nlp/*`, 4 files)

Source: `~/git/rbbt-text` @ HEAD `d6fc1d0ee50e7538ad8b294aed6eb24f9ecd1ffa` (read-only).

---

## 1. `lib/rbbt/nlp/nlp.rb` (160 loc) — Tier B (Gdep native ext / subprocess)

Requires `rbbt`, `rbbt/util/tmpfile`, `rbbt/persist`, `rbbt/resource`, `rbbt/segment`,
`rbbt/segment/segmented`, `rbbt/nlp/genia/sentence_splitter`, `digest/md5` (1-8).
**Circular require**: genia/sentence_splitter.rb:1 requires `rbbt/nlp/nlp` back; works because Ruby
guards re-entry, but port order matters.

`module NLP`:
- **line 13 `extend LocalPersist` is DEAD CODE**: `LocalPersist` is entirely commented out in the
  installed rbbt-util 6.0.5 (`lib/rbbt/persist.rb:527+`), so requiring `rbbt/nlp/nlp` raises
  `uninitialized constant NLP::LocalPersist (NameError)` — **verified by running
  test/rbbt/nlp/test_nlp.rb and test/rbbt/ner/test_patterns.rb**. Line 14
  `self.local_persist_dir = '/tmp/crap'` never executes. A port must delete both lines (or
  reintroduce a local persist helper).
- `Rbbt.claim Rbbt.software.opt.Gdep, :install, Rbbt.share.install.software.Gdep.find` (19) →
  `share/install/software/Gdep` (2077 bytes) which downloads gdep-beta2.tgz, patches the Makefile
  (`-fPIC`, `libgdep.so` target), builds a **rice C++ extension** (`ruby/Gdep.cpp` exposing
  `load_gdep`/`tag`/`gdep_is_loaded`) — the models (`models_medline/model.bidir.*`,
  `models_chunking/*`) ship inside the gdep tarball.
- `NEW_LINE_MASK = "\t\t \t  \t"` (21).
- `module GdepToken` (23-27): `extend Annotation; include Segment; annotation :num, :lemma, :chunk,
  :pos, :bio, :link, :dep`.
- `module GdepChunk` (29-33): `annotation :type, :parts`.
- `merge_vp_chunks(chunk_list)` (35-54): merges consecutive VP chunks, concatenating `parts` (44).
- `gdep_chunks(sentence, segment_list)` (56-96): BIO-tag walk (chunk_start/chunk_inside at 59-60);
  builds `GdepChunk.setup(chunk, cstart, last.chunk.sub(/^.-/,''), chunk_segments)` (73) —
  positional setup. Segments with nil offset reset the run (77-81).
- `gdep_parse_sentences(sentences)` (98-119): input joined with NEW_LINE_MASK (101); **runs the
  external binary** `CMD.cmd("cd #{Rbbt.software.opt.Gdep.produce.find}; ./gdep #{fin}")` (104);
  caches with `local_persist(Digest::MD5.hexdigest(input), :Chunks, :string)` (103) — **broken with
  current rbbt-util (see above)**; splits blank-line-separated token blocks (107) and 8 tab columns
  `num token lemma chunk pos bio link dep` (110), then `Segment.align(sentence, tokens)` (117).
- `gdep_parse_sentences_extension(sentences)` (122-146): loads `Gdep.so` via `require
  Rbbt.software.opt.Gdep.produce.ruby["Gdep.so"].find` (123) — the rice extension; `Gdep.new`,
  `gdep.gdep_is_loaded`, `Misc.in_dir{ gdep.load_gdep }` (124-129), `Gdep.new.tag(sentence)` (134)
  (note: a fresh `Gdep` per sentence), 4-column output (136), aligns (143).
- `gdep_chunk_sentences(sentences)` (148-154): extension parse + gdep_chunks + merge_vp_chunks.
  This is what `PatternRelExt#match_sentences` (patterns.rb:122) calls.
- `if __FILE__ == $0` block (157-160): produces the Gdep software when run directly.

Port notes: the two sentence-level paths differ (binary vs .so); the .so path is the one actually
used by chunking. Tier B; quarantine unless a C toolchain + gdep tarball is available.

Test: test/rbbt/nlp/test_nlp.rb (9 asserts) — **cannot even load** (`NLP::LocalPersist`).

## 2. `lib/rbbt/nlp/genia/sentence_splitter.rb` (312 loc) — Tier B (native .so)

`module NLP` (same namespace).
- `Rbbt.claim Rbbt.software.opt.Geniass, :install, Rbbt.share.install.software.Geniass.find` (5) →
  `share/install/software/Geniass` (2363 bytes): downloads geniass-1.00.tar.gz from nactem, patches
  Makefile for `-fPIC`/`libgeniass.so`, builds a **rice** extension exposing `load_geniass` /
  `label` / `geniass_is_loaded`.
- `returnFeatures(prevWord, delimiter, nextWord)` (7-93): builds the CRF feature string for a
  candidate split point (pw_/nw_/d_/nfc_/nwcef_/pwc_/pwn_/nwn_/pwex_/nwex_/pwcbq_/pwcc_/nwcc_ +
  combos). Note line 24 `nw[0].chr == nw[0].chr.capitalize` and the `nwExcluginFirst` typo (26).
- `event_extraction(text)` is **defined twice** (95-116 and 118-137); the second definition wins.
  The first is dead code. The second fixes the substitution (`line = $\` + ... + $'`).
- `process_labels(marked_text, labels)` (139-173): rewrites the `__N__` markers back into newlines
  (`"__\n__"` for label 1) or removes them.
- `geniass_sentence_splitter_extension(text)` (175-247): masks newlines (176), extracts events
  (177), produces the software (179), sets `ENV["LD_LIBRARY_PATH"]` and requires
  `Geniass.so` (181-184, raising `"Geniass ruby module needs to be able to find ... in
  LD_LIBRARY_PATH"` on LoadError), loads the model in-dir (187-192), labels each event line (194-196),
  then does a **two-stream character-by-character realignment** (202-232) to recover offsets
  (marker `"|"`, sentences shorter than 10 chars dropped at 220), returning
  `Segment.setup(sentence, s)` (243).
- `geniass_sentence_splitter(text)` (249-310): the subprocess variant —
  `CMD.cmd("cd ...; ./geniass #{fin} #{fout}")` (256) then the same realignment loop; final
  `sentence.gsub!(NEW_LINE_MASK, "\n")` (306) before `Segment.setup` (307).

Test: test/rbbt/nlp/genia/test_sentence_splitter.rb (3 asserts) — LoadError via nlp.rb:13.

## 3. `lib/rbbt/nlp/open_nlp/sentence_splitter.rb` (81 loc) — Tier C (rjb + JVM)

- `require 'rjb'` (2) → not installed here.
- `Rbbt.claim Rbbt.software.opt.OpenNLP, :install, share/install/software/OpenNLP.find` (7) →
  apache-opennlp-2.3.0-bin.tar.gz.
- **Second claim (line 10) names the model `da-sent.bin` but downloads an `en-ud-ewt-sentence`
  model** (`opennlp-en-ud-ewt-sentence-1.0-1.9.3.bin`) — mismatch worth fixing or documenting in a
  port.
- `sentence_split_detector` (14-31): produces both resources, imports
  `java.io.FileInputStream`, `opennlp.tools.sentetect.SentenceModel`,
  `opennlp.tools.sentdetect.SentenceDetectorME` (19-21), builds the detector (29).
- `sentence_splitter(text)` (33-80): wraps everything in `Segment.ascii(text, "?")` (36) — i.e. the
  Transformed bad-char mask; then **forks a child process** (46-49) because the JVM call can hang,
  polls with a `MAX = 5` second timeout and `Process.kill(9, pid)` +
  `raise "Taking to long (> #{MAX} seconds)"` (51-57); results passed through a TmpFile joined with
  `"#OpenNLP:SENTENCE#"` (48, 65); sentences re-anchored with `text.index(sentence, last)` (70) and
  `Segment.setup sentence, start` (71); `Misc.to_utf8` per sentence (69). Lines 75-78: `rescue
  Exception; raise $!; raise "..."` — the second raise is unreachable (dead).

Test: test/rbbt/nlp/open_nlp/test_sentence_splitter.rb (7 asserts) — `cannot load such file -- rjb`.

## 4. `lib/rbbt/nlp/spaCy.rb` (195 loc) — Tier B (Python via PyCall)

- Requires `rbbt/segment`, `rbbt/document`, `rbbt/segment/annotation`, `rbbt/util/python`,
  `rbbt/network/paths` (1-5). `rbbt/util/python` → `RbbtPython` (pycall gem);
  `rbbt/network/paths` → `Paths.dijkstra` (used at 159) — **both are rbbt-util modules not present
  in scout**; scout-ai has `network/paths` (verified: `scout-ai/lib/scout/network/paths.rb` exists
  in the installed gems) and scout-rig provides `ScoutPython`.
- `TOKEN_PROPERTIES = %w(lemma_ is_punct is_space shape_ pos_ tag_)` (9),
  `CHUNK_PROPERTIES = %w(lemma_)` (10).
- `self.nlp(lang = 'en_core_web_md')` (12-17): per-lang memo `@@nlp[lang]` via
  `RbbtPython.run :spacy { spacy.load(lang) }` — **Python `spacy` + model download required**.
- `tokens(text, lang)` (19-31) / `chunks(text, lang)` (33-46): iterate the pywrap doc via
  `__len__`/`__getitem__` and `noun_chunks.__iter__` + `RbbtPython.iterate`.
- `segments(text, lang)` (48-65): collects TOKEN_PROPERTIES via `token.instance_eval(p)` (54),
  `info[:offset] = token.idx` (57), `info[:dep] = token.dep_ + "->" + token.head.idx.to_s` (58),
  carries `docid`/`corpus` from a Document (49-50), `SpaCyToken.setup(token.text, info)` (61).
- `chunk_segments(text, lang)` (67-91): noun chunks; `info[:offset] = chunk.__iter__.__next__.idx`
  (83) (note: consumes the iterator's first element); deps only for tokens whose head lies outside
  the chunk (80), `SpaCySpan.setup(chunk.text, info)` (87).
- `dep_graph(text, reverse = false, lang)` (93-114): `Segment.index(tokens)` (95) →
  `index[target_pos.to_i]` to resolve dep targets to SegIDs; optional reversal (103-111).
- `chunk_dep_graph(text, reverse = false, lang)` (116-149): merges token and chunk associations;
  resolves each dep target through the range index (129-134).
- `paths(text, source, target, reverse = true, lang)` (151-164): `Paths.dijkstra(graph, source_id,
  [target_id])` (159) over the chunk dep graph; returns the reversed path or nil.
- `self.config(base, target = nil)` (166-177): shells out `CMD.cmd(:spacy, "init fill-config
  ...")`; **bug**: the `target.nil?` branch reads `Open.read(targetconfig)` (173) — undefined
  local variable (would raise NameError) and ignores the tmp target it just wrote. Latent, unused.
- `module SpaCyToken` (180-186) / `module SpaCySpan` (188-194): entities with the chunk/token
  properties + `dep`.

Probes: `require "rbbt/nlp/spaCy"` loads cleanly (pure requires), but every functional call needs
the `spacy` python module — running test/test_spaCy.rb locally yields
`PyCall::PyError: <class 'ModuleNotFoundError'>: No module named 'spacy'` for all 4 tests (10
asserts), i.e. the gem/python side is the only blocker, the Ruby side is complete.

Port: substitute `RbbtPython` → `ScoutPython` (scout-rig) and `Paths.dijkstra` → scout-ai's
`Scout::Network::Paths` (verify names) and this file is a straightforward Tier B port.
