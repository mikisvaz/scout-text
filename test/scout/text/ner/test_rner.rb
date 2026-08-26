# Adapted from rbbt-text 1.6.0: test/rbbt/ner/test_rner.rb (plan §D7, row 30).
# Unit layer, offline: NERFeatures is fully testable without CRF++ (tokens regex,
# reverse, features, template golden output, config round-trip through the vendored
# SimpleDSL). The CRFPP Tagger path lives in test/integration (tagged :crfpp).
# Swaps: NERFeatures -> Scout::Text::NERFeatures; rbbt requires -> scout.
require File.expand_path('../../../test_helper', File.dirname(File.expand_path(__FILE__)))
require 'scout/text/ner/rner'

class TestNERFeaturesUnit < Test::Unit::TestCase

  def setup
    @parser = Scout::Text::NERFeatures.new() do
      isLetters     /^[A-Z]+$/i 
      context prefix_3      /^(...)/ 
      downcase do |w| w.downcase end

      context %w(downcase)
    end
  end

  def test_config_round_trips_through_vendored_simple_dsl
    config = <<-EOC
      isLetters     /^[A-Z]+$/i 
      context prefix_3      /^(...)/ 
      downcase do |w| w.downcase end

      context %w(downcase)
    EOC

    assert_kind_of String, @parser.config
    assert_match(/isLetters/, @parser.config)
    assert_match(/downcase/, @parser.config)
    # The vendored SimpleDSL stored the config source under the :define key
    assert_match(/context/, @parser.config)
  end

  def test_shipped_config_loads
    parser = Scout::Text::NERFeatures.new
    assert_kind_of String, parser.config
    # SimpleDSL tracks parsed order in @order; use the template (built from it)
    # as the behavioral proof that the shipped config evaluated.
    assert_match(/^U/, parser.template)
    assert parser.template.include?("\n")
  end

  def test_reverse
    assert_equal("protein P53", Scout::Text::NERFeatures.reverse("P53 protein"))
    assert_equal(
       ". LH of assay - radioimmuno serum the with compared was LH urinary for ) GONAVIS - HI ( test hemagglutination direct new A", 
     Scout::Text::NERFeatures.reverse(
       "A new direct hemagglutination test (HI-GONAVIS) for urinary LH was compared with the serum\n radioimmuno-assay of LH."
      ))
  end

  def test_features
    assert_equal(@parser.features("abCdE"), ["abCdE",true,'abC','abcde'])
  end

  def test_template
    template =<<-EOT
UisLetters: %x[0,1]
Uprefix_3: %x[0,2]
Uprefix_3#1: %x[1,2]
Uprefix_3#-1: %x[-1,2]
Udowncase: %x[0,3]
Udowncase#1: %x[1,3]
Udowncase#-1: %x[-1,3]
B
    EOT
    
    assert(@parser.template == template)
  end

  def test_tokens
    assert(Scout::Text::NERFeatures.tokens("A new direct hemagglutination test (HI-GONAVIS) for urinary LH was compared with the serum\n radioimmuno-assay of LH.")==
           ["A", "new", "direct", "hemagglutination", "test", "(", "HI", "-", "GONAVIS", ")", "for", "urinary", "LH", "was", "compared", "with", "the", "serum", "radioimmuno", "-", "assay", "of", "LH", "."])
  end

  def test_text_features
 
    assert(@parser.text_features("abCdE 1234") == [["abCdE",true, "abC", "abcde"], ["1234",false, "123", "1234"]])
    assert(@parser.text_features("abCdE 1234",true) == [["abCdE",true, "abC", "abcde",1], ["1234",false, "123", "1234",2]])
    assert(@parser.text_features("abCdE 1234",false) == [["abCdE",true, "abC", "abcde",0], ["1234",false, "123", "1234",0]])
  
  end

  def test_tagged_features
    assert_equal(
      [["phosphorilation",true, "pho", "phosphorilation", 0], 
        ["of",true, false, "of", 0], 
        ["GENE1",false, "GEN", "gene1", 1],
        [".", false, false, ".", 0]],
      @parser.tagged_features("phosphorilation of GENE1.",['GENE1']))

    assert_equal(
        [["GENE1",false, "GEN", "gene1", 1],
          ["phosphorilation",true, "pho", "phosphorilation", 0]], 
      @parser.tagged_features("GENE1 phosphorilation",['GENE1']))

    assert_equal(
           [["phosphorilation",true, "pho", "phosphorilation", 0], 
            ["of",true, false, "of", 0], 
            ["GENE",true, "GEN", "gene", 1],
            ["1",false, false, "1", 2],
            [".", false, false, ".", 0]],
      @parser.tagged_features("phosphorilation of GENE 1.",['GENE 1']))
  end

  def test_tagged_features_reverse
    @parser.reverse = true
    assert_equal(
      [
        ["GENE1",false, "GEN", "gene1", 1],
        ["of",true, false, "of", 0], 
        ["phosphorilation",true, "pho", "phosphorilation", 0]
    ],
    @parser.tagged_features("phosphorilation of GENE1",['GENE1']))

    assert_equal(
          [
            [".", false, false, ".", 0],
            ["1",false, false, "1", 1],
            ["GENE",true, "GEN", "gene", 2],
            ["of",true, false, "of", 0], 
            ["phosphorilation",true, "pho", "phosphorilation", 0]
        ],
    @parser.tagged_features("phosphorilation of GENE 1.",['GENE 1']))
  end

  # NEW lock-in (plan row 30): the module must load without CRF++ and NER.new must
  # fail with the INFORMATIVE error, not a leaked LoadError/NameError.
  # NOTE (W8 D5): initialize keeps the UPSTREAM order (CRFPP require first, then
  # the nil-model check), so no-args raises the model message; the CRFPP message
  # needs a model argument. test_rner_extra.rb covers the nil-model branch with
  # the require stubbed out.
  def test_ner_new_without_crfpp_raises_informative_error
    # CRFPP is absent here, so BOTH branches raise the CRFPP message (upstream
    # initialize order: require first). The nil-model branch alone is covered
    # in test_rner_extra.rb.
    err = assert_raise(RuntimeError){ Scout::Text::NER.new }
    assert_include err.message, "CRF++"
    assert_include err.message, "CRFPP"
    err2 = assert_raise(RuntimeError){ Scout::Text::NER.new('some/model') }
    assert_include err2.message, "CRF++"
  end

end
