include makefile.mk

.PHONY: uvm-tests $(uvm_tests_list)

define clean-rule-template =
$(1)-clean:
	../tools/exec-docker-verilator.sh "$(MAKE) -C uvm-tests/$(1)/ clean"
endef

all: uvm-tests-all

uvm-tests-all: $(uvm_tests_list)
	@echo target is $@
	#$(MAKE) -C uvm-tests

# By default the entry will go on the home directory
$(uvm_tests_list):%:
	../tools/exec-docker-verilator.sh "$(MAKE) -C uvm-tests/$@/"
	
$(foreach f, $(uvm_tests_list), $(eval $(call clean-rule-template,$(f))))
