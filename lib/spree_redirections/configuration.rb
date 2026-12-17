# frozen_string_literal: true

module SpreeRedirections
  class Configuration < Spree::Preferences::Configuration
    # Extra hostnames (besides the store's own url / storefront_url) that a redirection's
    # `store_url` may name, e.g. a legacy or alias domain served by the Next.js storefront.
    # Replaces the Spree::CustomDomain lookup that existed before multi-domain support was
    # dropped (Spree 6, single store).
    preference :extra_hosts, :array, default: []
  end
end
