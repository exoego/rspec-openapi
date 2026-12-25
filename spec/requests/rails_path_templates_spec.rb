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
  # A `{param}` of request_pattern stands for one segment, and the glob spans
  # three here. The pattern names the path this request is documented under.
  describe 'GET /path_templates/files/*filepath',
           openapi: { request_pattern: 'GET /path_templates/files/{filepath}' } do
    it 'serves a glob route' do
      get '/path_templates/files/docs/2026/readme'
      expect(response.status).to eq(200)

      get '/path_templates/archive'
      expect(response.status).to eq(200)
    end
  end

  describe 'GET /path_templates/avatars/:id.png' do
    it 'serves a route with a literal after the parameter' do
      get '/path_templates/avatars/7.png'
      expect(response.status).to eq(200)
    end
  end

  describe 'GET /path_templates/flights/:from-:to' do
    it 'serves a route with two parameters in a segment' do
      get '/path_templates/flights/NRT-HND'
      expect(response.status).to eq(200)
    end
  end

  describe 'GET /path_templates/archive(/:year(/:month))' do
    it 'serves a route without its optional segments' do
      get '/path_templates/archive'
      expect(response.status).to eq(200)
    end

    it 'serves a route with the outer optional segment' do
      get '/path_templates/archive/2026'
      expect(response.status).to eq(200)
    end

    it 'serves a route with both optional segments' do
      get '/path_templates/archive/2026/12'
      expect(response.status).to eq(200)
    end
  end

  describe 'GET (/:locale)/path_templates/home' do
    it 'serves the default locale' do
      get '/path_templates/home'
      expect(response.status).to eq(200)
    end

    it 'serves a locale named in the URL' do
      get '/ja/path_templates/home'
      expect(response.status).to eq(200)
    end
  end

  describe 'GET /path_templates/reports/:id.:format' do
    it 'serves a route that requires a format' do
      get '/path_templates/reports/7.csv'
      expect(response.status).to eq(200)
    end
  end

  describe 'GET /path_templates/rack/time/12:30' do
    it 'serves a Rack app on a path with a colon of its own' do
      get '/path_templates/rack/time/12:30'
      expect(response.status).to eq(200)
    end
  end
end
