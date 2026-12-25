# frozen_string_literal: true

require 'spec_helper'
require 'yaml'

# Rails writes a glob segment as `*name` and lets a literal follow a parameter,
# as in `:id.png`. A path parameter needs a `{name}` of its own name in the path
# key, so both must become one.
RSpec.describe 'path templates' do
  include SpecHelper

  let(:openapi_path) do
    File.expand_path('spec/apps/rails/doc/path_templates/openapi.yaml', repo_root)
  end

  it 'generates the committed path_templates/openapi.yaml' do
    org_yaml = YAML.safe_load(File.read(openapi_path))
    rspec 'spec/requests/rails_path_templates_spec.rb', openapi: true, output: :yaml
    new_yaml = YAML.safe_load(File.read(openapi_path))
    expect(new_yaml).to eq org_yaml
    expect(new_yaml['paths'].keys).to contain_exactly(
      '/path_templates/avatars/{id}.png', '/path_templates/files/{filepath}',
    )
  end
end
