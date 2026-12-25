# frozen_string_literal: true

ENV['TZ'] ||= 'UTC'
ENV['RAILS_ENV'] ||= 'test'
ENV['OPENAPI_OUTPUT'] ||= 'yaml'

require File.expand_path('../apps/rails/config/environment', __dir__)
require 'rspec/rails'

RSpec::OpenAPI.path = File.expand_path(
  "../apps/rails/doc/path_templates/openapi.#{ENV.fetch('OPENAPI_OUTPUT', nil)}", __dir__,
)

# Route shapes other than a plain `/:name`. The outer spec asserts the path
# keys these become.
RSpec.describe 'path templates', type: :request do
  describe 'GET /path_templates/files/*filepath' do
    it 'serves a glob route' do
      get '/path_templates/files/docs/2026/readme'
      expect(response.status).to eq(200)
    end
  end

  describe 'GET /path_templates/avatars/:id.png' do
    it 'serves a route with a literal after the parameter' do
      get '/path_templates/avatars/7.png'
      expect(response.status).to eq(200)
    end
  end
end
