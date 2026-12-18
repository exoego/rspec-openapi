// Ruby bindings for CodSpeed's instrument-hooks library, the C library that
// CodSpeed integrations use to tell the CodSpeed runner which code to measure.
// See https://github.com/CodSpeedHQ/instrument-hooks/blob/main/CUSTOM_HARNESS.md

#include <ruby.h>
#include <unistd.h>

#include "core.h"

static InstrumentHooks *hooks = NULL;

static void deinit_hooks(VALUE _unused) {
  if (hooks) {
    instrument_hooks_deinit(hooks);
    hooks = NULL;
  }
}

static void check(uint8_t status, const char *what) {
  if (status != 0) rb_raise(rb_eRuntimeError, "instrument-hooks: %s failed", what);
}

static VALUE hooks_instrumented_p(VALUE self) {
  return instrument_hooks_is_instrumented(hooks) ? Qtrue : Qfalse;
}

static VALUE hooks_set_integration(VALUE self, VALUE name, VALUE version) {
  check(instrument_hooks_set_integration(hooks, StringValueCStr(name), StringValueCStr(version)),
        "set_integration");
  return Qnil;
}

static VALUE hooks_set_executed_benchmark(VALUE self, VALUE uri) {
  check(instrument_hooks_set_executed_benchmark(hooks, getpid(), StringValueCStr(uri)),
        "set_executed_benchmark");
  return Qnil;
}

static VALUE yield_block(VALUE _unused) { return rb_yield(Qnil); }

// The flamegraph of each benchmark is rooted at this frame, found by its name
// prefix, so it must stay a real call.
__attribute__((noinline)) static VALUE __codspeed_root_frame__measure(int *state) {
  return rb_protect(yield_block, Qnil, state);
}

// Measures only the given block: the simulation counts every instruction
// between the start and the stop, so nothing else runs between them.
static VALUE hooks_measure(VALUE self) {
  int state = 0;
  check(instrument_hooks_start_benchmark_inline(hooks), "start_benchmark");
  VALUE result = __codspeed_root_frame__measure(&state);
  uint8_t stopped = instrument_hooks_stop_benchmark_inline(hooks);
  if (state) rb_jump_tag(state);
  check(stopped, "stop_benchmark");
  return result;
}

void Init_codspeed_hooks(void) {
  hooks = instrument_hooks_init();
  if (!hooks) rb_raise(rb_eRuntimeError, "instrument-hooks: init failed");
  rb_set_end_proc(deinit_hooks, Qnil);

  VALUE mod = rb_define_module("CodSpeedHooks");
  rb_define_module_function(mod, "instrumented?", hooks_instrumented_p, 0);
  rb_define_module_function(mod, "set_integration", hooks_set_integration, 2);
  rb_define_module_function(mod, "set_executed_benchmark", hooks_set_executed_benchmark, 1);
  rb_define_module_function(mod, "measure", hooks_measure, 0);
}
