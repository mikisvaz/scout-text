# Tag gate helper for scout-text layered tests (research/porting-plan.md D7).
#
# ENV['TAGS'] is a comma-separated list of enabled tags (e.g. "network,gdep");
# the special value 'all' enables everything. `rake test` (unit layer) runs with
# TAGS empty, so any test calling `requires` auto-omits; `rake test:integration`
# defaults TAGS to 'all'.
module ScoutText
  module Tags
    DEFAULT = nil # unit layer: nothing enabled unless TAGS is set

    def self.enabled_list
      v = ENV['TAGS']
      return DEFAULT if v.nil? || v.strip.empty?
      v.split(',').collect { |t| t.strip.downcase.to_sym }
    end

    def self.enabled?(tag)
      list = enabled_list
      return false if list.nil?
      list.include?(:all) || list.include?(tag.to_s.downcase.to_sym)
    end

    def self.enabled
      enabled_list
    end
  end
end

# Call at the start of a test method: `requires :network, :python`
# -> omits (skips) the test unless every requested tag is enabled.
#
# ScoutCoder: test-unit 3.6.1 `omit` is the skip mechanism here (not minitest's
# `skip`); probing confirmed `omit "msg"` inside a test body yields a counted
# omission, exit 0.
module ScoutText
  module TagGates
    def requires(*tags)
      missing = tags.reject { |t| ScoutText::Tags.enabled?(t) }
      unless missing.empty?
        omit "needs #{missing.collect(&:to_s) * ' '}"
      end
    end
  end
end
