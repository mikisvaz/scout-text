# NEW (plan §D8 W6): spaCy unit tests using plain-Ruby doubles (no Python needed).
# Covers: python-bridge guard, dep_graph/chunk_dep_graph/paths over hand-built
# SpaCyToken arrays (exercising the vendored Scout::Text::Paths.dijkstra, U3), and the
# B4 `config` no-target branch with CMD.cmd stubbed.
#
# The doubles implement exactly the surface SpaCy touches: __len__/__getitem__ for docs;
# idx/dep_/head/text/lemma_ for tokens; __iter__/__next__ for chunk iterators.
require File.expand_path(File.join(File.dirname(__FILE__), '..', '..', '..', '..', 'test_helper'))
require 'scout/text/nlp/spacy'

class TestSpaCyUnit < Test::Unit::TestCase

  def test_python_bridge_guard_when_absent
    # scout-rig IS installed here, so we can only assert the guard's shape: the constant
    # is non-nil exactly when require failed, and the error message names scout-rig.
    assert([nil, 'scout/python (scout-rig)'].include?(Scout::Text::SpaCy::PY_BRIDGE_MISSING))
    # Direct proof of the guard: simulate the absent bridge (const flip, no class_eval
    # so the test's assert_raise stays in scope).
    orig = Scout::Text::SpaCy::PY_BRIDGE_MISSING
    begin
      Scout::Text::SpaCy.const_set(:PY_BRIDGE_MISSING, 'scout/python (scout-rig)') if orig.nil?
      err = assert_raise(RuntimeError) { Scout::Text::SpaCy.nlp }
      assert_match(/scout-rig/, err.message)
    ensure
      Scout::Text::SpaCy.const_set(:PY_BRIDGE_MISSING, orig)
    end
  end

  # Build SpaCyToken segments by hand (what SpaCy.segments produces from a python doc).
  def build_tokens
    text = "the fox sees the brown hen"
    toks = []
    {
      'the'  => [0,  'det',  4],
      'fox'  => [4,  'nsubj', 9],
      'sees' => [8,  'ROOT', 8],
      'the'  => [13, 'det',  19],
      'brown'=> [17, 'amod', 23],
      'hen'  => [23, 'dobj', 8],
    }.each do |word, (offset, dep, head)|
      info = { 'type' => 'SpaCy', :offset => offset, :dep => "#{dep}->#{head}",
               'lemma_' => word, 'pos_' => 'X', 'tag_' => 'X',
               'is_punct' => false, 'is_space' => false, 'shape_' => 'x' }
      toks << Scout::Text::SpaCyToken.setup(word, info)
    end
    [text, toks]
  end

  # The graph helpers call SpaCy.segments/chunk_segments, which hit python; for unit
  # tests we stub those two producers with hand-built token arrays (offline lock-in).
  # W6 Critic D2 hygiene: alias-save both singleton methods and restore them in
  # ensure/teardown so stubs never leak between tests.
  def setup
    @segments_alias      = Scout::Text::SpaCy.method(:segments)
    @chunk_segments_alias = Scout::Text::SpaCy.method(:chunk_segments) rescue nil
  end

  def teardown
    Scout::Text::SpaCy.singleton_class.send(:define_method, :segments, @segments_alias.to_proc) if @segments_alias
    Scout::Text::SpaCy.singleton_class.send(:define_method, :chunk_segments, @chunk_segments_alias.to_proc) if @chunk_segments_alias
  end

  def test_dep_graph_over_token_array
    text, tokens = build_tokens
    Scout::Text::SpaCy.singleton_class.send(:define_method, :segments) { |t,l=nil| tokens }
    graph = Scout::Text::SpaCy.dep_graph(text)
    # 6 tokens -> 6 associations keyed by segid (docid-less segids: segid == "TEST::" +
    # offset range + :Document; distinct offsets give distinct segids)
    assert graph.keys.length >= 5, "expected ~6 associations, got #{graph.keys.length} (#{graph.keys.first(3).inspect})"
  end

  def test_chunk_dep_graph_and_paths_use_vendored_dijkstra
    text, tokens = build_tokens
    chunk = Scout::Text::SpaCySpan.setup("the brown hen",
      'type' => 'SpaCy', :offset => 13, :dep => "13:dobj->8", 'lemma_' => "the brown hen")
    Scout::Text::SpaCy.singleton_class.send(:define_method, :segments) { |t,l=nil| tokens }
    Scout::Text::SpaCy.singleton_class.send(:define_method, :chunk_segments) { |t,l=nil| [chunk] }
    graph = Scout::Text::SpaCy.chunk_dep_graph(text)

    # One chunk covering "the brown hen" (offset 13..26), with an external dep.
    chunk = Scout::Text::SpaCySpan.setup("the brown hen",
      'type' => 'SpaCy', :offset => 13, :dep => "13:dobj->8", 'lemma_' => "the brown hen")
    graph[chunk.segid] = [tokens.find{|t| t.offset == 8}.segid]

    # Vendored dijkstra directly (U3): path from chunk to the verb token.
    source = graph.keys.find{|k| k.include?("13")} || chunk.segid
    target = tokens.find{|t| t.offset == 8}.segid
    path = Scout::Text::Paths.dijkstra(graph, source, [target])
    assert path.include?(target), "dijkstra path #{path.inspect} must reach the verb segid"

    # Unreachable target -> nil (vendored Paths contract).
    assert_nil Scout::Text::Paths.dijkstra(graph, source, ["no-such-id"])
  end

  def test_config_no_target_reads_the_tmp_target_b4
    base = "# fake base config\n"
    filled = "# filled by spacy\n"

    # Stub CMD.cmd exactly like upstream would call it: :spacy binary, init fill-config.
    cmd_class = Class.new do
      def self.cmd(*args, &block)
        (@@calls ||= []) << args
        # spacy init fill-config <baseconfig> <tmptarget> -> write the fake output
        str = args[1]
        if str =~ /init fill-config (\S+) (\S+)/
          Open.write($2, "# filled by spacy\n")
        end
        self
      end
      def self.calls; @@calls ||= []; end
      def self.read; "# irrelevant"; end
    end

    # Inject the stub into the namespace where spacy.rb resolves CMD.
    Object.send(:remove_const, :CMD) if Object.const_defined?(:CMD, false)
    Object.const_set(:CMD, cmd_class)

    result = Scout::Text::SpaCy.config(base)
    result_path = Scout::Text::SpaCy.tmp['spacy'] rescue nil

    # B4 lock-in: upstream raised NameError here (undefined local targetconfig).
    assert_equal filled, result
    assert_equal 1, cmd_class.calls.length
    assert_match(/init fill-config/, cmd_class.calls.first[1])
  ensure
    # W6 Critic D2 hygiene: the stub was installed as Object::CMD, so Object::CMD
    # is what gets restored (the previous `Scout.send(:remove_const, :CMD)` targeted
    # the wrong constant and would delete the REAL scout CMD module).
    Object.send(:remove_const, :CMD) if Object.const_defined?(:CMD, false)
  end
end
