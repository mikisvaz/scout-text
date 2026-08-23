# Adapted from rbbt-text 1.6.0: test/rbbt/bow/test_dictionary.rb (plan §D7:
# dictionary 29a; the upstream-failing limit assertion now green, plan B6).
# Swaps: requires -> scout, BagOfWords -> Scout::Text::BagOfWords.
require File.expand_path('../../../test_helper', File.dirname(File.expand_path(__FILE__)))
require 'test/unit'
require 'scout/text/bow/dictionary'
require 'scout/text/bow/bow'

class TestDictionary < Test::Unit::TestCase

  def test_standard
    docs = []
    docs << Scout::Text::BagOfWords.terms("Hello World", false)
    docs << Scout::Text::BagOfWords.terms("Hello Yin Yin", false)

    dict = Scout::Text::Dictionary.new
    docs.each{|doc| dict.add doc}

    assert_equal(2, dict.terms["hello"])
    assert_equal(2, dict.terms["yin"])
    assert_equal(0, dict.terms["bye"])
    assert_equal(1, dict.terms["world"])
  end

  def test_tf_idf
    docs = []
    docs << Scout::Text::BagOfWords.terms("Hello World", false)
    docs << Scout::Text::BagOfWords.terms("Hello Yin Yin", false)


    dict = Scout::Text::Dictionary::TF_IDF.new
    docs.each{|doc| dict.add doc}

    assert_equal(2, dict.terms["hello"])
    assert_equal(2, dict.terms["yin"])
    assert_equal(0, dict.terms["bye"])
    assert_equal(1, dict.terms["world"])


    assert_equal(1,   dict.df["hello"])
    assert_equal(0.5, dict.df["yin"])
    assert_equal(0,   dict.df["bye"])
    assert_equal(0.5, dict.df["world"])

    assert_equal(2.0/5, dict.tf["hello"])
    assert_equal(2.0/5, dict.tf["yin"])
    assert_equal(0,     dict.tf["bye"])
    assert_equal(1.0/5,   dict.tf["world"])

    assert_equal(Math::log(1), dict.idf["hello"])
    assert_equal(Math::log(2), dict.idf["yin"])
    assert_equal(0,            dict.idf["bye"])
    assert_equal(Math::log(2), dict.idf["world"])

    assert_equal(2.0/5 * Math::log(1),   dict.tf_idf["hello"])
    assert_equal(2.0/5 * Math::log(2), dict.tf_idf["yin"])
    assert_equal(0,                      dict.tf_idf["bye"])
    assert_equal(1.0/5 * Math::log(2), dict.tf_idf["world"])
  end

  def test_best
    docs = []
    docs << Scout::Text::BagOfWords.terms("Hello World", false)
    docs << Scout::Text::BagOfWords.terms("Hello Yin Yin", false)


    dict = Scout::Text::Dictionary::TF_IDF.new
    docs.each{|doc| dict.add doc}

    assert_equal(1, dict.best(:limit => 1).length)
    assert(dict.best(:limit => 1).include? "yin")
  end

  # B6 lock-in: TF_IDF#best returns EXACTLY limit terms (upstream off-by-one
  # `slice(0, limit-1)` made :limit => 1 return [], and this exact assertion
  # fail upstream; now exact).
  def test_best_exact_limit
    docs = []
    docs << Scout::Text::BagOfWords.terms("Hello World", false)
    docs << Scout::Text::BagOfWords.terms("Hello Yin Yin", false)

    dict = Scout::Text::Dictionary::TF_IDF.new
    docs.each{|doc| dict.add doc}

    1.upto(3) do |n|
      assert_equal(n, dict.best(:limit => n).length, "TF_IDF#best(limit: #{n})")
    end
  end

  def test_kl
    docs = []
    docs << [Scout::Text::BagOfWords.terms("Hello World", false), :+]
    docs << [Scout::Text::BagOfWords.terms("Hello Cruel World", false), :+]
    docs << [Scout::Text::BagOfWords.terms("Hello Yan Yan", false), :-]
    docs << [Scout::Text::BagOfWords.terms("Hello Yin Yin", false), :-]


    dict = Scout::Text::Dictionary::KL.new
    docs.each{|doc| dict.add *doc}

    assert_equal(0, dict.kl["hello"])
    assert_equal(dict.kl['yan'], dict.kl['yin'])
    assert_in_delta(1 * Math::log(1 / 0.000001), dict.kl["world"],0.01)
    assert_in_delta(0.5 * Math::log(0.5 / 0.000001), dict.kl["cruel"],0.01)
  end

  # B6 lock-in: KL#best returns EXACTLY limit terms.
  def test_kl_best_exact_limit
    docs = []
    docs << [Scout::Text::BagOfWords.terms("Hello World", false), :+]
    docs << [Scout::Text::BagOfWords.terms("Hello Cruel World", false), :+]
    docs << [Scout::Text::BagOfWords.terms("Hello Yan Yan", false), :-]
    docs << [Scout::Text::BagOfWords.terms("Hello Yin Yin", false), :-]

    dict = Scout::Text::Dictionary::KL.new
    docs.each{|doc| dict.add *doc}

    1.upto(3) do |n|
      assert_equal(n, dict.best(:limit => n).length, "KL#best(limit: #{n})")
    end
  end

  # B6 lock-in: safe reconstruction. Upstream `Hash[*flat]` raised ArgumentError
  # on odd flattened arrays; reconstruction is now done pair-wise and returns a
  # Hash even when fewer terms than limit are available.
  def test_best_reconstruction_returns_hash
    docs = []
    docs << Scout::Text::BagOfWords.terms("Hello World", false)
    docs << Scout::Text::BagOfWords.terms("Hello Yin Yin", false)

    dict = Scout::Text::Dictionary::TF_IDF.new
    docs.each{|doc| dict.add doc}

    res = dict.best(:limit => 10)
    assert_kind_of(Hash, res)
    assert(res.length >= 1)
    # limit larger than the corpus still returns every term available
    assert_equal(dict.tf_idf.keys.length, res.length)
  end
end
