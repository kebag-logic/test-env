`ifndef ETHERNET_SHORT_FRAME_TEST_SV
`define ETHERNET_SHORT_FRAME_TEST_SV
class ethernet_short_frame_test extends ethernet_base_test;
  `uvm_component_utils(ethernet_short_frame_test);

  ethernet_sequence seq;
  reset_sequence reset_seq;

  function new(string name = "ethernet_short_frame_test", uvm_component parent = null);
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
    seq.num_pkt = 20;
    env.rx_scoreboard.expected_pkt_count = seq.num_pkt;
    seq.is_invalid_frame = 1;
    seq.is_jumbo = 0;
    `uvm_info("RUN_PHASE", $sformatf("Starting sequence with %0d packets.",seq.num_pkt), UVM_LOW)
    seq.start(env.eth_tx_agent.sequencer);
    env.rx_scoreboard.pkt_received_event.wait_on();
    env.rx_scoreboard.pkt_received_event.reset();
    reset_seq.start(null);


    seq.num_pkt = 30;
    env.rx_scoreboard.expected_pkt_count = seq.num_pkt;
    `uvm_info("RUN_PHASE", $sformatf("Starting sequence with %0d packets.",seq.num_pkt), UVM_LOW)
    seq.start(env.eth_tx_agent.sequencer);
    env.rx_scoreboard.pkt_received_event.wait_on();
    phase.drop_objection(this);
  endtask : run_phase

endclass : ethernet_short_frame_test

`endif // ETHERNET_SHORT_FRAME_TEST_SV

