# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Spree::Api::V3::Admin::RedirectionsController, type: :controller do
  routes { Spree::Core::Engine.routes }

  include_context 'API v3 Admin with custom permissions'

  before do
    SpreeRedirections::Config.extra_hosts = ['shop.example.com']
    request.headers.merge!(headers)
  end

  let!(:redirection) { create(:redirection, store_url: 'shop.example.com') }

  it 'registers the redirections scope in the permission catalog' do
    expect(Spree.permissions.key?('read_redirections')).to be(true)
    expect(Spree.permissions.key?('write_redirections')).to be(true)
  end

  context 'with read_redirections only' do
    let(:custom_permissions) { %w[read_redirections] }

    it 'can list' do
      get :index, as: :json
      expect(response).to have_http_status(:ok)
    end

    it 'cannot archive' do
      delete :destroy, params: { id: redirection.prefixed_id }, as: :json
      # Spree scopes the lookup with accessible_by, so a record the role cannot destroy is
      # not found (404) rather than refused (403); either way nothing is archived.
      expect(response.status).to be_in([403, 404])
      expect(redirection.reload.deleted_at).to be_nil
    end
  end

  context 'with no redirections permission' do
    let(:custom_permissions) { %w[read_products] }

    it 'cannot list' do
      get :index, as: :json
      expect(response).to have_http_status(:forbidden)
    end
  end

  context 'with write_redirections' do
    let(:custom_permissions) { %w[read_redirections write_redirections] }

    it 'can archive' do
      delete :destroy, params: { id: redirection.prefixed_id }, as: :json
      expect(response).to have_http_status(:no_content)
    end
  end
end
