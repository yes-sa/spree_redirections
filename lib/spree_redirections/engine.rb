# frozen_string_literal: true

module SpreeRedirections
  class Engine < Rails::Engine
    require 'spree/core'
    isolate_namespace Spree
    engine_name 'spree_redirections'

    # use rspec for tests
    config.generators do |g|
      g.test_framework :rspec
    end

    initializer 'spree_redirections.environment', before: :load_config_initializers do |_app|
      SpreeRedirections::Config = SpreeRedirections::Configuration.new
    end

    # The permission catalog is the grant vocabulary shared by staff roles and secret
    # API keys: `read_redirections` / `write_redirections`. The Admin API controller and
    # the CSV import type (Spree::Imports::Redirections.required_scope) both gate on it.
    initializer 'spree_redirections.permissions' do
      Spree.permissions.register_scope(
        :redirections,
        group: :settings,
        resources: -> { [SpreeRedirections::Redirection] }
      )
    end

    # spree_core registers its own import types in its `config.after_initialize`;
    # this one runs afterwards (spree_core is a load-order dependency), so the array
    # is already present to append to.
    config.after_initialize do
      Rails.application.config.spree.import_types << Spree::Imports::Redirections
    end

    def self.activate
      Dir.glob(File.join(File.dirname(__FILE__), '../../app/**/*_decorator*.rb')) do |c|
        Rails.configuration.cache_classes ? require(c) : load(c)
      end
    end

    config.to_prepare(&method(:activate).to_proc)
  end
end
