all: uvm-tests-all


include makefile.mk

.PHONY: uvm-tests $(uvm_tests_list)

uvm-tests-all: $(uvm_tests_list)
	@echo target is $@
	#$(MAKE) -C uvm-tests

# By default the entry will go on the home directory
$(uvm_tests_list):%:
	 ../tools/exec-docker-verilator.sh "$(MAKE) -C uvm-tests/$@/"
