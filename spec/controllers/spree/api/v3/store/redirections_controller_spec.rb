# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Spree::Api::V3::Store::RedirectionsController, type: :controller do
  render_views
  routes { Spree::Core::Engine.routes }

  include_context 'API v3 Store'

  before do
    SpreeRedirections::Config.extra_hosts = ['shop.example.com']
    request.headers.merge!(api_key_headers)
  end

  let!(:redirection) do
    create(:redirection, store_url: 'shop.example.com', old_url: '/old?x=1', new_url: '/new', http_status: '302',
                         created_by: 'Someone')
  end

  describe 'GET #resolve' do
    it 'returns the target and status for a known old URL' do
      get :resolve, params: { path: '/old', query: 'x=1', host: 'shop.example.com' }, as: :json

      expect(response).to have_http_status(:ok)
      expect(json_response).to include('old_url' => '/old?x=1', 'new_url' => '/new', 'http_status' => 302,
                                       'external_redirection' => false, 'store_url' => 'shop.example.com')
    end

    it 'does not leak audit columns' do
      get :resolve, params: { path: '/old?x=1', host: 'shop.example.com' }, as: :json

      expect(json_response.keys).not_to include('created_by', 'deleted_by', 'deleted_at')
    end

    it 'returns 404 when nothing matches' do
      get :resolve, params: { path: '/nothing', host: 'shop.example.com' }, as: :json

      expect(response).to have_http_status(:not_found)
    end

    it 'requires the publishable key' do
      request.headers['x-spree-api-key'] = nil
      get :resolve, params: { path: '/old?x=1' }, as: :json

      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe 'GET #index' do
    it 'lists active redirections only' do
      create(:redirection, :soft_deleted, store_url: 'shop.example.com', old_url: '/gone')

      get :index, as: :json

      expect(response).to have_http_status(:ok)
      expect(json_response['data'].map { |r| r['old_url'] }).to eq(['/old?x=1'])
    end
  end
end
