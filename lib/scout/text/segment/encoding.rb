# Ported from rbbt-text 1.6.0: lib/rbbt/segment/encoding.rb (plan D2 row 10, action: port).
#
# Changes vs upstream: namespacing + requires routed to scout only.
require 'scout/text/segment'

module Scout
module Text

module Segment
  def self.bad_chars(text)
    segments = []
    text.chars.each_with_index do |c,i|
      if ! c.ascii_only?
        segments << Segment.setup(c, :offset => i)
      end
    end
    segments
  end

  def self.ascii(text, replace = nil, &block)
    bad = bad_chars(text)
    replace = "?" if replace.nil?
    Transformed.with_transform(text, bad, replace, &block)
  end
end

end
end
