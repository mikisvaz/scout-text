# Ported from rbbt-text 1.6.0: lib/rbbt/document/annotation.rb (plan D2 row 13,
# port-with-fixes).
#
# Fix vs upstream (plan B13): the upstream TEST HELPER's at_exit teardown
# referenced `Corpus::DocumentRepo::TC_CONNECTIONS`, a constant that NEVER
# EXISTED in rbbt-text (verified against research/raw) — a latent NameError at
# interpreter exit. The fix therefore does NOT belong in this lib file (there is
# nothing to fix here): test/test_helper.rb closes scout's real
# `Persist::CONNECTIONS` (scout-essentials persist.rb:31), guarded with
# `defined?`. This file is a plain port; only the B13 verification note below
# applies.
#
# ScoutCoder: `property :x`, `property :x => :multiple` and `DocID.property` /
# `SegID.property` / `Segment.property` all verified working on scout-gear Entity in
# W1 probes (see research/w1-execution.md §2). No API adaptation was needed for
# :both/:multiple beyond keeping the upstream bodies.
require 'scout/text/segment'
require 'scout/text/segment/annotation'

module Scout
module Text

module Document
  def self.define(type, &block)
    send :property, type do |*args,**kwargs|
      segments = self.instance_exec *args, **kwargs, &block

      Segment.align(self, segments) unless segments.empty? ||
          (Segment === segments && segments.offset) ||
          (Array === segments && Segment === segments.first && segments.first.offset)

      segments.each do |segment|
        SegmentAnnotation.setup(segment, :type => type.to_s) unless SegmentAnnotation === segment && segment.type
      end

      docid = self.docid
      segments.each{|s| s.docid = docid }

      segments
    end

    DocID.property type do
      self.document.send(type)
    end

    SegID.property type do
      self.overlaps(self.docid.send(type))
    end

    Segment.property type do
      self.overlaps(self.docid.send(type))
    end

    seg_type = "segids_for_" + type.to_s

    send :property, seg_type do
      SegID.setup(self.send(type).collect{|s| s.segid })
    end

    DocID.property seg_type do
      self.document.send(seg_type)
    end

    SegID.property seg_type do
      self.overlaps(self.docid.send(seg_type))
    end

    Segment.property seg_type do
      self.overlaps(self.docid.send(seg_type))
    end
  end

  def self.define_multiple(type, &block)
    send :property, type => :multiple do |list|
      list = self if Array === self
      doc_segments = self.instance_exec list, &block

      doc_segments = doc_segments.chunked_values_at(list) if Hash === doc_segments

      doc_segments.each_with_index do |segments,i|
        next if segments.nil?
        document = list[i]
        Segment.align(document, segments) unless segments.nil? ||
          segments.empty? ||
          (Segment === segments && segments.offset) ||
          (Array === segments && Segment === segments.first && segments.first.offset)

        segments.each do |segment|
          SegmentAnnotation.setup(segment, :type => type.to_s) unless SegmentAnnotation === segment && segment.type
        end

        docid = document.docid

        segments.each{|s| s.docid = docid }

        segments
      end
    end

    DocID.property type do
      self.document.send(type)
    end

    SegID.property type do
      self.overlaps(self.docid.send(type))
    end

    Segment.property type do
      self.overlaps(self.docid.send(type))
    end

    seg_type = "segids_for_" + type.to_s

    send :property, seg_type do
      SegID.setup(self.send(type).collect{|s| s.segid })
    end

    DocID.property seg_type do
      self.document.send(seg_type)
    end

    SegID.property seg_type do
      self.overlaps(self.docid.send(seg_type))
    end

    Segment.property seg_type do
      self.overlaps(self.docid.send(seg_type))
    end
  end
end

end
end
