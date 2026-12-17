# frozen_string_literal: true

require 'rails_helper'

RSpec.describe SpreeRedirections::Lookup do
  before { SpreeRedirections::Config.extra_hosts = ['shop.example.com'] }

  let!(:redirection) do
    create(:redirection, store_url: 'shop.example.com', old_url: '/old/path?a=1', new_url: '/new', http_status: '301')
  end

  def lookup(**args)
    described_class.new(**args).call
  end

  it 'matches path with query joined by "?"' do
    expect(lookup(path: '/old/path', query: 'a=1', host: 'shop.example.com')).to eq(redirection)
  end

  it 'matches a path that already carries its query string' do
    expect(lookup(path: '/old/path?a=1', host: 'shop.example.com')).to eq(redirection)
  end

  it 'ignores trailing slashes, question marks and whitespace' do
    create(:redirection, store_url: 'shop.example.com', old_url: '/plain', new_url: '/p')
    expect(lookup(path: '/plain/', host: 'shop.example.com').old_url).to eq('/plain')
    expect(lookup(path: '/plain?', host: 'shop.example.com').old_url).to eq('/plain')
  end

  it 'is exact: a different query does not match' do
    expect(lookup(path: '/old/path', query: 'a=2', host: 'shop.example.com')).to be_nil
    expect(lookup(path: '/old/path', host: 'shop.example.com')).to be_nil
  end

  it 'matches the www twin of the host' do
    expect(lookup(path: '/old/path?a=1', host: 'www.shop.example.com')).to eq(redirection)
  end

  it 'prefers the exact host over its twin' do
    twin = create(:redirection, store_url: 'www.shop.example.com', old_url: '/old/path?a=1', new_url: '/twin')
    SpreeRedirections::Config.extra_hosts = ['shop.example.com', 'www.shop.example.com']
    expect(lookup(path: '/old/path?a=1', host: 'www.shop.example.com')).to eq(twin)
  end

  it 'does not match another host' do
    expect(lookup(path: '/old/path?a=1', host: 'other.example.com')).to be_nil
  end

  it 'searches every known host when no host is given' do
    expect(lookup(path: '/old/path?a=1')).to eq(redirection)
  end

  it 'ignores archived redirections' do
    redirection.destroy(current_user: 'x')
    expect(lookup(path: '/old/path?a=1', host: 'shop.example.com')).to be_nil
  end

  it 'returns nil for the root path' do
    expect(lookup(path: '/', host: 'shop.example.com')).to be_nil
  end
end
