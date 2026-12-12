# frozen_string_literal: true

require 'open3'
require 'tmpdir'
require 'fileutils'

# Runs script/ci-promote with a fake `rake` on PATH that records its arguments and answers
# the preflight with the version a bump would publish now.
RSpec.describe 'script/ci-promote' do
  script = File.expand_path('../script/ci-promote', __dir__)
  sha = 'abc123def456'

  def run_promote(script, args, sha, next_version: '1.0.4')
    Dir.mktmpdir('ci-promote') do |dir|
      bin = File.join(dir, 'bin')
      FileUtils.mkdir_p(bin)
      File.write(File.join(bin, 'rake'), <<~SH)
        #!/bin/sh
        echo "$@" >> "#{dir}/rake.log"
        case "$*" in *promote:preflight*) echo #{next_version} ;; esac
      SH
      FileUtils.chmod(0o755, File.join(bin, 'rake'))

      env = { 'PATH' => "#{bin}:#{ENV.fetch('PATH')}", 'CIRCLE_SHA1' => sha }
      out, status = Open3.capture2e(env, script, *args)
      log = File.join(dir, 'rake.log')
      [out, status, File.exist?(log) ? File.read(log).lines.map(&:chomp) : []]
    end
  end

  %w[patch minor major].each do |bump|
    it "#{bump} checks the version, then runs rake promote:#{bump}[<sha>]" do
      out, status, calls = run_promote(script, [bump, '1.0.4'], sha)
      expect(status).to be_success, out
      expect(calls).to eq(["--silent promote:preflight[#{bump}]", "promote:#{bump}[abc123def456]"])
    end
  end

  it 'promotes nothing when another release has shipped since the version was announced' do
    out, status, calls = run_promote(script, ['patch', '1.0.4'], sha, next_version: '1.0.5')
    expect(status).not_to be_success
    expect(calls).to eq(['--silent promote:preflight[patch]'])
    expect(out).to include('1.0.4').and include('1.0.5').and include('nothing promoted')
  end

  it 'refuses a missing version, promoting nothing' do
    out, status, calls = run_promote(script, ['patch'], sha)
    expect(status).not_to be_success
    expect(calls).to be_empty
    expect(out).to include('usage')
  end

  ['', '0.2.0', 'patch; echo hi'].each do |bad|
    it "refuses #{bad.inspect} as a bump, promoting nothing" do
      out, status, calls = run_promote(script, bad.empty? ? [] : [bad, '1.0.4'], sha)
      expect(status).not_to be_success
      expect(calls).to be_empty
      expect(out).to include('usage')
    end
  end

  it 'fails rather than promoting dev:alpha when CIRCLE_SHA1 is unset' do
    out, status, calls = run_promote(script, ['patch', '1.0.4'], '')
    expect(status).not_to be_success
    expect(calls).to be_empty
    expect(out).to include('CIRCLE_SHA1')
  end
end
