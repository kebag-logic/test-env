all: simulate

NPROC = $(shell nproc)
# Simulation threads: 4, or fewer on smaller machines. More threads than CPUs makes Verilator
# threads spin-wait on each other, which slows the simulation down by orders of magnitude
THREADS ?= $(shell [ $(NPROC) -lt 4 ] && echo $(NPROC) || echo 4)

# -------------------------------------
# Testbench setup
# -------------------------------------
VERILATOR := verilator
ifdef VERILATOR_ROOT
VERILATOR := $(VERILATOR_ROOT)/bin/verilator
endif

UVM_ROOT = ${UVM_HOME}
UVM_TEST ?= mem_wr_rd_test

VERILOG_DEFINE_FILES = ${UVM_ROOT}/uvm.sv ./hdl/tbench_top.sv ./hdl/design.sv
VERILOG_INCLUDE_DIRS = hdl ${UVM_ROOT}

# -------------------------------------
# Compilation/simulation configuration
# -------------------------------------
SIM_NAME ?= mem_tb
SIM_DIR ?= $(SIM_NAME)-sim
# Per-test log, kept in the build directory so make clean removes it
TEST_LOG = $(SIM_DIR)/$(UVM_TEST).log
COMPILE_ARGS += --output-groups $(NPROC) -DUVM_NO_DPI
COMPILE_ARGS += --prefix $(SIM_NAME) -o $(SIM_NAME)
COMPILE_ARGS += $(addprefix +incdir+, $(VERILOG_INCLUDE_DIRS))
EXTRA_ARGS += --timescale 1ns/1ps --error-limit 100 --trace --threads $(THREADS)
WARNING_ARGS += -Wno-lint \
	-Wno-style \
	-Wno-SYMRSVDWORD \
	-Wno-IGNOREDRETURN \
	-Wno-ZERODLY

# -------------------------------------
# Make UVM test with Verilator
# -------------------------------------
$(SIM_DIR)/$(SIM_NAME).mk: $(wildcard hdl/*.sv)
	$(VERILATOR) --cc --exe --main --timing -Mdir $(SIM_DIR) \
	${COMPILE_ARGS} ${EXTRA_ARGS} \
	${VERILOG_DEFINE_FILES} \
	${WARNING_ARGS}

$(SIM_DIR)/$(SIM_NAME): $(SIM_DIR)/$(SIM_NAME).mk
	$(MAKE) -j${NPROC} -C $(SIM_DIR) $(BUILD_ARGS) -f $(SIM_NAME).mk

simulate: $(SIM_DIR)/$(SIM_NAME).mk $(SIM_DIR)/$(SIM_NAME)
	$(SIM_DIR)/$(SIM_NAME) +UVM_TESTNAME=$(UVM_TEST) | tee $(TEST_LOG)
	@grep "^UVM_ERROR\\s*:\\s*0$$" $(TEST_LOG) -q
	@grep "^UVM_FATAL\\s*:\\s*0$$" $(TEST_LOG) -q

clean:
	rm -rf simv*.daidir csrc
	rm -rf csrc* simv*
	rm -rf $(SIM_DIR)


.PHONY: simulate clean
