`ifndef ETHERNET_BASIC_TEST_SV
`define ETHERNET_BASIC_TEST_SV
class ethernet_basic_test extends ethernet_base_test;
  `uvm_component_utils(ethernet_basic_test);

  ethernet_sequence seq;

  function new(string name = "ethernet_basic_test", uvm_component parent = null);
    super.new(name,parent);
    `uvm_info("TEST", "Basic test object created.", UVM_MEDIUM);
  endfunction : new

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    // Create the sequence
    seq = ethernet_sequence::type_id::create("seq");
    if(seq == null)
    `uvm_fatal("TEST", "tehere is no seq..");
    `uvm_info("TEST", "end of build phase", UVM_MEDIUM);
  endfunction : build_phase

  task run_phase(uvm_phase phase);
    phase.raise_objection(this);  
    `uvm_info("TEST", "In run_phase", UVM_MEDIUM);
    seq.num_pkt = 5;
    `uvm_info("RUN_PHASE", $sformatf("Starting sequence with %d packets.",seq.num_pkt), UVM_LOW)
    seq.start(env.sequencer);
    // TODO: better solution
    #25us;
    phase.drop_objection(this);
  endtask : run_phase

endclass : ethernet_basic_test

`endif 

