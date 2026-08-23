# Adapted from rbbt-text 1.6.0: test/rbbt/ner/test_brat.rb (plan §D7, row 19).
# Upstream test had ZERO assertions (it only `iii`-dumped the parse result), so the
# plan requires >= 4 real assertions on a fixture .ann. The fixture
# `test/fixtures/brat/sample.ann` is a TRIM of the upstream inline .ann:
# 24 -> 22 entities (T10 and T21 dropped); the dangling `R2 ... Arg1:T10` is created
# BY that trim and is deliberately left in to lock parser tolerance.
# Swaps: requires -> scout; Brat -> Scout::Text::Brat; Relationship ->
# Scout::Text::Relationship.
require File.expand_path('../../../test_helper', File.dirname(File.expand_path(__FILE__)))

class TestBrat < Test::Unit::TestCase
  Brat = Scout::Text::Brat
  NamedEntity = Scout::Text::NamedEntity

  FIXTURE = File.expand_path('../../../../fixtures/brat/sample.ann', File.dirname(File.expand_path(__FILE__)))

  def test_load_from_fixture_file
    entities, relationships = Brat.load(File.open(FIXTURE))

    # >= 4 real assertions (plan W4)
    assert_equal 22, entities.length
    assert_equal 3, relationships.length

    nrl = entities.select{|e| e == 'Nrl'}
    assert_equal 9, nrl.length
    assert_equal 52, nrl.first.offset
    assert_equal 'DBTF', nrl.first.entity_type

    # AnnotatorNotes attach as codes; '-' notes are kept verbatim as upstream does
    assert_equal '4901', entities.select{|e| e == 'Nrl'}.first.code
    assert_equal '6010', entities.select{|e| e == 'rhodopsin'}.first.code

    rhodopsin = entities.select{|e| e == 'rhodopsin'}
    assert_equal 4, rhodopsin.length
    assert_equal 80, rhodopsin.first.offset

    rel = relationships.first
    assert_equal 'ACTIVATION', rel.type
    assert_equal 2, rel.terms.length
    assert rel.terms.collect{|t| t}.include?('Nrl')
    assert rel.terms.collect{|t| t}.include?('rhodopsin')
  end

  def test_load_from_string_io
    text =<<-EOF
T2	DBTF 52 55	Nrl
#2	AnnotatorNotes T2	4901
R1	ACTIVATION Arg1:T2 Arg2:T2
    EOF

    entities, relationships = Brat.load(StringIO.new(text))
    assert_equal 1, entities.length
    assert_equal 1, relationships.length
    assert_equal '4901', entities.first.code
    assert_equal 'ACTIVATION', relationships.first.type
  end
end
