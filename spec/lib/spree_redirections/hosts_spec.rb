# frozen_string_literal: true

require 'rails_helper'

RSpec.describe SpreeRedirections::Hosts do
  describe '.normalize' do
    it 'strips scheme, port, path and case' do
      expect(described_class.normalize('HTTPS://www.Verona.pl:443/x')).to eq('www.verona.pl')
    end

    it 'returns an empty string for nil' do
      expect(described_class.normalize(nil)).to eq('')
    end
  end

  describe '.variants' do
    it 'pairs a host with its www twin' do
      expect(described_class.variants('verona.pl')).to eq(%w[verona.pl www.verona.pl])
      expect(described_class.variants('www.verona.pl')).to eq(%w[www.verona.pl verona.pl])
    end
  end

  describe '.known?' do
    let(:store) { Spree::Store.default }

    it 'accepts the store url and its www twin' do
      host = described_class.normalize(store.url)
      expect(described_class.known?(host)).to be(true)
      expect(described_class.known?("www.#{host}")).to be(true)
    end

    it 'accepts configured extra hosts' do
      SpreeRedirections::Config.extra_hosts = ['legacy.example.org']
      expect(described_class.known?('legacy.example.org')).to be(true)
    end

    it 'rejects unknown hosts' do
      expect(described_class.known?('nope.example.org')).to be(false)
    end
  end
end
