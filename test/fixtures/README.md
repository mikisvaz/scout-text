# Test fixtures for scout-text (research/porting-plan.md D7).

Planned contents (land with their waves):

- `brat/` — sample `.ann` standoff annotations (W4, brat parser unit tests)
- `pubtator/` — recorded response bodies (W8, parser replay without network)
- `spacy/` — fake token/doc doubles (W6, offline offset/dep/dep_graph/paths)
- `lexicons/` — small TSV lexicons (W4, finder unit tests)

Do NOT add network-dependent fixtures; record and replay only.
- `lexicons/genes.tsv` — small local gene lexicon (W5): 3 rows, `%%` extra-field
  header lines, used by the finder+rnorm integration test (offline).
- `brat/sample.ann` — W4: trimmed upstream inline .ann (24 -> 22 entities,
  T10/T21 dropped; dangling R2 deliberate). See test_brat.rb header.
