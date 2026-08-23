# Ported from rbbt-text 1.6.0: lib/rbbt/segment/named_entity.rb (plan D2 row 3, action: port).
#
# Changes vs upstream: none besides namespacing (module wrapped in Scout::Text) and
# requires routed to scout. `annotation_values` fallback kept — scout-essentials
# exposes `annotation_hash` but Entity#annotation_values is absent, so the
# `annotation_values[:entity_type] || annotation_values[:type]` fallback is preserved
# via the `annotation_hash` method (same keys, verified W1 probe).
#
# ScoutCoder: Entity.formats is a FormatIndex with [] lookup; `Entity.format`
# (singular, reader) does NOT exist in scout-gear, so the `Entity.format[entity]` arm
# returns nil there — `entity` degrades to the raw code when no format is registered
# (documented upstream behavior, plan row 3 note).
require 'scout/text/segment'
require 'scout/text/segment/annotation'

module Scout
module Text

module NamedEntity
  extend Entity
  include Segment
  include SegmentAnnotation

  self.annotation :entity_type, :code, :score

  def entity_type
    annotation_hash[:entity_type] || annotation_hash[:type]
  end

  def report
    <<-EOF
String: #{ self }
Offset: #{ offset.inspect }
Type: #{entity_type.inspect}
Code: #{code.inspect}
Score: #{score.inspect}
    EOF
  end

  def html
    title = code.nil? ? entity_type : [entity_type, code].compact * " - "

    text = <<-EOF
<span class='Entity'\
#{entity_type.nil? ? "" : " attr-entity-type='#{Array === entity_type ? entity_type * " " : entity_type}'"}\
#{code.nil?  ? "" : " attr-entity-code='#{Array === code ? code * " " : code}'"}\
#{score.nil? ? "" : " attr-entity-score='#{Array === score ? score * " " : score}'"}\
#{segid.nil? ? "" : " attr-segid='#{segid}'"}\
#{title.nil? ? "" : " title='#{Array === title ? title * " " : title}'"}\
>#{ self }</span>
    EOF
    text.chomp
  end

  def entity(params = nil)
    code = self.code || self.dup
    format, entity = code.split(":")
    entity, format = format, nil if entity.nil?

    if defined?(Entity) && Entity.formats.include?(entity_type) or Entity.formats.include?(format)
      params ||= {}
      params[:format] = format if format and params[:format].nil?
      mod = (Entity.formats[entity_type] || Entity.format[entity])
      mod.setup(entity, params) if mod.respond_to?(:setup)
    end

    entity
  end

end

end
end
