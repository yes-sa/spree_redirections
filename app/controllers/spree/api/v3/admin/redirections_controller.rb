# frozen_string_literal: true

module Spree
  module Api
    module V3
      module Admin
        # CRUD for redirections (formerly Spree::Admin::RedirectionsController).
        # Imports go through the generic POST /api/v3/admin/imports with
        # type "redirections" (Spree::Imports::Redirections).
        class RedirectionsController < ResourceController
          scoped_resource :redirections

          request_params :redirection do |body|
            body.attribute :store_url, :string, required: true, on: :create,
                                                example: 'verona.pl',
                                                description: 'Host the redirection applies to.'
            body.attribute :old_url, :string, required: true, on: :create,
                                              example: '/old-path',
                                              description: 'Relative path (optionally with ?query) to redirect from.'
            body.attribute :new_url, :string, required: true, on: :create,
                                              example: '/new-path',
                                              description: 'Relative path, or https://www.… when external_redirection is true.'
            body.attribute :http_status, :integer, required: true, on: :create, choices: [301, 302, 303]
            body.attribute :external_redirection, :boolean
          end

          # DELETE archives (soft delete with the actor recorded), as the admin always did.
          def destroy
            if @resource.destroy(current_user: actor_name)
              head :no_content
            else
              render_error(code: ERROR_CODES[:validation_error],
                           message: I18n.t('spree.redirection.errors.destroy_failed'),
                           status: :unprocessable_content)
            end
          end

          protected

          def model_class
            SpreeRedirections::Redirection
          end

          def serializer_class
            Spree::Api::V3::Admin::RedirectionSerializer
          end

          def permitted_params
            params.permit(*permitted_attributes)
          end

          # `?with_archival=true` lists archived rows instead of active ones.
          def store_scope
            if ActiveModel::Type::Boolean.new.cast(params[:with_archival])
              SpreeRedirections::Redirection.with_archival
            else
              SpreeRedirections::Redirection.all
            end
          end

          def build_resource
            resource = super
            resource.created_by = actor_name
            resource
          end

          def apply_collection_sort(collection)
            params[:sort].present? ? collection : collection.reorder(created_at: :desc, id: :desc)
          end

          private

          def actor_name
            actor = current_actor
            return 'Unknown' if actor.nil?

            %i[full_name name email].each do |attribute|
              value = actor.try(attribute)
              return value if value.present?
            end
            'Unknown'
          end
        end
      end
    end
  end
end
