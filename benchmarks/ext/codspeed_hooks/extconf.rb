# frozen_string_literal: true

require 'mkmf'

# Set by benchmarks/benchmarks.rake, which downloads the library.
hooks_dir = ENV.fetch('INSTRUMENT_HOOKS_DIR')

# rubocop:disable Style/GlobalVars
$INCFLAGS << " -I#{hooks_dir}/includes"
$VPATH << "#{hooks_dir}/dist"
$srcs = ['codspeed_hooks.c', 'core.c']
# The generated core.c raises these harmless warnings.
$CFLAGS << ' -Wno-maybe-uninitialized -Wno-unused-variable -Wno-unused-parameter ' \
           '-Wno-unused-but-set-variable -Wno-type-limits -Wno-unused-function ' \
           '-Wno-format -Wno-old-style-definition'
# rubocop:enable Style/GlobalVars

create_makefile('codspeed_hooks')
