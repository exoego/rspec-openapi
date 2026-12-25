# frozen_string_literal: true

require 'spec_helper'
require 'yaml'

# A Rails route template may hold a glob segment, a literal or a second
# parameter right after a parameter, an optional group, or a required format.
# A path parameter needs a `{name}` of its own name in the path key, and the key
# may hold nothing else of the template.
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

    paths = new_yaml['paths']
    expect(paths.keys).to contain_exactly(
      '/path_templates/files/{filepath}',
      '/path_templates/avatars/{id}.png',
      '/path_templates/flights/{from}-{to}',
      '/path_templates/archive',
      '/path_templates/archive/{year}',
      '/path_templates/archive/{year}/{month}',
      '/path_templates/home',
      '/{locale}/path_templates/home',
      '/path_templates/reports/{id}.csv',
      '/path_templates/rack/time/12:30',
    )
    paths.each do |path, item|
      path_params = item.dig('get', 'parameters').to_a.select { |param| param['in'] == 'path' }
      expect(path_params.map { |param| param['name'] }).to match_array(path.scan(/\{(\w+)\}/).flatten)
    end
  end
end
