# frozen_string_literal: true

require 'tempfile'
require_relative 'lib/orb_version'

ORGANIZATION = 'teak'.freeze
ORB_NAME = 'sdk-utils'.freeze

def with_packed_orb
  Tempfile.open('orb') do |file|
    `circleci orb pack src > #{file.path}`
    puts "Packed orb to `#{file.path}`"
    yield file.path
  end
end

def registry_version
  info = `circleci orb info #{ORGANIZATION}/#{ORB_NAME}`
  match = info.match(/^Latest: #{ORGANIZATION}\/#{ORB_NAME}@(\S+)/)
  raise "Could not determine the published version of #{ORGANIZATION}/#{ORB_NAME} from `circleci orb info`" unless match

  match[1]
end

def promote(label:, version:, verbose: false)
  sh "circleci orb publish promote #{ORGANIZATION}/#{ORB_NAME}@#{label} #{version}", verbose: verbose
end

desc "Validate the orb and the repo's own CircleCI configs"
task :validate do
  with_packed_orb do |orbfile|
    sh "circleci orb validate #{orbfile}", verbose: false
  end
  Dir['.circleci/*.yml'].sort.each do |config|
    sh "circleci config validate #{config}", verbose: false
  end
end

desc 'Run shellcheck on all scripts'
task :shellcheck do
  # Errors only, minus SC2096 (multi-arg shebangs): fixing the old scripts' findings would
  # change what consumers run.
  sh "shellcheck -S error -s bash -e SC2096 src/scripts/*", verbose: false
  # Full severity for scripts with no old findings; add new ones here.
  sh 'shellcheck', 'src/scripts/push_gemfury.sh', 'test/push_gemfury_test.sh', verbose: false
  # script/worktree links into teak-hq, so it dangles in a standalone clone (CI).
  scripts = Dir['script/*'].reject { |f| File.symlink?(f) }
  sh 'shellcheck', *scripts, verbose: false
end

desc 'Run script tests'
task :script_tests do
  # Through bash, not exec: Linux passes a `#!/bin/bash -eo pipefail` shebang's args as one.
  Dir['test/*_test.sh'].sort.each { |t| sh 'bash', '-eo', 'pipefail', t, verbose: false }
end

desc 'Validate the orb, lint the scripts and run the script and Ruby tests'
task :test => [:validate, :shellcheck, :script_tests, :spec]

task :default => :test

desc 'Run the Ruby unit tests'
task :spec do
  sh 'rspec', verbose: false
end

desc 'Publish the orb to a dev label (rake publish[label]; default alpha)'
task :publish, [:label] do |_t, args|
  args.with_defaults(label: 'alpha')
  with_packed_orb do |orbfile|
    sh "circleci orb publish #{orbfile} #{ORGANIZATION}/#{ORB_NAME}@dev:#{args.label}", verbose: false
  end
end

desc 'Promote a dev label (default alpha) to production, bumping patch/minor/major'
namespace :promote do
  desc 'Print the version a bump will publish'
  task :preflight, [:bump] do |_t, args|
    puts OrbVersion.next_version(registry_version, args.fetch(:bump))
  end

  %w[patch minor major].each do |version|
    desc "Promote dev:<label> (default alpha) to production and bump the #{version} in version"
    task version.to_sym, [:label] do |_t, args|
      args.with_defaults(label: 'alpha')
      promote(label: "dev:#{args.label}", version: version)
    end
  end

  task :default => :patch
end
