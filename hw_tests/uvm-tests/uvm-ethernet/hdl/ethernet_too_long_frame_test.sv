`ifndef ETHERNET_TOO_LONG_FRAME_TEST_SV
`define ETHERNET_TOO_LONG_FRAME_TEST_SV

class ethernet_too_long_frame_test extends ethernet_short_frame_test;
`uvm_component_utils(ethernet_too_long_frame_test);

function new(string name = "ethernet_too_long_frame_test", uvm_component parent = null);
  super.new(name, parent);
endfunction : new

task run_phase(uvm_phase phase);
  phase.raise_objection(this);
  reset_seq.start(null);

  // First batch of jumbo packets
  seq.num_pkt = 10;
  seq.is_invalid_frame = 1;
  seq.is_jumbo = 1;
  env.rx_scoreboard.expected_pkt_count = seq.num_pkt;
  `uvm_info("RUN_PHASE", $sformatf("Starting JUMBO sequence with %0d packets.", seq.num_pkt), UVM_LOW)
  seq.start(env.eth_tx_agent.sequencer);
  env.rx_scoreboard.pkt_received_event.wait_on();
  env.rx_scoreboard.pkt_received_event.reset();

  reset_seq.start(null);

  // Second batch of jumbo packets
  seq.num_pkt = 15;
  env.rx_scoreboard.expected_pkt_count = seq.num_pkt;
  `uvm_info("RUN_PHASE", $sformatf("Starting JUMBO sequence with %0d packets.", seq.num_pkt), UVM_LOW)
  seq.start(env.eth_tx_agent.sequencer);
  env.rx_scoreboard.pkt_received_event.wait_on();

  phase.drop_objection(this);
endtask : run_phase

endclass : ethernet_too_long_frame_test

`endif // ETHERNET_TOO_LONG_FRAME_TEST_SV