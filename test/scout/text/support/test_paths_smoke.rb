# Unit smoke tests for the W0 scaffolding (vendored Paths/dijkstra + resource).
require File.expand_path('../test_helper', File.dirname(File.dirname(File.dirname(__FILE__))))

class TestPathsSmoke < Test::Unit::TestCase
  def test_resource_pkgdir
    assert_equal 'scout-text', Scout::Text.pkgdir
  end

  def test_share_greek_asset_resolves
    f = Scout::Text.share.text['greek.tsv'].find
    assert File.exist?(f), "missing #{f}"
  end

  def test_dijkstra_finds_shortest_path
    graph = { 'a' => ['b', 'c'], 'b' => ['c'], 'c' => [] }
    assert_equal ['c', 'a'], Scout::Text::Paths.dijkstra(graph, 'a', 'c')
  end

  # NOTE: dijkstra without an end_node is broken upstream (scout-ai 1.2.6 and
  # rbbt-dm alike): `end_node.include?(v)` at line 62 hits nil. spaCy.rb only
  # calls `Paths.dijkstra(graph, source_id, [target_id])` (with a target), so
  # we do not exercise the no-target branch — vendored verbatim per plan D3b.

  def test_dijkstra_unreachable_returns_nil
    graph = { 'a' => ['b'], 'b' => [] }
    assert_nil Scout::Text::Paths.dijkstra(graph, 'a', 'zz')
  end
end
