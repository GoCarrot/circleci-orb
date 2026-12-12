# frozen_string_literal: true

require 'yaml'

# The script test sets TAG_PREFIX itself, so it can't see the command dropping the parameter.
RSpec.describe 'tag-promote command' do
  command = YAML.safe_load_file(File.expand_path('../src/commands/tag-promote.yaml', __dir__))
  env = command['steps'].filter_map { |step| step['run'] }.first['environment']

  it 'leaves tags unprefixed unless asked' do
    expect(command.dig('parameters', 'tag_prefix', 'default')).to eq('')
  end

  it 'passes tag_prefix to the script' do
    expect(env['TAG_PREFIX']).to eq('<< parameters.tag_prefix >>')
  end
end
