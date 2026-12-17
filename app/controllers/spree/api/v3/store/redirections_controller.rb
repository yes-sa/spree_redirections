# frozen_string_literal: true

module Spree
  module Api
    module V3
      module Store
        # Read-only redirections for the Next.js storefront (publishable API key).
        #
        #   GET /api/v3/store/redirections/resolve?path=/old?x=1&host=verona.pl
        #     200 => the active redirection for that old URL; 404 => none.
        #   GET /api/v3/store/redirections
        #     paginated list of every active redirection, for building a redirect map.
        class RedirectionsController < Store::ResourceController
          include Spree::Api::V3::HttpCaching

          # Public: redirects apply to guests on gated channels too, since a
          # sign-in wall must not turn an old URL into a dead end.
          allow_guest_storefront_access!

          # GET /api/v3/store/redirections/resolve
          def resolve
            redirection = SpreeRedirections::Lookup.new(
              path: params[:path].to_s, query: params[:query].presence, host: params[:host].presence
            ).call

            return render_not_found if redirection.nil?

            render json: serialize_resource(redirection)
          end

          protected

          def render_not_found
            render_error(
              code: ERROR_CODES[:record_not_found],
              message: I18n.t('spree.redirection.errors.not_found'),
              status: :not_found
            )
          end

          def model_class
            SpreeRedirections::Redirection
          end

          def serializer_class
            Spree::Api::V3::RedirectionSerializer
          end

          def store_scope
            model_class.all
          end

          def scope
            super.reorder(:id)
          end
        end
      end
    end
  end
end
