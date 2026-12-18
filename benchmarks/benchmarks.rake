# frozen_string_literal: true

require 'rbconfig'

# CodSpeed's instrument-hooks library, pinned to a commit. Its generated C file
# is too large to vendor, so it is downloaded on the first build.
INSTRUMENT_HOOKS_COMMIT = 'b8a85ec76ec832541cf0379a391d4014e63b1253'
INSTRUMENT_HOOKS_DIR = File.expand_path("../tmp/instrument-hooks-#{INSTRUMENT_HOOKS_COMMIT}", __dir__)
CODSPEED_HOOKS_SRC_DIR = File.expand_path('ext/codspeed_hooks', __dir__)
CODSPEED_HOOKS_BUILD_DIR = File.expand_path('../tmp/codspeed_hooks', __dir__)
CODSPEED_HOOKS_LIB = File.join(CODSPEED_HOOKS_BUILD_DIR, "codspeed_hooks.#{RbConfig::CONFIG['DLEXT']}")

INSTRUMENT_HOOKS_CORE = File.join(INSTRUMENT_HOOKS_DIR, 'dist/core.c')

file INSTRUMENT_HOOKS_CORE do
  url = "https://codeload.github.com/CodSpeedHQ/instrument-hooks/tar.gz/#{INSTRUMENT_HOOKS_COMMIT}"
  rm_rf INSTRUMENT_HOOKS_DIR
  mkdir_p INSTRUMENT_HOOKS_DIR
  sh "curl -fsSL #{url} | tar -xz -C #{INSTRUMENT_HOOKS_DIR} --strip-components=1"
end

file CODSPEED_HOOKS_LIB => [INSTRUMENT_HOOKS_CORE, *FileList["#{CODSPEED_HOOKS_SRC_DIR}/*"]] do
  mkdir_p CODSPEED_HOOKS_BUILD_DIR
  Dir.chdir(CODSPEED_HOOKS_BUILD_DIR) do
    sh({ 'INSTRUMENT_HOOKS_DIR' => INSTRUMENT_HOOKS_DIR },
       RbConfig.ruby, File.join(CODSPEED_HOOKS_SRC_DIR, 'extconf.rb'),)
    sh 'make'
  end
end

namespace :bench do
  desc 'Build the native extension the benchmarks report to CodSpeed with'
  task compile: CODSPEED_HOOKS_LIB
end

desc 'Run the benchmarks (pass a filter to run a subset: rake "bench[schema_builder]")'
task :bench, [:filter] => 'bench:compile' do |_task, args|
  ruby File.expand_path('run.rb', __dir__), *[args[:filter]].compact
end
