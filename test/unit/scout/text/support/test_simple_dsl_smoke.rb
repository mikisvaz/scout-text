# Unit smoke tests for the W0 scaffolding itself (vendored SimpleDSL).
require File.expand_path('../test_helper', File.dirname(File.dirname(File.dirname(__FILE__))))

class TestSimpleDSLSmoke < Test::Unit::TestCase
  def test_module_includable_and_config_error_reachable
    klass = Class.new { include Scout::Text::SimpleDSL }
    obj = klass.new
    assert_not_nil obj
    assert Scout::Text::SimpleDSL.const_defined?(:ConfigFileMissingError)
  end

  def test_shipped_tokens_default_loads_through_dsl_semantics
    file = Scout::Text.share.rnorm['tokens_default'].find
    assert File.exist?(file), "missing #{file}"
    config = {}
    probe = Object.new
    probe.instance_variable_set(:@config, config)
    probe.extend Scout::Text::SimpleDSL
    probe.instance_eval(Open.read(file))
    assert config.keys.any? { |k| k.to_s == 'tokens' }, "no tokens in #{config.keys.inspect}"
    assert config.keys.any? { |k| k.to_s == 'comparisons' }
  end
end
