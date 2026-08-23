# Base test helper for all layers (research/porting-plan.md D7).
#
# ScoutCoder: scout-essentials Persist has CONNECTIONS (persist.rb:31) but no
# class-level `cachedir=` writer — cache redirection is done by using repo-local
# Path objects at the Persist call sites (plan B1 prescription already routes
# nlp to Scout::Text.tmp.nlp). Teardown therefore only closes connections.
require 'test/unit'
require 'scout-text'

# Repo-local persistence for tests
require_relative 'scout_text/tags'

class Test::Unit::TestCase
  include ScoutText::TagGates

  def teardown
    if defined?(Persist::CONNECTIONS)
      Persist::CONNECTIONS.values.compact.each do |conn|
        conn.close if conn.respond_to?(:close)
      end
    end
  end
end
