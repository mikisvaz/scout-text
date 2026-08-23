# Ported from rbbt-text 1.6.0: lib/rbbt/segment/segmented.rb (plan D2 row 8, action: port).
#
# Changes vs upstream: namespacing + `extend Annotation` (scout-gear exposes the
# Annotation module; rbbt's `rbbt/annotations` maps onto it, verified W1 probe:
# `extend Annotation` + `self.annotation :segments` + setup works).
require 'scout/text/segment'

module Scout
module Text

module Segmented
  extend Annotation
  self.annotation :segments

  def split_segments(skip_segments = false)
    Segment.split(self, @segments, skip_segments)
  end
end

end
end
