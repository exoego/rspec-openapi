# frozen_string_literal: true

# Turning each recorded request into its OpenAPI fragment, done once per
# request spec example.
Bench.bench('schema_builder::build') do
  Fixtures.records.each { |record| RSpec::OpenAPI::SchemaBuilder.build(record) }
end
