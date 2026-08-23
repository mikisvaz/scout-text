# Quarantine

Functionality from rbbt-text that is **not** in this gem, and what it would
take to bring each piece back. The authoritative per-file table (with full
reasoning) is [`../../quarantine/README.md`](../../quarantine/README.md);
this page summarizes the categories and the revival workflow.

## What is quarantined

Everything sits under `quarantine/`, mirroring the upstream paths, **never
shipped** (the gemspec file list is `Dir['lib/**/*.rb'] + Dir['share/**/*']`),
so a revival is a plain `git mv` back plus a `require`.

| category | items | common blocker |
|---|---|---|
| Java/rjb NER tools | ABNER, BANNER, ChemicalTagger, Linnaeus, OSCAR3, OSCAR4 | rjb (Java bridge) + jars; several upstream install URLs are dead |
| OpenNLP sentence splitter | `nlp/open_nlp/sentence_splitter.rb` | rjb + jars; also claims model `da-sent.bin` while the script downloads the English `en-ud-ewt` model (recorded, not fixed) |
| dead duplicate | `segment/relationship.rb` | zero requires upstream; collides with the live `relationship.rb` (already ported) |
| broken bin | `bin/get_ppis.rb` | 5 missing requires + pre-refactor Corpus API; kept as a usage example only |
| install scripts | 8 share install scripts | rjb/service/dead-URL based |

One file was **dropped outright** rather than quarantined:
`lib/rbbt/segment/tsv.rb` was entirely commented out upstream; the
serialization need is covered by scout-gear `Persist::TSV`.

## Revival workflow

1. Read the reason and revival chain for the specific file in
   `quarantine/README.md` (lib table) or the matching inventory note
   (`research/inventory-ner.md`, `research/inventory-nlp.md`,
   `research/inventory-segment-core.md`).
2. `git mv quarantine/lib/rbbt/<path> lib/scout/text/<path>` and re-namespace
   (`module Scout::Text`, requires -> `scout/...`).
3. Bring the companion upstream test (copied beside the quarantined lib)
   into the right test layer; it cannot have run since the port, so treat it
   as a seed, not a green suite.
4. For Java tools: install rjb, resolve a working jar/mirror, then move the
   tests into `test/integration` behind an availability probe tag
   (see [Testing.md](Testing.md)).
5. Record the revival in `CHANGELOG.md` and remove the row from the
   quarantine table.

## Why quarantine instead of delete

The user instruction was: parts of rbbt-text "may be old or not working; if
you struggle with them put them in a quarantine and we'll deal with them
later". Keeping them (with reasons and revival chains) preserves the option
without shipping code that cannot even load in this environment.
