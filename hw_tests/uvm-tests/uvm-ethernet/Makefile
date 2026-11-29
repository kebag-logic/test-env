all: simulate

NPROC = $(shell nproc)

# -------------------------------------
# Testbench setup
# -------------------------------------
VERILATOR := verilator
ifdef VERILATOR_ROOT
VERILATOR := $(VERILATOR_ROOT)/bin/verilator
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
SIM_DIR ?= $(SIM_NAME)-sim
# Per-test log, kept in the build directory so make clean removes it
TEST_LOG = $(SIM_DIR)/$(UVM_TEST).log
COMPILE_ARGS += --output-groups $(NPROC) -DUVM_NO_DPI
COMPILE_ARGS += --prefix $(SIM_NAME) -o $(SIM_NAME)
COMPILE_ARGS += $(addprefix +incdir+, $(VERILOG_INCLUDE_DIRS))
EXTRA_ARGS += --timescale 1ns/1ps --error-limit 100 --trace --threads $(NPROC)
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
	$(SIM_DIR)/$(SIM_NAME) +UVM_TESTNAME=$(UVM_TEST) | tee $(TEST_LOG)
	@grep "^UVM_ERROR\s*:\s*0$$" $(TEST_LOG) -q
	@grep "^UVM_FATAL\s*:\s*0$$" $(TEST_LOG) -q

run_all_tests: $(SIM_DIR)/$(SIM_NAME)
	@for test in $(TESTS); do \
	  echo "Running $$test..."; \
	  $(MAKE) --no-print-directory run_test UVM_TEST=$$test || exit 1; \
	done

simulate: $(SIM_DIR)/$(SIM_NAME).mk $(SIM_DIR)/$(SIM_NAME)
	$(SIM_DIR)/$(SIM_NAME) +UVM_TESTNAME=$(UVM_TEST) | tee $(TEST_LOG)
	@grep "^UVM_ERROR\\s*:\\s*0$$" $(TEST_LOG) -q
	@grep "^UVM_FATAL\\s*:\\s*0$$" $(TEST_LOG) -q

clean:
	rm -rf simv*.daidir csrc
	rm -rf csrc* simv*
	rm -rf $(SIM_DIR)


.PHONY: simulate clean run_test run_all_tests
