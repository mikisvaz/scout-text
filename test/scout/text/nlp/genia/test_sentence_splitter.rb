# NEW (plan §D8 W6 / bug B8 lock-in): genia sentence splitter must define
# event_extraction exactly once (the live, working definition).
require File.expand_path(File.join(File.dirname(__FILE__), '..', '..', '..', '..', 'test_helper'))
require 'scout/text/nlp/genia/sentence_splitter'

class TestGeniaSingleDef < Test::Unit::TestCase
  def test_single_event_extraction_def
    src = File.read(File.expand_path(File.join(File.dirname(__FILE__), '..', '..', '..', '..', '..', '..', 'lib', 'scout', 'text', 'nlp', 'genia', 'sentence_splitter.rb')))
    defs = src.scan(/^\s*def self\.event_extraction/).length
    assert_equal 1, defs, "expected exactly one def self.event_extraction, got #{defs} (B8 regression)"
  end

  def test_event_extraction_behavior_of_surviving_def
    text = "This is a sentence. Here is another one."
    events, marks = Scout::Text::NLP.event_extraction(text)
    assert events.include?("pw_sentence"), "live def must extract features: #{events[0,80].inspect}"

    # The dead first def's signature difference: it emitted events but never rewrote
    # `line`, so its while-loop never terminated for this input. The LIVE def marks the
    # text with __<n>__ placeholders.
    assert marks.include?("sentence.__0____ "), "live def must mark the text: #{marks.inspect}"
  end
end
