# frozen_string_literal: true

require_relative '../lib/orb_version'

RSpec.describe OrbVersion do
  describe '.next_version' do
    it 'bumps each segment and zeroes the ones below it' do
      expect(described_class.next_version('1.0.3', 'patch')).to eq('1.0.4')
      expect(described_class.next_version('1.0.3', 'minor')).to eq('1.1.0')
      expect(described_class.next_version('1.0.3', 'major')).to eq('2.0.0')
    end

    it 'raises on a bump the orb CLI does not offer' do
      expect { described_class.next_version('1.0.3', 'mega') }.to raise_error(ArgumentError, /mega/)
    end
  end
end
