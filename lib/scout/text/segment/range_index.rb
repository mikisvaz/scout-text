# Ported from rbbt-text 1.6.0: lib/rbbt/segment/range_index.rb (plan D2 row 6,
# port-with-fixes).
#
# Fix applied (plan B12): rbbt's `Persist.persist("Segment_index", :fwt, ...)` relies
# on an `:fwt` engine that scout-gear's Persist does not provide (probe: the adapter
# require chain raises `sensiblewrite` NoMethodError). Adapted to call FixWidthTable
# directly, preserving the two upstream behaviors:
#   - memory mode (`persist_file == :memory`): build a fresh in-memory table each
#     call (upstream: `:persist => false` never touches the file cache);
#   - file mode: reuse an existing table (`FixWidthTable.get` + CONNECTIONS cache)
#     or rebuild it — equivalent to upstream's persist-hit/miss split.
# `add_range` confirmed present in scout-gear FixWidthTable (persist/tsv/adapter/
# fix_width_table.rb); `FixWidthTable.get :memory, ...` sentinel honored verbatim.
#
# ScoutCoder: `fwt.write?` distinguishes create mode from reopened read mode; only
# the create path feeds add_range (add on a read-mode table would corrupt it).
require 'scout/text/segment'

module Scout
module Text

module Segment::RangeIndex
  attr_accessor :corpus

  def [](*args)
    res = super(*args)
    SegID.setup(res, :corpus => corpus)
  end

  def self.index(segments, corpus = nil, persist_file = :memory)
    segments = segments.values.flatten if Hash === segments

    value_size = 0
    index_data = segments.collect{|segment|
      next if segment.offset.nil?
      range = segment.range
      value_size = [segment.segid.length, value_size].max
      [segment.segid, [range.begin, range.end]]
    }.compact

    update = (persist_file == :memory) || (! File.exist?(persist_file))
    fwt = FixWidthTable.get persist_file, value_size, update

    if fwt.write?
      fwt.add_range index_data
      fwt.read if persist_file != :memory
    end

    fwt.extend Segment::RangeIndex
    fwt.corpus = corpus
    fwt
  end

end

end
end
