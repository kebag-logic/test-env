/**
 * @file inter_frame_reset_test.sv
 * @brief UVM test for verifying DUT behavior across inter-frame reset conditions
 *
 * This file defines a test class that drives Ethernet traffic to the DUT,
 * performs a reset between packet bursts, and verifies that packet reception
 * continues correctly after the reset.
 *
 * The test ensures correct functionality and robustness of the design under test
 * (DUT) when a reset occurs between transmissions.
 *
 * - First, 3 Ethernet packets are sent and verified.
 * - A reset is applied.
 * - Then, 5 more Ethernet packets are sent and verified.
 *
 * Timeout handling is included to detect test failures where packets are not fully processed.
 *
 * @author Oguz Kahraman
 * @version 1.0
 * @date 2025-05-29
 * @copyright Kebag Logic
 */
`ifndef INTER_FRAME_RESET_TEST_SV
`define INTER_FRAME_RESET_TEST_SV
/**
 * @class inter_frame_reset_test
 * @extends ethernet_base_test
 * @brief A UVM test that inserts a reset between two Ethernet packet bursts.
 *
 * This test extends the `ethernet_base_test` and verifies that the design
 * under test (DUT) behaves correctly when a reset occurs between two sets
 * of Ethernet packets.
 *
 * The test performs the following steps:
 * - Sends 3 Ethernet packets.
 * - Waits for all packets to be received and processed.
 * - Issues a reset.
 * - Sends 5 additional Ethernet packets.
 * - Waits for all packets to be received and processed.
 *
 * The test includes timeout handling to detect if packet processing hangs.
 */
class inter_frame_reset_test extends ethernet_base_test;
  /// UVM factory registration macro
  `uvm_component_utils(inter_frame_reset_test);

  /// Ethernet sequence for transmitting and receiving Ethernet frames.
  ethernet_sequence seq;
  /// Reset sequence to apply reset between transmissions.
  reset_sequence reset_seq;

  /**
   * @brief Constructor
   * @param name Component instance name
   * @param parent Parent component
   */
  function new(string name = "inter_frame_reset_test", uvm_component parent = null);
    super.new(name,parent);
  endfunction : new

  /**
   * @brief UVM build phase
   *
   * Instantiates the `ethernet_sequence` and `reset_sequence`.
   */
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

  /**
   * @brief UVM run phase
   *
   * Runs the test scenario:
   * - Sends 3 packets, verifies reception.
   * - Applies reset.
   * - Sends 5 more packets, verifies reception.
   */
  task run_phase(uvm_phase phase);
    phase.raise_objection(this);
    /// Apply initial reset
    reset_seq.start(null);
    /// First packet burst
    seq.num_pkt = 3;
    env.tx_scoreboard.expected_pkt_count = seq.num_pkt;
    env.mac_status_mon.expected_rx_count = seq.num_pkt;
    `uvm_info("RUN_PHASE", $sformatf("Starting sequence with %0d packets.",seq.num_pkt), UVM_LOW)
    seq.start(env.eth_tx_agent.tx_sequencer);
    seq.start(env.eth_rx_agent.rx_sequencer);
    
    // Wait for completion or timeout
    fork
      begin
        env.tx_scoreboard.pkt_received_event.wait_on();
        env.mac_status_mon.rx_done_event.wait_on();
      end
      begin
        #50us;
        `uvm_error("TIMEOUT", "Test timeout: not all packets were processed.");
      end
    join_any
    disable fork;

    // Apply reset
    env.tx_scoreboard.pkt_received_event.reset();
    env.mac_status_mon.rx_done_event.reset();

    /// Let in-flight frames reach the scoreboards before flushing the DUT
    wait_scoreboards_idle();
    reset_seq.start(null);

    // Second packet burst
    seq.num_pkt = 5;
    env.tx_scoreboard.expected_pkt_count = seq.num_pkt;
    env.mac_status_mon.expected_rx_count = seq.num_pkt;
    `uvm_info("RUN_PHASE", $sformatf("Starting sequence with %0d packets.",seq.num_pkt), UVM_LOW)
    seq.start(env.eth_tx_agent.tx_sequencer);
    seq.start(env.eth_rx_agent.rx_sequencer);

    // Wait for completion or timeout
    fork
      begin
        env.tx_scoreboard.pkt_received_event.wait_on();
        env.mac_status_mon.rx_done_event.wait_on();
      end
      begin
        #50us;
        `uvm_error("TIMEOUT", "Test timeout: not all packets were processed.");
      end
    join_any
    disable fork;

    env.tx_scoreboard.pkt_received_event.reset();
    env.mac_status_mon.rx_done_event.reset();
    phase.drop_objection(this);
  endtask : run_phase

endclass : inter_frame_reset_test

`endif // INTER_FRAME_RESET_TEST_SV

