# Ported from rbbt-text 1.6.0: lib/rbbt/relationship.rb (plan D2 row 39, port).
# This is the LIVE Relationship (consumed by ner/brat and ner/patterns); the dead
# duplicate `segment/relationship.rb` was quarantined instead (plan B9).
# Swaps: require -> scout; module nested under Scout::Text; `extend Annotation`
# replaces rbbt's `extend Entity`-on-Annotation (scout-gear naming).
# No behavior changes.
require 'scout/text/segment'

module Scout
  module Text
    module Relationship
      extend Annotation
      self.annotation :segment
      self.annotation :terms
      self.annotation :type

      def text
        if segment
          segment
        else
          type + ": " + terms * ", "
        end
      end

      def html
        text = <<-EOF
<span class='Relationship'\\
>#{ self.text }</span>
        EOF
        text.chomp
      end
    end
  end
end
