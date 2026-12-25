# frozen_string_literal: true

ENV['TZ'] ||= 'UTC'
ENV['RAILS_ENV'] ||= 'test'
ENV['OPENAPI_OUTPUT'] ||= 'yaml'

require File.expand_path('../apps/rails/config/environment', __dir__)
require 'rspec/rails'

RSpec::OpenAPI.path = File.expand_path(
  "../apps/rails/doc/param_casting/openapi.#{ENV.fetch('OPENAPI_OUTPUT', nil)}", __dir__,
)
RSpec::OpenAPI.request_headers = ['X-Tenant']
RSpec::OpenAPI.response_headers = ['X-Build']

# A param arrives as a string. A zero-padded id, a zip code, a phone number or
# a month is made of digits and still is not an integer.
RSpec.describe 'param casting', type: :request do
  describe 'GET /param_casting/items/:id' do
    it 'returns the item' do
      get '/param_casting/items/007',
          params: {
            page: '2', offset: '-5', count: '0',
            zip: '0600000', phone: '09012345678', month: '08',
            code: '0x1A', flags: '0b11', amount: '1_000',
          },
          headers: { 'X-Tenant' => '0042' }
      expect(response.status).to eq(200)
    end
  end
end
