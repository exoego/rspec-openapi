# frozen_string_literal: true

require 'spec_helper'
require 'yaml'

# Path, query and header values are strings. One becomes an integer only when
# it is written the way an integer prints. `Integer()` alone also reads a
# leading zero as octal, so the zip code 0600000 was recorded as 196608.
RSpec.describe 'param casting' do
  include SpecHelper

  let(:openapi_path) do
    File.expand_path('spec/apps/rails/doc/param_casting/openapi.yaml', repo_root)
  end

  it 'generates the committed param_casting/openapi.yaml' do
    org_yaml = YAML.safe_load(File.read(openapi_path))
    rspec 'spec/requests/rails_param_casting_spec.rb', openapi: true, output: :yaml
    new_yaml = YAML.safe_load(File.read(openapi_path))
    expect(new_yaml).to eq org_yaml

    operation = new_yaml.dig('paths', '/param_casting/items/{id}', 'get')
    examples = operation['parameters'].to_h { |param| [param['name'], param['example']] }
    expect(examples).to eq(
      'id' => '007', 'page' => 2, 'offset' => -5, 'count' => 0,
      'zip' => '0600000', 'phone' => '09012345678', 'month' => '08',
      'code' => '0x1A', 'flags' => '0b11', 'amount' => '1_000', 'X-Tenant' => '0042',
    )
    expect(operation.dig('responses', '200', 'headers', 'X-Build', 'schema')).to eq('type' => 'string')
  end
end
