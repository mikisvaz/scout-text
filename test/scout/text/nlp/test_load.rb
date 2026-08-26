# NEW (plan §D8 W6 / bug B1 lock-in): bare require of the nlp chain must not raise.
# Upstream `require 'rbbt/nlp/nlp'` raised NameError at load time (undefined
# LocalPersist). The scout port deletes those lines (see nlp.rb header).
require File.expand_path(File.join(File.dirname(__FILE__), '..', '..', '..', '..', 'test_helper'))
require 'scout/text/nlp/nlp'

class TestNLPLoad < Test::Unit::TestCase
  def test_bare_require_raises_nothing
    # Loaded by the main chain already; assert the module constants exist and that a
    # fresh subprocess require also succeeds (the real B1 regression proof).
    assert Scout::Text::NLP.const_defined?(:NEW_LINE_MASK)
    assert_equal "\t\t \t  \t", Scout::Text::NLP::NEW_LINE_MASK

    out = `ruby -Ilib -e "require 'scout/text/nlp/nlp'; puts 'loaded'; puts defined?(Scout::Text::NLP)" 2>&1`
    assert $?.success?, "subprocess require failed:\n#{out}"
    assert_match(/^loaded/, out)
    assert_match(/^constant$/, out)
  end

  def test_no_local_persist_references
    src = File.read(File.expand_path(File.join(File.dirname(__FILE__), '..', '..', '..', '..', '..', 'lib', 'scout', 'text', 'nlp', 'nlp.rb')))
    # B1: the fix is the ABSENCE of these lines (they appear only inside the header
    # comment explaining the deletion).
    refute src =~ /^\s*extend LocalPersist/, "LocalPersist extend resurrected"
    refute src =~ /^\s*self\.local_persist_dir/, "local_persist_dir resurrected"
    # ...and the replacement call is present:
    assert src.include?('Persist.persist(Digest::MD5.hexdigest(input), :string'), "Persist.persist swap missing"
  end
end
