# Vendored from rbbt-util 6.0.5: lib/rbbt/util/simpleDSL.rb (92 lines, logic verbatim;
# only the module nesting changed to Scout::Text::SimpleDSL, and the optional
# `method_source` require is rescue-wrapped as in the original).
#
# Provenance:
#   source file : https://github.com/mikisvaz/rbbt-util/blob/v6.0.5/lib/rbbt/util/simpleDSL.rb
#   gem/version : rbbt-util 6.0.5 (installed: /home/mvazque2/.rvm/gems/ruby-3.3.1/gems/rbbt-util-6.0.5)
#   license     : MIT
#   author      : Miguel Vazquez
#   vendored    : 2025-08-23, for scout-text (research/porting-plan.md D3)
#
# ScoutCoder: no scout-essentials/scout-gear equivalent exists (verified by grep across
# installed scout gems). Kept verbatim so shipped DSL configs (share/rnorm/*,
# share/rner/config.rb) evaluate identically; consumers `include Scout::Text::SimpleDSL`
# and rely on lexical resolution for `include SimpleDSL` lines (plan D3).
module Scout
  module Text
    module SimpleDSL

      class ConfigFileMissingError < StandardError; end
      class NoRuby2Ruby < StandardError; end

      private

      def hook_method(method = nil)
        method ||= :DSL_action
        @@restore_name = ("restore_DSL_" + method.to_s).to_sym
        @@method_name = method.to_sym

        class << self
          @restore_stack ||= []
          @restore_stack << @@restore_name
          alias_method(@@restore_name, :method_missing)
          alias_method(:method_missing, @@method_name)
        end
      end

      def unhook_method
        class << self
          alias_method(:method_missing, @restore_stack.pop)
        end
      end

      public

      def parse(method = nil, actions = nil, &block)

        actions ||= block

        hook_method(method)

        # Execute
        @config ||= {}
        if actions.is_a? Proc
          begin
            require 'method_source'
            @config[@@method_name] = actions.source.split("\n")[1..-2] * "\n"
          rescue Exception
            Log.exception $!
            @config[@@method_name] = NoRuby2Ruby.new "The gem ruby2ruby is not installed. It will not work on ruby 1.9."
          end

          instance_eval &actions
        elsif File.exist?(actions)

          @config[@@method_name] = File.open(actions).read

          instance_eval Open.read(actions), actions
        end

        unhook_method

      end


      # Processes a DSL. +method+ is the name of the method executed instead
      # of method_missing. The code to be evaluated as a DSL is either
      # specified in +&block+ or in the file pointed by +file+.
      def load_config(method = nil, file = nil, &block)
        @config = {}
        if file
          raise ConfigFileMissingError.new "Config file '#{ file }' is missing" unless File.exist? file
          parse(method, file)
        end

        if block
          parse(method, block)
        end
      end

      def config(action = nil)
        if action
          config = @config[action.to_sym]
        else
          config = @config[:DSL_action]
        end

        raise config if NoRuby2Ruby === config

        config
      end
    end
  end
end
