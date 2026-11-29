/**
 * @file ethernet_too_long_frame_test.sv
 * @brief UVM test for transmitting and verifying too long Ethernet frames (>9000).
 *
 * This test case sends oversized (jumbo) Ethernet frames to the DUT and monitors,
 * its behavior to ensure it properly detects and processes the frames.
 *
 * @author Oguz Kahraman
 * @version 1.0
 * @date 2025-05-29
 * @copyright Kebag Logic
 */
`ifndef ETHERNET_TOO_LONG_FRAME_TEST_SV
`define ETHERNET_TOO_LONG_FRAME_TEST_SV

 /*
 * @class ethernet_too_long_frame_test
 * @extends ethernet_short_frame_test
 * @brief Sends invalid jumbo Ethernet frames and checks the system response.
 *
 * This test inherits from ethernet_short_frame_test and overrides the run_phase
 * to generate jumbo frames (greater than the standard MTU). Used to test boundary
 * conditions and robustness of the DUT.
 */
class ethernet_too_long_frame_test extends ethernet_short_frame_test;
/// UVM factory registration macro
`uvm_component_utils(ethernet_too_long_frame_test);

/*
 * @brief Constructor for ethernet_too_long_frame_test
 * @param name Component instance name
 * @param parent Parent component
 */
function new(string name = "ethernet_too_long_frame_test", uvm_component parent = null);
  super.new(name, parent);
endfunction : new

 /*
  * @brief Main test procedure.
  *
  * Sends two batches of jumbo packets(over 9000 bytes) with reset in between. Each batch waits
  * for packet receipt confirmation using events.
  */
task run_phase(uvm_phase phase);
  phase.raise_objection(this);
  /// Start DUT reset
  reset_seq.start(null);

  /// First batch of jumbo packets (>9000)
  seq.num_pkt = 10;
  seq.is_invalid_frame = 1;
  seq.is_jumbo = 1;
  env.tx_scoreboard.expected_pkt_count = seq.num_pkt;
  env.mac_status_mon.expected_rx_count = seq.num_pkt;
  `uvm_info("RUN_PHASE", $sformatf("Starting JUMBO sequence with %0d packets.", seq.num_pkt),
              UVM_LOW);
  seq.start(env.eth_tx_agent.tx_sequencer);
  seq.start(env.eth_rx_agent.rx_sequencer);

  /// Wait for expected events
  env.tx_scoreboard.pkt_received_event.wait_on();
  env.mac_status_mon.rx_done_event.wait_on();

  /// Wait for reset
  env.tx_scoreboard.pkt_received_event.reset();
  env.mac_status_mon.rx_done_event.reset();

  /// Wait for packets complition
  #(seq.num_pkt * 1us);

  /// Reset DUT again
  /// Let in-flight frames reach the scoreboards before flushing the DUT
  wait_scoreboards_idle();
  reset_seq.start(null);

  /// Second batch of jumbo packets
  seq.num_pkt = 15;
  env.tx_scoreboard.expected_pkt_count = seq.num_pkt;
  env.mac_status_mon.expected_rx_count = seq.num_pkt;
  `uvm_info("RUN_PHASE", $sformatf("Starting JUMBO sequence with %0d packets.", seq.num_pkt),
              UVM_LOW);
  seq.start(env.eth_tx_agent.tx_sequencer);
  seq.start(env.eth_rx_agent.rx_sequencer);

  /// Wait for expected events
  env.tx_scoreboard.pkt_received_event.wait_on();
  env.mac_status_mon.rx_done_event.wait_on();

  env.tx_scoreboard.pkt_received_event.reset();
  env.mac_status_mon.rx_done_event.reset();

  phase.drop_objection(this);
endtask : run_phase

endclass : ethernet_too_long_frame_test

`endif // ETHERNET_TOO_LONG_FRAME_TEST_SV