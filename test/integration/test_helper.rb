# Integration layer helper (research/porting-plan.md D7).
# ENV['TAGS'] defaults to 'all' so integration runs execute everything the
# environment can satisfy; gate individual tests with `requires`.
ENV['TAGS'] = 'all' if ENV['TAGS'].nil? || ENV['TAGS'].strip.empty?
require_relative '../test_helper'
