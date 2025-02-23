#!/bin/bash

function execute_uvm_tests() {
	# Check if UVM_HOME exists
	echo "First prepare docker"	
	./hw_tests/tools/create-docker-verilator.sh

	echo "Executing uvm-tests"
	cd  ./hw_tests/uvm-tests/
	make
	cd -
}


# For now only this
execute_uvm_tests
