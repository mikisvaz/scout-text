# Getting started

*User guide - installation and first steps.*

Source of truth: `lib/scout/text.rb`, `test/unit/scout/text/` (every example
below is exercised by the shipped tests).

## Install

The gem is `scout-text` (version 0.1.0). Runtime dependencies:

- `scout-essentials` - Resource, Path, Persist, Misc, Log, IndiferentHash
- `scout-gear` - TSV, Entity/annotation machinery, FixWidthTable, TSVAdapter
- `tokyocabinet` - the corpus backing store
- `stemmer` - optional at load time, needed for `stem: true` behavior
- `rest-client` - optional at load time, needed by the Pubtator NER

From a checkout:

```bash
gem build scout-text.gemspec
gem install scout-text-0.1.0.gem
```

or, for development, just put `lib/` on the load path.

## Require

```ruby
require 'scout-text'      # or require 'scout/text'
```

`scout-text` requires `scout-essentials` and `scout-gear` first; everything
lives under `Scout::Text`. It never requires `rbbt-util`.

## Five-minute tour

Everything is a String you *annotate*, not a wrapper object:

```ruby
require 'scout-text'

# 1. Segments: a String with an offset inside a document
s = Scout::Text::Segment.setup("kinase", 8)
s.offset   # => 8
s.range    # => 8...14
s.eend     # => 13   (inclusive end)

# 2. Tokens
Scout::Text::Token.tokenize("a; b c").collect(&:to_s)   # => ["a;", "b", "c"]

# 3. Documents and a corpus
doc = Scout::Text::Document.setup("Some text", "TEST", "1", "TEXT")
doc.docid.to_s   # => "TEST:1:TEXT:9db5682a4d778ca2cb79580bdb67083f"

corpus = Scout::Text::Document::Corpus.setup({})         # in-memory (Hash)
corpus.add_document(doc)
corpus[doc.docid.to_s].to_s        # => "Some text"

# 4. Dictionary NER
require 'tmpfile'   # use Scout::TmpFile from scout-essentials in real code
lexicon = "C1;aa;AA;bb b\nC2;11;22;3 3;bb\n"
TmpFile.with_file(lexicon) do |file|
  tsv  = TSV.open(file, :sep => ';', :type => :flat)
  ner  = Scout::Text::TokenTrieNER.new("Gene", tsv)
  ner.match("aa bb").collect { |m| [m.to_s, m.code] }
  # => [["aa", ["C1"]], ["bb", ["C2"]]]
end

# 5. Bag of words
Scout::Text::BagOfWords.count("the kinase BRAF kinase")
# => {"kinas" => 2, "braf" => 1}   (stopwords removed, words > 2 chars, stemmed)
```

Note on the corpus example: the keys stored by `add_document` are
**digest-carrying docids** (`namespace:id:type:digest`), so
`corpus.docids("TEST")` finds nothing; use the trailing-colon prefix form
`corpus.docids("TEST:")` (or `"all"`), which is what the shipped tests do.

Note on `TokenTrieNER`: the lexicon is the **positional second argument**
(`file`), and the practical constructor form is a TSV (`TSV.open(...,
:type => :flat)`) or a `Hash` of token-chain => code. See
[NamedEntityRecognition.md](NamedEntityRecognition.md).

## What next

- [CoreConcepts.md](CoreConcepts.md) - the five central abstractions and how
  they compose.
- [Segmentation.md](Segmentation.md), [Corpus.md](Corpus.md),
  [NLP.md](NLP.md), [NamedEntityRecognition.md](NamedEntityRecognition.md),
  [BagOfWords.md](BagOfWords.md) - topic guides.
- [Assets.md](Assets.md) - the shipped data files (greek, stopwords, rnorm
  configs, install scripts).
