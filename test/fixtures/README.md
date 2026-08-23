# Test fixtures for scout-text (research/porting-plan.md D7).

Planned contents (land with their waves):

- `brat/` — sample `.ann` standoff annotations (W4, brat parser unit tests)
- `pubtator/` — recorded response bodies (W8, parser replay without network)
- `spacy/` — fake token/doc doubles (W6, offline offset/dep/dep_graph/paths)
- `lexicons/` — small TSV lexicons (W4, finder unit tests)

Do NOT add network-dependent fixtures; record and replay only.
