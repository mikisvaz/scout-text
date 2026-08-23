# Ported from rbbt-text 1.6.0: lib/rbbt/segment/annotation.rb (plan D2 row 2).
#
# Change vs upstream: `Misc.obj2digest(self.info)` -> `Misc.digest(...)`.
# rbbt-util's `Misc.obj2digest` no longer exists there and never existed in scout;
# `Misc.digest` handles Hash input (verified: digest({a:1}) works, W1 probe B).
#
# ScoutCoder: scout-essentials `Annotation` exposes `annotation_info` (not `info`);
# `Misc.digest` is in scout-essentials Misc (digest_file/digest/digest_str).
require 'scout/text/segment'

module Scout
module Text

module AnnotID
  extend Entity
  include SegID
  self.annotation :corpus

  def _parts
    @parts ||= self.split(":")
  end

  def segid
    @segid ||= _parts[0..4] * ":"
  end

  def type
    @type ||= _parts[5]
  end

  property :annotation do
    segment = SegID.setup(segid, :corpus => corpus).segment

    SegmentAnnotation.setup(segment, :type => type)
  end

  property :annotid do
    self
  end

end

module SegmentAnnotation
  extend Entity
  include Segment
  self.annotation :type

  property :segid do |corpus=nil|
    case self
    when SegID
      self.corpus = corpus if corpus
      self
    when Segment
      SegID.setup([docid, range] * ":", corpus: corpus)
    else
      raise "Unknown object: #{self}"
    end
  end

  property :annotid do |corpus=nil|
    AnnotID.setup([segid, type, Misc.digest(self.annotation_info)] * ":", :corpus => corpus)
  end

  alias id annotid

  property :annotation do
    self
  end
end

end
end
