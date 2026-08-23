# Greek regression tests (plan §D8 W2 + adopted decision U1).
# Locks in: single-table derivation, TSV-not-Path type, deterministic
# first-name-wins inverse, round-trips, and the B3 bracket-path fix.
require File.expand_path('../../../test_helper', File.dirname(File.expand_path(__FILE__)))
require 'test/unit'
require 'scout/text/bow/misc'
require 'scout/text/text/misc'

class TestGreek < Test::Unit::TestCase

  def test_greek_characters_value_and_type
    # B3: `Rbbt.share.text.greek.tsv` (directory-chain trap, raised) ->
    # bracket path; returns a Hash, never a Path/String.
    t = Misc.greek_characters
    assert_equal("beta", t['β'])
    assert_equal("Beta", t['Β'])
    assert(t.is_a?(Hash), "greek_characters must be a Hash, got #{t.class}")
  end

  def test_greek_table_shape
    t = Scout::Text::Greek.table
    assert_equal(49, t.keys.length)   # 24 upper + 24 lower + final sigma
    # U1: rows now carry [name, transliteration] pairs
    assert_equal(["Alpha", "a"], t['Α'])
    assert_equal(["beta", "b"], t['β'])
  end

  def test_inverse_greek_deterministic
    Scout::Text::Greek.inverse_greek
    # documented first-name-wins collisions: epsilon row precedes eta,
    # omicron row precedes omega in share/text/greek.tsv
    assert_equal("epsilon", $inverse_greek['e'])
    assert_equal("omicron", $inverse_greek['o'])
    assert_equal("beta",    $inverse_greek['b'])
    # every value in $greek must be a key in $inverse_greek
    $greek.each{|name, translit| assert($inverse_greek.key?(translit), translit) }
  end

  def test_greek_round_trip
    g = Scout::Text::Greek.greek
    inv = Scout::Text::Greek.inverse_greek
    # non-colliding names round-trip exactly
    assert_equal("beta", inv[g['beta']])
    assert_equal("delta", inv[g['delta']])
    # Upstream rbbt/bow/misc.rb spelled the letter name `lamda`; the port normalizes
    # the spelling to `lambda` (share/text/greek.tsv header + row `λ lambda l`).
    # Note the map is name -> transliteration (the char is the tsv's first column,
    # surfaced by Misc.greek_characters instead).
    assert_equal("l", g['lambda'])
    assert_equal("lambda", inv['l'])
  end
end
