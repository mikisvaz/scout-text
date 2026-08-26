# Adapted from rbbt-text 1.6.0: test/rbbt/ner/test_regexpNER.rb (plan §D7: 29a).
# Swaps: requires -> scout; RegExpNER -> Scout::Text::RegExpNER; Segmented ->
# Scout::Text::Segmented. Assertion values kept.
# NEW (plan §D8 W4): test_split_on_matches lock-in for bug B5 — pattern A match
# containing a pattern B match must be excluded when split_on_matches=true and
# included when false. Upstream's dead line 47 made the flag a no-op.
require File.expand_path('../../../test_helper', File.dirname(File.expand_path(__FILE__)))

class TestRegExpNER < Test::Unit::TestCase
  RegExpNER = Scout::Text::RegExpNER

  def test_match_regexp
    sentence = "In this sentence I should find this and 'that'"

    regexp = /this/
    matches = RegExpNER.match_regexp(sentence, regexp)

    assert_equal ["this", "this"], matches
    assert_equal "In ".length, matches[0].offset
    assert_equal "In this sentence I should find ".length, matches[1].offset

    regexp_list = [/this/, /that/]
    matches = RegExpNER.match_regexp_list(sentence, regexp_list)

    assert_equal ["this", "this", "that"], matches
    assert_equal "In ".length, matches[0].offset
    assert_equal "In this sentence I should find ".length, matches[1].offset

    regexp_hash = {:this => /this/, :that => /that/}
    matches = RegExpNER.match_regexp_hash(sentence, regexp_hash)

    assert_equal ["this", "this", "that"].sort, matches.sort
    assert_equal "In ".length, matches.select{|m| m.entity_type == :this}[0].offset
    assert_equal "In this sentence I should find ".length, matches.select{|m| m.entity_type == :this}[1].offset
    assert_equal :this, matches.select{|m| m.entity_type == :this}[0].entity_type
  end

  def test_define_regexps
    sentence = "In this sentence I should find this and 'that'"

    ner = RegExpNER.new
    ner.define_regexp do
      this /this/
      that /that/
    end

    matches = ner.entities(sentence)
    assert_equal ["this", "this", "that"].sort, matches.sort
    assert_equal "In ".length, matches.select{|m| m.entity_type == :this }[0].offset
    assert_equal "In this sentence I should find ".length, matches.select{|m| m.entity_type == :this }[1].offset
    assert_equal :this, matches.select{|m| m.entity_type == :this }[0].entity_type
  end


  def test_entities
    sentence = "In this sentence I should find this and 'that'"

    ner = RegExpNER.new({:this => /this/, :that => /that/})
    matches = ner.entities(sentence)
    assert_equal ["this", "this", "that"].sort, matches.sort
    assert_equal "In ".length, matches.select{|m| m.entity_type == :this}[0].offset
    assert_equal "In this sentence I should find ".length, matches.select{|m| m.entity_type == :this}[1].offset
    assert_equal :this, matches.select{|m| m.entity_type == :this}[0].entity_type

    Scout::Text::Segmented.setup(sentence)
    ner_this = RegExpNER.new({:this => /this/})
    ner_that = RegExpNER.new({:that => /that/})
    sentence.segments ||= []
    sentence.segments += ner_this.entities(sentence)
    sentence.segments += ner_that.entities(sentence)
    matches = sentence.segments

    assert_equal ["this", "this", "that"].sort, matches.sort
    assert_equal "In ".length, matches.select{|m| m.entity_type == :this}[0].offset
    assert_equal "In this sentence I should find ".length, matches.select{|m| m.entity_type == :this}[1].offset
    assert_equal :this, matches.select{|m| m.entity_type == :this}[0].entity_type
  end

  def test_entities_captures
    sentence = "In this sentence I should find this and 'that'"

    ner = RegExpNER.new({:this => /this/, :that => /that/, :should => /I (should)/})
    matches = ner.entities(sentence)
    assert_equal ["this", "this", "that", "should"].sort, matches.sort
    assert_equal "In this sentence I ".length, matches.select{|m| m.entity_type == :should}[0].offset
    assert_equal :should, matches.select{|m| m.entity_type == :should}[0].entity_type
  end

  def test_entities_captures_repeat
    sentence = "In a sentence I should find not this but this"

    ner = RegExpNER.new({:this => /not this but (this)/})
    matches = ner.entities(sentence)
    assert sentence[0..matches.first.offset-1].include?('this')
  end


  def test_entities_named_captures
    sentence = "In a sentence I should find not this but this"

    ner = RegExpNER.new({:this => /(?<who>I) should find not this but (this)/})
    matches = ner.entities(sentence)
  end



  def test_regexp_order
    text =<<-EOF
  * Human AUC 0-24h= 7591 ng.h/ml at 30 mg/day    In mice, dietary administration of aripiprazole at doses of 1, 3, and 10 asdf mg/kg/day for 104 weeks was
  associated with increased incidences of mammary tumors, namely adenocarcinomas
    EOF



    regexp = RegExpNER.new
    regexp.define_regexp do
      dosage           /\d+\s*(?:[mnukg]{1,2}|mol)(?:\/[mnguk]{1,2})?(?:\/day|d|hour|h|minute|min|m)?/i
      time             /[\d\.]+\s+(?:minute|hour|day|week|mounth|year)s?/i
    end

    offsets = {
      "7591 ng" => 21,
      "30 mg/day" => 37,
      "104 weeks" => 142,
    }
    regexp.match(text).each do |entity|
      assert_equal offsets[entity], entity.offset
    end
  end

  # NEW: B5 lock-in. Upstream line 47 (`chunks = Segment.split(text, [])`) was a
  # dead reassignment that made split_on_matches a no-op. With it deleted:
  #   - split_on_matches = true  -> later patterns are confined to the chunks
  #     OUTSIDE earlier matches, so a pattern-B match inside a pattern-A match is
  #     dropped.
  #   - split_on_matches = false -> no protection, both matches returned.
  def test_split_on_matches
    text = "ATP binding protein is overexpressed in liver"
    regexp_hash = {:A => /ATP binding protein/, :B => /protein/}

    # Exact semantics (verified against upstream Segment.split): the matched text
    # itself STAYS a chunk (skip_segments is never passed), so a pattern B wholly
    # inside A still fires. What split_on_matches protects against is a match that
    # STRADDLES a previous match: the text is cut at the match boundaries, so a
    # crossing pattern cannot match any single chunk.
    text = "ATP binding protein is overexpressed in liver"

    # B ("protein is over") straddles out of A's span (A = 0..18):
    on = RegExpNER.match_regexp_hash(text, {:A => /ATP binding protein/, :B => /protein is over/}, true)
    assert_equal ["ATP binding protein"], on.collect{|m| m.to_s}
    assert ! on.collect{|m| m.to_s}.include?("protein is over")

    off = RegExpNER.match_regexp_hash(text, {:A => /ATP binding protein/, :B => /protein is over/}, false)
    assert off.collect{|m| m.to_s}.include?("ATP binding protein")
    assert off.collect{|m| m.to_s}.include?("protein is over")
    assert_equal 2, off.length

    # Same protection inside one regexp_list (matches accumulate across regexps):
    list_on  = RegExpNER.match_regexp_list(text, [/ATP binding protein/, /protein is over/], :X, true)
    list_off = RegExpNER.match_regexp_list(text, [/ATP binding protein/, /protein is over/], :X, false)
    assert ! list_on.collect{|m| m.to_s}.include?("protein is over")
    assert list_off.collect{|m| m.to_s}.include?("protein is over")

    # Chunk layout the fix restores (upstream dead line always produced 1 chunk):
    chunks = Scout::Text::Segment.split(text, [Scout::Text::NamedEntity.setup("ATP binding protein", :offset => 0, :entity_type => :A)])
    assert_equal 2, chunks.length
    assert_equal ["ATP binding protein", " is overexpressed in liver"], chunks.collect{|c| c.to_s}
  end
end
