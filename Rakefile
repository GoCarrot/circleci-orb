# frozen_string_literal: true

require 'tempfile'

ORGANIZATION = 'teak'.freeze
ORB_NAME = 'sdk-utils'.freeze

def with_packed_orb
  Tempfile.open('orb') do |file|
    `circleci orb pack src > #{file.path}`
    puts "Packed orb to `#{file.path}`"
    yield file.path
  end
end

def promote(label:, version:, verbose: false)
  sh "circleci orb publish promote #{ORGANIZATION}/#{ORB_NAME}@#{label} #{version}", verbose: verbose
end

desc 'Validate the orb'
task :validate do
  with_packed_orb do |orbfile|
    sh "circleci orb validate #{orbfile}", verbose: false
  end
end

desc 'Run shellcheck on all scripts'
task :shellcheck do
  # Errors only, minus SC2096 (multi-arg shebangs): fixing the old scripts' findings would
  # change what consumers run.
  sh "shellcheck -S error -s bash -e SC2096 src/scripts/*", verbose: false
end

desc 'Run script tests'
task :script_tests do
  # Through bash, not exec: Linux passes a `#!/bin/bash -eo pipefail` shebang's args as one.
  Dir['test/*_test.sh'].sort.each { |t| sh 'bash', '-eo', 'pipefail', t, verbose: false }
end

desc 'Validate the orb, lint the scripts and run the script tests'
task :test => [:validate, :shellcheck, :script_tests]

task :default => :test

desc 'Publish the orb to the dev:alpha tag'
task :publish do
  with_packed_orb do |orbfile|
    sh "circleci orb publish #{orbfile} #{ORGANIZATION}/#{ORB_NAME}@dev:alpha", verbose: false
  end
end

desc 'Promote the version at dev:alpha to production and bump the patch release'
namespace :promote do
  %w[patch minor major].each do |version|
    desc "Promote dev:alpha to production and bump the #{version} in version"
    task version.to_sym do
      promote(label: 'dev:alpha', version: version)
    end
  end

  task :default => :patch
end
