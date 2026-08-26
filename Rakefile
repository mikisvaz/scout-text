# encoding: utf-8

require 'rubygems'
require 'rake'
require 'juwelier'

Juwelier::Tasks.new do |gem|
  # gem is a Gem::Specification... see http://guides.rubygems.org/specification-reference/ for additional settings
  gem.name = 'scout-text'
  gem.homepage = 'http://github.com/mvazque2/scout-text'
  gem.license = 'MIT'
  gem.summary = %q{Text mining functionality for the Scout ecosystem (port of rbbt-text)}
  gem.description = %q{Segmentation, documents, corpora, named entity recognition, NLP and bag-of-words utilities ported from rbbt-text onto scout-essentials/scout-gear. Legacy Java-bridge tools are quarantined, not shipped.}
  gem.email = 'miguel.vazquez@ddm-bold.com'
  gem.authors = ['Miguel Vazquez']

  # Files: shipped lib code + share data assets ONLY.
  # quarantine/ and research/ are excluded by construction (whitelist).
  # lib/scout-text.rb is matched by Dir['lib/**/*.rb'].
  gem.files = Dir['lib/**/*.rb'] + Dir['share/**/*'] +
              ['VERSION', 'README.markdown', 'LICENSE']

  # Runtime foundation: scout-essentials + scout-gear (NEVER rbbt-util).
  # Optional at runtime (rescue LoadError), NOT listed: scout-rig (python
  # bridge for spacy), rbbt-sources (entrez/pubmed adapters) — plan D3c/D4.
  gem.add_runtime_dependency 'scout-essentials'
  gem.add_runtime_dependency 'scout-gear'
  gem.add_runtime_dependency 'tokyocabinet'
  gem.add_runtime_dependency 'stemmer'
  gem.add_runtime_dependency 'rest-client'

  gem.add_development_dependency 'shoulda', '>= 0'
  gem.add_development_dependency 'rdoc'
  gem.add_development_dependency 'bundler'
  gem.add_development_dependency 'juwelier'
  gem.add_development_dependency 'simplecov'
end
Juwelier::RubygemsDotOrgTasks.new

# --- Layered test tasks (research/porting-plan.md D7) -------------------------
# test             -> unit layer only, TAGS empty (tagged tests auto-omit)
# test:integration -> integration layer, ENV['TAGS'] defaults to 'all'
# test:system      -> system layer
# test:all         -> chains the three layers
# default          -> test

def run_test_layer(dir)
  files = Dir["test/#{dir}/**/test_*.rb"].reject { |f| File.basename(f) == 'test_helper.rb' }
  if files.empty?
    puts "no test files under test/#{dir} (skipping layer)"
    return
  end
  # NOTE: `ruby f1 f2` runs only the last file's suite under test-unit; require them
  # through -e instead so every file in the layer is collected.
  requires = files.collect { |f| "require './#{f}'" }.join('; ')
  sh "ruby -Ilib -Itest -e \"#{requires}\""
end

namespace :test do
  desc 'Run unit layer tests (TAGS empty -> tagged tests omit)'
  task :unit do
    run_test_layer('scout')
  end

  desc 'Run integration layer tests (ENV TAGS defaults to all)'
  task :integration do
    ENV['TAGS'] = 'all' if ENV['TAGS'].nil? || ENV['TAGS'].strip.empty?
    run_test_layer('integration')
  end

  desc 'Run system layer tests'
  task :system do
    run_test_layer('system')
  end

  desc 'Chain unit + integration + system layers'
  task :all => [:unit, :integration, :system]
end

desc 'Run unit tests (shorthand for test:unit)'
task :test => :'test:unit'

task :default => :test

require 'rdoc/task'
Rake::RDocTask.new do |rdoc|
  version = File.exist?('VERSION') ? File.read('VERSION').strip : ''
  rdoc.rdoc_dir = 'rdoc'
  rdoc.title = "scout-text #{version}"
  rdoc.rdoc_files.include('README*')
  rdoc.rdoc_files.include('doc/**/*.md')
  rdoc.rdoc_files.include('lib/**/*.rb')
end
