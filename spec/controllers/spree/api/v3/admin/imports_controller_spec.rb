# frozen_string_literal: true

require 'rails_helper'

# The CSV import is served by Spree's generic Admin imports endpoint; this proves the
# "redirections" type is registered, permission-gated and wired into the pipeline.
RSpec.describe Spree::Api::V3::Admin::ImportsController, type: :controller do
  render_views
  routes { Spree::Core::Engine.routes }

  include_context 'API v3 Admin authenticated'

  before do
    SpreeRedirections::Config.extra_hosts = ['www.example.com']
    request.headers.merge!(headers)
  end

  let(:blob) do
    ActiveStorage::Blob.create_and_upload!(
      io: File.open(SpreeRedirections::Engine.root.join('spec/fixtures/files/redirections_import.csv')),
      filename: 'redirections_import.csv',
      content_type: 'text/csv'
    )
  end

  it 'creates a redirections import, auto-mapping the CSV headers' do
    post :create, params: { type: 'redirections', attachment_signed_id: blob.signed_id }, as: :json

    expect(response).to have_http_status(:created)
    expect(json_response['type']).to eq('redirections')
    expect(json_response['status']).to eq('mapping')
  end

  it 'runs the import and creates the redirections' do
    post :create, params: { type: 'redirections', attachment_signed_id: blob.signed_id }, as: :json
    import = Spree::Import.find_by_prefix_id!(json_response['id'])

    perform_enqueued_jobs do
      patch :complete_mapping, params: { id: import.prefixed_id }, as: :json
    end

    expect(response).to have_http_status(:ok)
    expect(SpreeRedirections::Redirection.where(store_url: 'www.example.com').count).to be >= 1
  end
end
