`include "ethernet_env.sv"

`ifndef ETHERNET_BASE_TEST_SV
`define ETHERNET_BASE_TEST_SV
class ethernet_base_test extends uvm_test;
  `uvm_component_utils(ethernet_base_test);

  ethernet_env env;

  function new(string name = "ethernet_base_test", uvm_component parent=null);
    super.new(name,parent);
  endfunction : new

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    // Create the env
    env = ethernet_env::type_id::create("env",this);
    if(env == null)begin
      `uvm_fatal("TEST", "Environment or sequencer is null!");
    end
  endfunction : build_phase

  virtual function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
  endfunction : connect_phase

  // virtual function void end_of_elaboration();
  //   print();
  // endfunction : end_of_elaboration

endclass : ethernet_base_test

`endif 
