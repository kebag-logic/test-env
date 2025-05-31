`include "uvm_pkg.sv"
import uvm_pkg::*;

class elaboration_test extends uvm_test;
  `uvm_component_utils(elaboration_test)

  // Constructor
  function new(string name = "elaboration_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  // Build Phase
  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    `uvm_info("elaboration_test", "Build phase completed", UVM_LOW);
  endfunction : build_phase

  virtual function void end_of_elaboration_phase(uvm_phase phase);
    super.end_of_elaboration_phase(phase);
    `uvm_info("elaboration_test", "End of elaboration phase - performing final checks", UVM_MEDIUM)
    print();
  endfunction

  // Run Phase
  task run_phase(uvm_phase phase);
    phase.raise_objection(this);
    `uvm_info("elaboration_test", "Running elaboration test", UVM_LOW);
    #1000;
    phase.drop_objection(this);
  endtask : run_phase
endclass : elaboration_test
