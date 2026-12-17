# frozen_string_literal: true

source 'https://rubygems.org'

git_source(:github) do |repo_name|
  repo_name = "#{repo_name}/#{repo_name}" unless repo_name.include?('/')
  "https://github.com/#{repo_name}.git"
end

gemspec

group :development, :test do
  gem 'brakeman'
  gem 'byebug'
  gem 'pg'
  gem 'rubocop', '~> 1.79', '>= 1.79.2'
  gem 'rubocop-rails', '~> 2.33', '>= 2.33.3'
  gem 'rubocop-rails-omakase'
  gem 'spree_dev_tools', '0.6.3'
end

group :test do
  gem 'abbrev'
  gem 'factory_bot_rails'
  gem 'faker'
  gem 'observer'
  gem 'rails-controller-testing'
  gem 'webmock'
end

gem 'propshaft'
