`ifndef INTER_FRAME_RESET_TEST_SV
`define INTER_FRAME_RESET_TEST_SV
class inter_frame_reset_test extends ethernet_base_test;
  `uvm_component_utils(inter_frame_reset_test);

  ethernet_sequence seq;
  reset_sequence reset_seq;

  function new(string name = "inter_frame_reset_test", uvm_component parent = null);
    super.new(name,parent);
  endfunction : new

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    // Create the sequence
    seq = ethernet_sequence::type_id::create("seq");
    if(seq == null)
      `uvm_fatal("TEST", "there is no seq..");
    reset_seq = reset_sequence::type_id::create("reset_seq");
    if(reset_seq == null)
      `uvm_fatal("TEST", "there is no reset_seq..");
  endfunction : build_phase

  task run_phase(uvm_phase phase);
    phase.raise_objection(this);
    reset_seq.start(null);
    seq.num_pkt = 3;
    `uvm_info("RUN_PHASE", $sformatf("Starting sequence with %0d packets.",seq.num_pkt), UVM_LOW)
    seq.start(env.eth_tx_agent.sequencer);
    #30us;
    reset_seq.start(null);
    #100ns;

    seq.num_pkt = 5;
    `uvm_info("RUN_PHASE", $sformatf("Starting sequence with %0d packets.",seq.num_pkt), UVM_LOW)
    seq.start(env.eth_tx_agent.sequencer);
    // TODO: better solution
    #50us;
    phase.drop_objection(this);
  endtask : run_phase

endclass : inter_frame_reset_test

`endif // INTER_FRAME_RESET_TEST_SV

