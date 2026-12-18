# frozen_string_literal: true

# Runs the benchmarks: `bundle exec rake bench`, or `bundle exec rake "bench[filter]"`
# to run those whose URI contains the filter.

require 'bundler/setup'
require_relative '../tmp/codspeed_hooks/codspeed_hooks'
require 'rspec/openapi'
require_relative 'support/harness'
require_relative 'support/fixtures'

Dir[File.join(__dir__, '*_bench.rb')].sort.each { |file| require file }

Bench.run(ARGV.first)
