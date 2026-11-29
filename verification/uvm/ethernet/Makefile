all: simulate

NPROC = $(shell nproc)
# Simulation threads: 4, or fewer on smaller machines. More threads than CPUs makes Verilator
# threads spin-wait on each other, which slows the simulation down by orders of magnitude
THREADS ?= $(shell [ $(NPROC) -lt 4 ] && echo $(NPROC) || echo 4)

# -------------------------------------
# Testbench setup
# -------------------------------------
VERILATOR := verilator
VERILATOR_COVERAGE := verilator_coverage
ifdef VERILATOR_ROOT
VERILATOR := $(VERILATOR_ROOT)/bin/verilator
VERILATOR_COVERAGE := $(VERILATOR_ROOT)/bin/verilator_coverage
endif

UVM_ROOT = ${UVM_HOME}
UVM_TEST ?= ethernet_basic_test

VERILOG_SOURCE_FILES = $(wildcard hdl/*.sv) \
                       $(wildcard ../../../external/fpga-avb-ethernet/hdl/ethernet_rgmii/*.v)
VERILOG_DEFINE_FILES = ${UVM_ROOT}/uvm.sv ${VERILOG_SOURCE_FILES}
VERILOG_INCLUDE_DIRS = hdl ${UVM_ROOT}

# -------------------------------------
# Compilation/simulation configuration
# -------------------------------------
SIM_NAME ?= ethernet_uvm_sim
# Code coverage of the DUT. COVERAGE=1 builds an instrumented sim in its own directory, so it
# does not replace the normal build. Each test writes $(COV_DIR)/<test>.dat
COVERAGE ?= 0
ifeq ($(COVERAGE),1)
SIM_DIR ?= $(SIM_NAME)-cov-sim
else
SIM_DIR ?= $(SIM_NAME)-sim
endif
COV_DIR = $(SIM_NAME)-cov-sim/coverage
# Only the DUT RTL is reported, the testbench and UVM library are left out
COV_DUT_PATTERN = */fpga-avb-ethernet/hdl/*
# Per-test log, kept in the build directory so make clean removes it
TEST_LOG = $(SIM_DIR)/$(UVM_TEST).log
COMPILE_ARGS += --output-groups $(NPROC) -DUVM_NO_DPI
COMPILE_ARGS += --prefix $(SIM_NAME) -o $(SIM_NAME)
COMPILE_ARGS += $(addprefix +incdir+, $(VERILOG_INCLUDE_DIRS))
EXTRA_ARGS += --timescale 1ns/1ps --error-limit 100 --trace --threads $(THREADS)
ifeq ($(COVERAGE),1)
EXTRA_ARGS += --coverage-line --coverage-toggle
# Line coverage instruments case statements in the UVM library, which then warn about side effects
WARNING_ARGS += -Wno-SIDEEFFECT
SIM_ARGS += +verilator+coverage+file+$(COV_DIR)/$(UVM_TEST).dat
endif
WARNING_ARGS += -Wno-lint \
	-Wno-style \
	-Wno-SYMRSVDWORD \
	-Wno-IGNOREDRETURN \
	-Wno-CONSTRAINTIGN \
	-Wno-ZERODLY \
	-Wno-SELRANGE \
	-Wno-MULTIDRIVEN

# -------------------------------------
# TEST LISTS
# -------------------------------------
TESTS = \
	ethernet_basic_test \
	inter_frame_reset_test \
	ethernet_jumbo_frame_test \
	ethernet_tx_throughput_test \
	ethernet_rx_throughput_test \
	ethernet_short_frame_test \
	ethernet_too_long_frame_test \
	ethernet_mix_frame_test \
	ethernet_crc_fail_test

# Tests that fail against the current DUT. run_all_tests reports them as expected failures and
# fails if one of them passes, so the list is updated once the DUT is fixed.
# - ethernet_short_frame_test: the MAC has no runt filter and accepts RX frames under 64 bytes
XFAIL_TESTS = \
	ethernet_short_frame_test

# -------------------------------------
# Make UVM test with Verilator
# -------------------------------------
$(SIM_DIR)/$(SIM_NAME).mk: $(VERILOG_SOURCE_FILES) $(wildcard hdl/*.svh)
	$(VERILATOR) --cc --exe --main --timing -Mdir $(SIM_DIR) \
	${COMPILE_ARGS} ${EXTRA_ARGS} \
	${VERILOG_DEFINE_FILES} \
	${WARNING_ARGS}

$(SIM_DIR)/$(SIM_NAME): $(SIM_DIR)/$(SIM_NAME).mk
	$(MAKE) -j${NPROC} -C $(SIM_DIR) $(BUILD_ARGS) -f $(SIM_NAME).mk

run_test: $(SIM_DIR)/$(SIM_NAME)
	@echo "Running UVM test: $(UVM_TEST)"
	@mkdir -p $(COV_DIR)
	$(SIM_DIR)/$(SIM_NAME) +UVM_TESTNAME=$(UVM_TEST) $(SIM_ARGS) | tee $(TEST_LOG)
	@grep "^UVM_ERROR\s*:\s*0$$" $(TEST_LOG) -q
	@grep "^UVM_FATAL\s*:\s*0$$" $(TEST_LOG) -q

run_all_tests: $(SIM_DIR)/$(SIM_NAME)
	@failed=""; \
	for test in $(TESTS); do \
	  echo "Running $$test..."; \
	  if [ "$(VERBOSE)" = 1 ]; then out=/dev/stdout; else out=$(SIM_DIR)/$$test.run.log; fi; \
	  if $(MAKE) --no-print-directory run_test UVM_TEST=$$test > $$out 2>&1; then \
	    result=pass; else result=fail; fi; \
	  case " $(XFAIL_TESTS) " in \
	    *" $$test "*) \
	      if [ $$result = fail ]; then echo "XFAIL $$test (expected failure)"; \
	      else echo "XPASS $$test (passed, remove it from XFAIL_TESTS)"; failed="$$failed $$test"; fi;; \
	    *) \
	      if [ $$result = pass ]; then echo "PASS  $$test"; \
	      else echo "FAIL  $$test"; failed="$$failed $$test"; fi;; \
	  esac; \
	  $(MAKE) --no-print-directory test_summary UVM_TEST=$$test; \
	done; \
	if [ "$(COVERAGE)" = 1 ]; then $(MAKE) --no-print-directory coverage_report; fi; \
	if [ -n "$$failed" ]; then echo "Failed:$$failed"; exit 1; fi; \
	echo "All tests finished as expected"

# Prints the UVM report counts of one test, and its first errors if it has any
test_summary:
	@log=$(TEST_LOG); \
	if [ ! -f $$log ]; then echo "      no log: $$log"; exit 0; fi; \
	awk '/^UVM_WARNING :/ {w = $$3} /^UVM_ERROR :/ {e = $$3} /^UVM_FATAL :/ {f = $$3} \
	     /\$$finish at/ {t = $$5; sub(/;/, "", t)} \
	     END {printf "      UVM_ERROR %s, UVM_FATAL %s, UVM_WARNING %s, sim time %s\n", \
	          e == "" ? "?" : e, f == "" ? "?" : f, w == "" ? "?" : w, t == "" ? "?" : t}' $$log; \
	if ! grep -q '^UVM_ERROR :' $$log; then \
	  run_log=$(SIM_DIR)/$(UVM_TEST).run.log; [ -f $$run_log ] || run_log=$$log; \
	  echo "      No UVM report in the log, the simulation stopped early. End of $$run_log:"; \
	  tail -n 15 $$run_log | sed 's/^/      | /'; \
	fi; \
	awk '/^UVM_(ERROR|FATAL) [^:]/ { \
	       id = $$0; sub(/^[^[]*\[/, "", id); sub(/\].*/, "", id); \
	       if (!(id in n)) { order[++k] = id; msg = $$0; sub(/^[^]]*\] */, "", msg); first[id] = $$1 " " msg } \
	       n[id]++ } \
	     END { for (i = 1; i <= k; i++) printf "      [%s] x%d, first: %s\n", order[i], n[order[i]], first[order[i]]; \
	           if (k) print "      full log: " FILENAME }' $$log

