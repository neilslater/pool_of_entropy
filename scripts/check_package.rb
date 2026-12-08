# frozen_string_literal: true

require 'bundler'
require 'open3'
require 'rbconfig'
require 'rubygems/package'
require 'tmpdir'

# Build and load the artifact without inheriting the checkout's Bundler/load paths.
def smoke_code
  <<~'CHECK'
    expected = Dir[File.join(ARGV.fetch(0), '**/*.rb')].sort
    loaded = $LOADED_FEATURES.select { |path| path.match?(%r{/pool_of_entropy(?:/|\.rb)}) }.sort
    abort 'Packaged runtime was not loaded exclusively from the extracted gem' unless loaded == expected
    abort 'Packaged generator smoke test failed' unless PoolOfEntropy.new(blank: true).rand(20) == 17
  CHECK
end

def verify_load(directory)
  library = File.realpath(File.join(directory, 'lib'))
  Bundler.with_unbundled_env do
    output, status = Open3.capture2e({ 'RUBYOPT' => nil, 'RUBYLIB' => nil }, RbConfig.ruby,
                                     '-I', library, '-rpool_of_entropy', '-e', smoke_code, library, chdir: directory)
    abort output unless status.success?
  end
end

_, tracked = Open3.capture2e('git', 'ls-files', '--error-unmatch', 'Gemfile.lock')
abort 'Gemfile.lock must remain tracked' unless tracked.success?

Dir.mktmpdir('pool-of-entropy-package-') do |directory|
  artifact = File.join(directory, 'pool_of_entropy.gem')
  output, status = Open3.capture2e(RbConfig.ruby, '-S', 'gem', 'build', 'pool_of_entropy.gemspec', '--output', artifact)
  abort output unless status.success?
  package = Gem::Package.new(artifact)
  required = %w[lib/pool_of_entropy.rb lib/pool_of_entropy/core_prng.rb lib/pool_of_entropy/version.rb]
  abort 'Packaged runtime files are missing' unless (required - package.contents).empty?
  forbidden = %r{
    (?:\A|/)(?:Gemfile\.lock|AGENTS\.md|SKILL\.md|\.agents|\.codex|\.bundle|\.config|\.yardoc|_yardoc
    |InstalledFiles|coverage|doc|pkg|rdoc|tmp|\.DS_Store)(?:/|\z)
    |\Adocs/agent/|\Aspec/reports/|\Atest/version_tmp/|\Alib/bundler/man/|\.(?:gem|rbc)\z
  }x
  unwanted = package.contents.any? { |path| path.match?(forbidden) }
  abort 'Package includes local guidance or generated artifacts' if unwanted

  extracted = File.join(directory, 'extracted')
  package.extract_files(extracted)
  verify_load(extracted)
end
puts 'Package contents and isolated runtime load verified'
