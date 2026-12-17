# frozen_string_literal: true

module Spree
  module Api
    module V3
      # What the Next.js storefront needs to apply a redirect. Audit columns
      # (created_by / deleted_by) stay in the Admin serializer.
      class RedirectionSerializer < BaseSerializer
        typelize store_url: :string, old_url: :string, new_url: :string,
                 http_status: :number, external_redirection: :boolean

        attributes :store_url, :old_url, :new_url, :external_redirection

        attribute :http_status do |redirection|
          redirection.http_status.to_i
        end
      end
    end
  end
end