# Merges the coverage of every test that ran with COVERAGE=1 and prints the DUT summary.
# The HTML report with per-line hit counts is written to $(COV_DIR)/html/index.html
coverage_report:
	@ls $(COV_DIR)/*.dat > /dev/null 2>&1 || \
	  { echo "No coverage data, run: make run_all_tests COVERAGE=1"; exit 1; }
	@for type in line toggle; do \
	  $(VERILATOR_COVERAGE) --filter-type $$type --write-info $(COV_DIR)/all_$$type.info \
	    $(COV_DIR)/*.dat > /dev/null; \
	  lcov --quiet --rc lcov_branch_coverage=1 --extract $(COV_DIR)/all_$$type.info \
	    '$(COV_DUT_PATTERN)' -o $(COV_DIR)/dut_$$type.info; \
	done
	@echo ""
	@echo "=== DUT line coverage per file ($(words $(wildcard $(COV_DIR)/*.dat)) tests) ==="
	@lcov --rc lcov_branch_coverage=1 --list $(COV_DIR)/dut_line.info | grep -vE '^(Reading|\[)'
	@echo ""
	@echo "=== DUT coverage summary ==="
	@lcov --rc lcov_branch_coverage=1 --summary $(COV_DIR)/dut_line.info 2>&1 | \
	  awk '/lines\.|branches\./ {sub(/^ */, ""); sub(/\.+:/, ":"); print}'
	@lcov --summary $(COV_DIR)/dut_toggle.info 2>&1 | \
	  awk '/lines\./ {sub(/^ */, ""); sub(/lines\.+:/, "toggles:"); sub(/ lines\)/, ")"); print}'
	@genhtml --quiet --branch-coverage $(COV_DIR)/dut_line.info -o $(COV_DIR)/html
	@echo "HTML report: $(COV_DIR)/html/index.html"

simulate: $(SIM_DIR)/$(SIM_NAME).mk $(SIM_DIR)/$(SIM_NAME)
	@mkdir -p $(COV_DIR)
	$(SIM_DIR)/$(SIM_NAME) +UVM_TESTNAME=$(UVM_TEST) $(SIM_ARGS) | tee $(TEST_LOG)
	@grep "^UVM_ERROR\\s*:\\s*0$$" $(TEST_LOG) -q
	@grep "^UVM_FATAL\\s*:\\s*0$$" $(TEST_LOG) -q

clean:
	rm -rf simv*.daidir csrc
	rm -rf csrc* simv*
	rm -rf $(SIM_NAME)-sim $(SIM_NAME)-cov-sim


.PHONY: simulate clean run_test run_all_tests test_summary coverage_report
