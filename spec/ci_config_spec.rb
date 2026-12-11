# frozen_string_literal: true

require 'json'
require 'yaml'

# The CI configs can't be run locally, and `circleci config validate` can't see
# these cross-file invariants.
RSpec.describe '.circleci configs' do
  root = File.expand_path('..', __dir__)
  config = YAML.safe_load_file(File.join(root, '.circleci/config.yml'))
  promote = YAML.safe_load_file(File.join(root, '.circleci/promote.yml'))

  def pin(cfg)
    cfg.dig('commands', 'install-cli', 'steps', 0, 'circleci-cli/install', 'version')
  end

  it 'pins the same circleci CLI in both files' do
    expect(pin(config)).to match(/\Av\d/)
    expect(pin(promote)).to eq(pin(config))
  end

  it 'runs publish and gate, the only jobs that get the CircleCI context, on master only' do
    jobs = config.dig('workflows', 'ci', 'jobs').to_h { |j| j.is_a?(Hash) ? j.first : [j, {}] }

    with_context = jobs.select { |_name, opts| opts['context'] == 'CircleCI' }.keys
    expect(with_context).to match_array(%w[publish gate])
    with_context.each do |name|
      expect(jobs[name].dig('filters', 'branches', 'only')).to eq('master'), "#{name} must be master-only"
    end
  end

  it 'runs notify alongside the hold: it requires nothing and nothing requires it' do
    jobs = promote.dig('workflows', 'promote', 'jobs').to_h { |j| j.first }

    expect(jobs['notify']).not_to have_key('requires')
    expect(jobs['hold']).not_to have_key('requires')
    expect(jobs.values.flat_map { |j| j['requires'] || [] }).not_to include('notify')
  end

  it 'declares exactly the parameters script/ci-promote-gate writes' do
    expect(promote['parameters'].keys).to match_array(%w[bump orb-version])
  end
end
