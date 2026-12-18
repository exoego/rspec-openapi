# frozen_string_literal: true

require 'fileutils'
require 'tmpdir'

# Writing the document at the end of a run: building, merging, cleaning,
# sorting and dumping the records of the whole suite, as `OPENAPI=1 rspec` does.
module ResultRecorderBench
  DIR = Dir.mktmpdir('rspec-openapi-bench')
  at_exit { FileUtils.remove_entry(DIR) }

  def self.record(path, partial: false)
    RSpec::OpenAPI::ResultRecorder.new({ path => Fixtures.records }, partial: partial).record_results!
  end

  # Returns the path of a document freshly written from the records, as left
  # by an earlier run of the same suite.
  def self.existing_document(name)
    path = File.join(DIR, name)
    @documents ||= {}
    @documents[name] ||= begin
      record(path)
      File.read(path)
    end
    File.write(path, @documents[name])
    path
  end

  def self.missing_document(name)
    path = File.join(DIR, name)
    FileUtils.rm_f(path)
    path
  end
end

Bench.bench('result_recorder::new_yaml_document',
            setup: -> { ResultRecorderBench.missing_document('new.yaml') },) do |path|
  ResultRecorderBench.record(path)
end

Bench.bench('result_recorder::new_json_document',
            setup: -> { ResultRecorderBench.missing_document('new.json') },) do |path|
  ResultRecorderBench.record(path)
end

Bench.bench('result_recorder::update_yaml_document',
            setup: -> { ResultRecorderBench.existing_document('update.yaml') },) do |path|
  ResultRecorderBench.record(path)
end

Bench.bench('result_recorder::update_json_document',
            setup: -> { ResultRecorderBench.existing_document('update.json') },) do |path|
  ResultRecorderBench.record(path)
end

Bench.bench('result_recorder::partial_update_yaml_document',
            setup: -> { ResultRecorderBench.existing_document('partial.yaml') },) do |path|
  ResultRecorderBench.record(path, partial: true)
end
