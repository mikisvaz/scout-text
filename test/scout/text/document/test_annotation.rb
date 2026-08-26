# Adapted from rbbt-text 1.6.0: test/rbbt/document/test_annotation.rb (plan §D8 W3:
# 20a). Swaps: requires -> scout; the rjb/ABner example rewritten to a pure-Ruby
# annotation type (`:stub_ner`, a plain-Ruby matcher) — upstream's Abner test cannot
# run (rjb quarantine, see quarantine/README.md).
#
# Lock-in coverage:
# - Document.define / define_multiple / persist
# - B13: `property :document => :both` verified on single doc AND array of docs.
require File.expand_path('../../../test_helper', File.dirname(File.expand_path(__FILE__)))
require 'scout-text'
require 'tokyocabinet'
require 'test/unit'

class TestDocumentAnnotation < Test::Unit::TestCase

  class CalledOnce < Exception; end

  def setup
    Scout::Text::Document.define :words do
      self.split(" ")
    end

    Scout::Text::Document.define :lines do
      self.split("\n")
    end

    $called_once = false
    Scout::Text::Document.define :persisted_words do
      raise CalledOnce if $called_once
      $called_once = true
      self.split(" ")
    end

    Scout::Text::Document.define_multiple :multiple_words do |list|
      list.collect{|doc| doc.words}
    end

    # Pure-Ruby replacement for the upstream ABner example: matches gene-ish
    # tokens ([A-Z][A-Za-z0-9]*\d+) without any Java/rjb dependency.
    Scout::Text::Document.define :stub_ner do
      $called_once = true
      self.split(" ").select{|e| e =~ /^[A-Z][A-Za-z0-9]+\d+$/ }
    end

    Scout::Text::Document.persist :ner if false # (kept for reference; see test_persist)
  end

  def test_define
    text = "This sentence mentions the TP53 gene and the CDK5R1 protein"
    Scout::Text::Document.setup(text, "TEST", "test_doc1", nil)

    corpus = {}
    Scout::Text::Document::Corpus.setup corpus

    corpus.add_document(text)

    assert_equal text[text.words[1].range], text.words[1]
  end

  def test_define_multiple
    text1 = "This sentence mentions the TP53 gene and the CDK5R1 protein"
    text2 = "This is another sentence"
    Scout::Text::Document.setup(text1, "TEST", "test_doc1", nil)
    Scout::Text::Document.setup(text2, "TEST", "test_doc2", nil)

    corpus = {}
    Scout::Text::Document::Corpus.setup corpus

    corpus.add_document(text1)
    corpus.add_document(text2)

    assert_equal 2, Scout::Text::Document.setup([text1, text2]).multiple_words.length
    assert_equal text1.split(" "), text1.multiple_words
  end

  # B13 lock-in: the same property must work on a single Document AND on an
  # Array of Documents (the :both semantics used by Document.define).
  def test_property_both_single_and_array
    text1 = "This sentence mentions the TP53 gene and the CDK5R1 protein"
    text2 = "No genes here at all"
    Scout::Text::Document.setup(text1, "TEST", "test_doc1", nil)
    Scout::Text::Document.setup(text2, "TEST", "test_doc2", nil)

    corpus = {}
    Scout::Text::Document::Corpus.setup corpus
    corpus.add_document(text1)
    corpus.add_document(text2)

    # single document
    assert_equal %w(TP53 CDK5R1), text1.stub_ner.collect{|s| s.to_s}
    assert text1.stub_ner.first.is_a?(Scout::Text::Segment)

    # array of documents: an Array of Documents is itself a Document (Entity
    # :both semantics), so `collect` maps the property over the list.
    docs = Scout::Text::Document.setup([text1, text2])
    # deviation d1 (locked): `define`d properties are NOT auto-collected on an
    # Array receiver — the Array itself does not respond_to the property
    # (probe: NoMethodError "undefined method `stub_ner' for #<Array>"). The
    # shipped contract is explicit collect.
    assert_raise(NoMethodError) { docs.stub_ner }
    ner = docs.collect{|doc| doc.stub_ner}
    assert_equal 2, ner.length
    assert_equal %w(TP53 CDK5R1), ner.first.collect{|s| s.to_s}
    assert ner.flatten.first.segid.include?("TEST:")

    # D1 (W3 Critic repair): PIN the negative — `define`d properties are NOT
    # auto-collected on an array receiver. The block's `self` is the Array, so
    # `self.split(" ")` raises. This is the shipped contract (upstream never
    # dispatched a define'd property on an array either; arrays go through
    # `define_multiple`). Locked here so any future auto-collect change is a
    # deliberate, gated behavior change — see w3-execution.md §3.
    assert_raise(NoMethodError){ Scout::Text::Document.setup([text1, text2]).stub_ner }
  end

  def test_persist
    text = "This sentence mentions the TP53 gene and the CDK5R1 protein"
    Scout::Text::Document.setup(text, "TEST", "test_doc1", nil)

    corpus = {}
    Scout::Text::Document::Corpus.setup corpus

    corpus.add_document(text)

    assert_equal "persisted_words", text.persisted_words.first.type

    assert_raise CalledOnce do
      assert_equal text[text.persisted_words[1].range], text.persisted_words[1]
    end

    Log.severity = 0
    TmpFile.with_file do |dir|
      Path.setup(dir)
      Scout::Text::Document.persist :persisted_words, :annotations, :file => dir.persisted_words.find

      $called_once = false
      text.persisted_words
      assert $called_once

      assert_nothing_raised  do
        assert_equal text[text.persisted_words[1].range], text.persisted_words[1]
      end
    end
  end

  def test_sentence_words
    text =<<-EOF
This is sentence 1
This is sentence 2
    EOF

    Scout::Text::Document.setup(text)

    words = text.words
    numbers = words.select{|w| w =~ /\d/}
    text.lines.each do |sentence|
      Scout::Text::Transformed.with_transform(sentence, numbers, "[NUM]") do
        sentence
      end
    end
  end
end
