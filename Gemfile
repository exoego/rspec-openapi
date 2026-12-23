# frozen_string_literal: true

source 'https://rubygems.org'

# Specify your gem's dependencies in rspec-openapi.gemspec
gemspec

gem 'rails', ENV['RAILS_VERSION'] || '8.1.4.1'

# json 3 rejects the quirks_mode option Rails passes to it
gem 'json', '< 3'

# Bundler 2.1 on Ruby 2.7 picks the native prism 2 gem, which needs Ruby 3.3.
gem 'prism', '< 2' if Gem::Version.new(RUBY_VERSION) < Gem::Version.new('3.0.0')

if Gem::Version.new(RUBY_VERSION) >= Gem::Version.new('3.0.0')
  if Gem::Version.new(RUBY_VERSION) >= Gem::Version.new('4.0.0')
    gem 'dry-logger', '1.2.1'
    gem 'hanami', ENV['HANAMI_VERSION'] || '2.3.2'
  else
    gem 'dry-logger', '1.0.3'
    gem 'hanami', ENV['HANAMI_VERSION'] || '2.1.0'
  end
  gem 'hanami-controller'
  # hanami-router 3.1 drops hanami/middleware/app, which the pinned Hanami versions load
  gem 'hanami-router', '< 3.1'
end

gem 'concurrent-ruby', '1.3.8'

gem 'roda'

gem 'rails-dom-testing', '~> 2.2'
gem 'rspec-rails', '>= 5.0'

group :test do
  # simplecov 1.3 needs Ruby 3.3. Only the coverage job in CI loads it.
  if Gem::Version.new(RUBY_VERSION) >= Gem::Version.new('3.3.0')
    gem 'simplecov', '>= 1.3'
    gem 'simplecov-cobertura', '>= 4.0'
  end
  gem 'super_diff'
end

group :development do
  gem 'code-scanning-rubocop'
  gem 'pry'
end
