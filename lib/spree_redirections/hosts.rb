# frozen_string_literal: true

module SpreeRedirections
  # Hostname handling for Redirection#store_url. Spree 6 is single-store and has no custom
  # domains, so the hostnames a redirection may be recorded against are the store's own
  # (url, storefront_url) plus SpreeRedirections::Config.extra_hosts.
  module Hosts
    module_function

    # "https://www.Verona.pl:443/path" => "www.verona.pl"
    def normalize(value)
      host = value.to_s.strip.downcase.sub(%r{\Ahttps?://}, '')
      host.split('/').first.to_s.split(':').first.to_s
    end

    # A host and its www./non-www. twin.
    def variants(value)
      host = normalize(value)
      return [] if host.blank?

      [host, host.start_with?('www.') ? host.delete_prefix('www.') : "www.#{host}"]
    end

    # Every hostname the current installation serves redirections for (normalized).
    def known
      store_hosts = Spree::Store.all.flat_map do |store|
        [store.url, store.preferred_storefront_url]
      end
      (store_hosts + Array(SpreeRedirections::Config.extra_hosts)).map { |h| normalize(h) }.compact_blank.uniq
    end

    def known?(value)
      candidates = variants(value)
      candidates.any? && (candidates & known).any?
    end
  end
end
