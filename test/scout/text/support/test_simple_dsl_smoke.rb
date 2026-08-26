# Unit smoke tests for the W0 scaffolding itself (vendored SimpleDSL).
require File.expand_path('../test_helper', File.dirname(File.dirname(File.dirname(__FILE__))))

# Capturing host: the SimpleDSL contract is `parse`/`hook_method`/`load_config`
# + a DSL action method (rbbt-text's Tokenizer defines `tokens`, `compare`,
# `transform`...). We drive `load_config(:main, file)` through a real host class
# below, so the vendored hook/parse machinery is exercised end to end.
class DSLHost
  include Scout::Text::SimpleDSL
  attr_reader :config

  def initialize
    @config = {}
  end

  # The action method SimpleDSL routes `tokens do ... end` through while hooked.
  def main(*args, &block)
    @config[:main_args] = args
    @config[:main_block] = block
    nil
  end
end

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

    host = DSLHost.new
    # load_config(method, file): hooks :main over method_missing, so the shipped
    # `tokens do ... end` / `compare ... end` top-level calls in the config file
    # land in DSLHost#main instead of raising NoMethodError.
    host.load_config(:main, file)

    cfg = host.config
    assert cfg.key?(:main_block) || cfg.key?(:main_args),
           "config not populated through the DSL hook: #{cfg.keys.inspect}"
  end

  def test_load_config_missing_file_raises_dsl_error
    host = DSLHost.new
    missing = Scout::Text.share.rnorm['no_such_config']
    assert_raises(Scout::Text::SimpleDSL::ConfigFileMissingError) do
      host.load_config(:main, missing)
    end
  end
end
