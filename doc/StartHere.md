# scout-text documentation

scout-text is a Ruby library for text-mining: annotated text segments,
document corpora, named entity recognition, NLP utilities and bag-of-words
statistics. It is the Scout-ecosystem port of
[rbbt-text](https://github.com/mikisvaz/rbbt-text) 1.6.0.

Documentation is organized by **who is reading it**, not by topic:

```
doc/
├── StartHere.md            <- you are here
├── user/                   <- using scout-text in an application
│   ├── GettingStarted.md
│   ├── CoreConcepts.md
│   ├── Segmentation.md
│   ├── Corpus.md
│   ├── NamedEntityRecognition.md
│   ├── NLP.md
│   ├── BagOfWords.md
│   └── Assets.md
└── developer/              <- extending, porting and debugging scout-text
    ├── Architecture.md
    ├── Porting.md
    ├── Testing.md
    └── Quarantine.md
```

The forensic audit trail of the rbbt-text port lives outside `doc/`, in
[`../research/`](../research/). It is investigation output, not maintained
documentation.

## Choose your path

| You want to... | Read |
|---|---|
| install and run your first segment/tokenizer/corpus example | [user/GettingStarted.md](user/GettingStarted.md) |
| understand what a Segment, DocID, Corpus, NamedEntity **is** | [user/CoreConcepts.md](user/CoreConcepts.md) |
| slice, split, relocate or transform text with offsets preserved | [user/Segmentation.md](user/Segmentation.md) |
| store documents and fetch them back by namespace/id/type | [user/Corpus.md](user/Corpus.md) |
| find entities in text (dictionary, regexp, CRF, web services) | [user/NamedEntityRecognition.md](user/NamedEntityRecognition.md) |
| chunk sentences, split sentences, run spaCy | [user/NLP.md](user/NLP.md) |
| count words, TF-IDF, KL divergence, greek letters, stopwords | [user/BagOfWords.md](user/BagOfWords.md) |
| know which data files ship with the gem and how to reach them | [user/Assets.md](user/Assets.md) |
| understand the module layout and the data flow | [developer/Architecture.md](developer/Architecture.md) |
| know where each file came from, and why bugs were fixed / things quarantined | [developer/Porting.md](developer/Porting.md) |
| run or extend the test suite (unit / integration / system) | [developer/Testing.md](developer/Testing.md) |
| revive one of the not-yet-ported rbbt-text tools | [developer/Quarantine.md](developer/Quarantine.md) |
| inspect the audit evidence itself (inventories, bug list, coverage matrix) | [../research/](../research/) |

## Reading paths

| Path | Sequence |
|---|---|
| **New user** | GettingStarted -> CoreConcepts -> (Segmentation / Corpus / NER as needed) |
| **Migrating from rbbt-text** | CoreConcepts (renaming table) -> developer/Porting.md -> developer/Quarantine.md |
| **Contributor / debugger** | developer/Architecture.md -> developer/Testing.md -> developer/Porting.md |
| **Auditor** | developer/Porting.md -> research/synthesis-report.md -> research/porting-plan.md |

## Stability of information

Information in this tree is kept in a deliberate stability order:

```
source code (authoritative)  >  research/  >  doc/developer/  >  doc/user/
```

`doc/user/` and `doc/developer/` describe the code as it is; when they and
the source disagree, the source wins. `research/` is a point-in-time record
of the audit that produced this port (Wave 0-9 execution logs, inventory
notes, the coverage matrix); it may refer to intermediate states and should
be read as history, not as a spec.
