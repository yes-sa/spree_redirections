# frozen_string_literal: true

module SpreeRedirections
  # Finds the active redirection for an old URL. Shared by the Store API
  # (GET /api/v3/store/redirections/resolve, called by the Next.js storefront) and the Rack
  # middleware (RedirectionService), so both apply identical matching rules.
  #
  # Matching rules are the ones the Rack middleware always had:
  # * the key is `path` + ("?" + query when present), with trailing "/", "?" and
  #   whitespace stripped — records are stored in that form;
  # * an exact, case-sensitive match on old_url;
  # * scoped to the request host (`store_url`).
  # Addition for the Next.js storefront: a host also matches its www./non-www. twin
  # (exact host wins).
  class Lookup
    # @param path [String] request path, optionally already including "?query"
    # @param query [String, nil] query string without "?"
    # @param host [String, nil] request host; when blank, every host of the store matches
    def initialize(path:, query: nil, host: nil)
      @key = self.class.normalize_key(path, query)
      @hosts = host.present? ? SpreeRedirections::Hosts.variants(host) : SpreeRedirections::Hosts.known
    end

    def self.normalize_key(path, query = nil)
      [path, query].compact_blank.join('?').sub(%r{[/?\s]*$}, '').strip
    end

    # @return [SpreeRedirections::Redirection, nil]
    def call
      return if @key.blank? || @hosts.blank?

      matches = SpreeRedirections::Redirection.where(old_url: @key, store_url: @hosts).to_a
      # An exact host beats its twin; otherwise the order of the variants decides.
      @hosts.each do |host|
        found = matches.find { |redirection| SpreeRedirections::Hosts.normalize(redirection.store_url) == host }
        return found if found
      end
      matches.first
    end
  end
end
