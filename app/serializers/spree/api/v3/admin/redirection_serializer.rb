# frozen_string_literal: true

module Spree
  module Api
    module V3
      module Admin
        class RedirectionSerializer < V3::RedirectionSerializer
          typelize created_by: [:string, { nullable: true }], deleted_by: [:string, { nullable: true }],
                   deleted_at: [:string, { nullable: true }]

          attributes :created_by, :deleted_by, created_at: :iso8601, updated_at: :iso8601, deleted_at: :iso8601
        end
      end
    end
  end
end
