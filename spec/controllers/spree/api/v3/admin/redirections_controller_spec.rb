# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Spree::Api::V3::Admin::RedirectionsController, type: :controller do
  render_views
  routes { Spree::Core::Engine.routes }

  include_context 'API v3 Admin authenticated'

  before do
    SpreeRedirections::Config.extra_hosts = ['shop.example.com']
    request.headers.merge!(headers)
  end

  let!(:redirection) { create(:redirection, store_url: 'shop.example.com', old_url: '/old', new_url: '/new') }

  describe 'GET #index' do
    it 'lists active redirections with audit fields' do
      archived = create(:redirection, :soft_deleted, store_url: 'shop.example.com', old_url: '/archived')

      get :index, as: :json

      expect(response).to have_http_status(:ok)
      ids = json_response['data'].map { |r| r['id'] }
      expect(ids).to include(redirection.prefixed_id)
      expect(ids).not_to include(archived.prefixed_id)
      expect(json_response['data'].first).to include('created_by', 'deleted_by', 'http_status')
    end

    it 'lists archived redirections with with_archival' do
      archived = create(:redirection, :soft_deleted, store_url: 'shop.example.com', old_url: '/archived')

      get :index, params: { with_archival: 'true' }, as: :json

      expect(json_response['data'].map { |r| r['id'] }).to eq([archived.prefixed_id])
    end

    it 'filters through ransack' do
      create(:redirection, store_url: 'shop.example.com', old_url: '/other')

      get :index, params: { q: { old_url_cont: 'other' } }, as: :json

      expect(json_response['data'].map { |r| r['old_url'] }).to eq(['/other'])
    end
  end

  describe 'GET #show' do
    it 'returns the redirection' do
      get :show, params: { id: redirection.prefixed_id }, as: :json

      expect(response).to have_http_status(:ok)
      expect(json_response['id']).to eq(redirection.prefixed_id)
    end
  end

  describe 'POST #create' do
    let(:params) do
      { store_url: 'shop.example.com', old_url: '/created', new_url: '/target', http_status: 301 }
    end

    it 'creates a redirection and records the creator' do
      expect { post :create, params: params, as: :json }.to change(SpreeRedirections::Redirection, :count).by(1)

      expect(response).to have_http_status(:created)
      expect(json_response).to include('old_url' => '/created', 'http_status' => 301)
      expect(SpreeRedirections::Redirection.find_by(old_url: '/created').created_by).to be_present
    end

    it 'accepts an external redirection to https://www.' do
      post :create, params: params.merge(new_url: 'https://www.example.org/x', external_redirection: true), as: :json

      expect(response).to have_http_status(:created)
    end

    it 'rejects an invalid redirection with validation errors' do
      post :create, params: params.merge(old_url: '/admin/x', http_status: 307), as: :json

      expect(response).to have_http_status(:unprocessable_content)
    end

    it 'rejects a duplicate old_url/store_url pair' do
      post :create, params: params.merge(old_url: '/old'), as: :json

      expect(response).to have_http_status(:unprocessable_content)
    end
  end

  describe 'PATCH #update' do
    it 'updates the target' do
      patch :update, params: { id: redirection.prefixed_id, new_url: '/changed' }, as: :json

      expect(response).to have_http_status(:ok)
      expect(redirection.reload.new_url).to eq('/changed')
    end
  end

  describe 'DELETE #destroy' do
    it 'archives instead of deleting, recording who did it' do
      delete :destroy, params: { id: redirection.prefixed_id }, as: :json

      expect(response).to have_http_status(:no_content)
      archived = SpreeRedirections::Redirection.with_archival.find(redirection.id)
      expect(archived.deleted_at).to be_present
      expect(archived.deleted_by).to be_present
    end
  end
end
