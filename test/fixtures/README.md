# Test fixtures for scout-text (research/porting-plan.md D7)

## Provenance policy

Fixtures are either (a) trimmed excerpts of upstream test data, (b) SYNTHESIZED
from a documented response/output format with no network capture, or (c) small
local files written for this port. No fixture depends on the network.

## Contents

- `brat/sample.ann` — W4: trimmed upstream inline .ann (24 -> 22 entities,
  T10/T21 dropped; dangling R2 deliberate). See test_brat.rb header.
- `lexicons/genes.tsv` — W5: small local gene lexicon, 3 rows, `%%`
  extra-field header lines, used by the finder+rnorm integration test
  (offline).
- `pubtator/sample.txt` — W8: SYNTHESIZED Pubtator response body (2 PMIDs,
  4 + 2 gene mention rows), built from the documented response format
  (no network capture) for parser replay without network.
- `gnormplus/sample_output.tab` — W8: SYNTHESIZED GNormPlus output shape
  (PMID|t|/PMID|a| headers + start<TAB>literal<TAB>code mention rows, 6 rows
  across 2 documents) for the output-parsing lock-in.
- spaCy token/doc doubles are defined inline in `test_spacy.rb` (W6) rather
  than as files.
