# frozen_string_literal: true

require 'pathname'

# A small benchmark harness that reports to CodSpeed through the
# codspeed_hooks extension (see benchmarks/ext). Under `codspeed run`, each
# benchmark is measured once in CPU simulation, after a warmup run. Without
# CodSpeed, it prints the mean time of a few runs instead.
module Bench
  ROOT = Pathname.new(File.expand_path('../..', __dir__))
  LOCAL_ROUNDS = 10

  Benchmark = Struct.new(:uri, :setup, :block)

  @benchmarks = []

  class << self
    attr_reader :benchmarks

    # Defines a benchmark. `setup` runs before each run, outside the measured
    # section, and its result is passed to the block.
    def bench(name, setup: nil, &block)
      file = Pathname.new(File.expand_path(caller_locations(1, 1).first.path)).relative_path_from(ROOT)
      @benchmarks << Benchmark.new("#{file}::#{name}", setup, block)
    end

    def run(filter = nil)
      selected = @benchmarks.select { |benchmark| filter.nil? || benchmark.uri.include?(filter) }
      abort "No benchmark matches #{filter.inspect}" if selected.empty?

      instrumented = CodSpeedHooks.instrumented?
      CodSpeedHooks.set_integration('rspec-openapi-bench', '1.0.0') if instrumented
      selected.each do |benchmark|
        instrumented ? measure(benchmark) : time(benchmark)
      end
    end

    private

    def measure(benchmark)
      benchmark.block.call(benchmark.setup&.call)
      state = benchmark.setup&.call
      # Each measurement starts from the same heap state, whatever ran before it.
      GC.start
      CodSpeedHooks.measure { benchmark.block.call(state) }
      CodSpeedHooks.set_executed_benchmark(benchmark.uri)
      puts "Measured #{benchmark.uri}"
    end

    def time(benchmark)
      benchmark.block.call(benchmark.setup&.call)
      total = Array.new(LOCAL_ROUNDS) do
        state = benchmark.setup&.call
        started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
        benchmark.block.call(state)
        Process.clock_gettime(Process::CLOCK_MONOTONIC) - started
      end.sum
      puts format('%-85<uri>s %10.3<ms>f ms', uri: benchmark.uri, ms: total * 1000 / LOCAL_ROUNDS)
    end
  end
end
