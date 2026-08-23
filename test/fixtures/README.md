# Test fixtures for scout-text (research/porting-plan.md D7).

Planned contents (land with their waves):

- `brat/` — sample `.ann` standoff annotations (W4, brat parser unit tests)
- `pubtator/` — synthesized response bodies (W8, parser replay without network;
  built from the documented Pubtator format, no network capture)
- `spacy/` — fake token/doc doubles (W6, offline offset/dep/dep_graph/paths)
- `lexicons/` — small TSV lexicons (W4, finder unit tests)

Do NOT add network-dependent fixtures; record and replay only.
- `lexicons/genes.tsv` — small local gene lexicon (W5): 3 rows, `%%` extra-field
  header lines, used by the finder+rnorm integration test (offline).
- `brat/sample.ann` — W4: trimmed upstream inline .ann (24 -> 22 entities,
  T10/T21 dropped; dangling R2 deliberate). See test_brat.rb header.
- `pubtator/sample.txt` — W8: SYNTHESIZED Pubtator response body (2 PMIDs,
  4 + 2 gene mention rows), built from the documented response format
  (no network capture) for parser replay without network.
- `gnormplus/sample_output.tab` — W8: SYNTHESIZED GNormPlus output shape
  (PMID|t|/PMID|a| headers + start<TAB>literal<TAB>code mention rows, 6 rows
  across 2 documents) for the output-parsing lock-in.

All planned fixture slots are now landed (brat W4, lexicons W5, spacy doubles
live inline in test_spacy.rb W6, pubtator + gnormplus W8).
