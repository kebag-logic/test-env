/**
 * @file ethernet_jumbo_frame_test.sv
 * @brief UVM test class to verify jumbo frame transmission and reception.
 *
 * This test resets the DUT, then uses both RX and TX sequencers to send and receive
 * a specified number of jumbo packets (first 3, then 5). Packet integrity and
 * reception counts are verified using the TX scoreboard and MAC status monitor.
 * The test includes waiting for packet reception completion or timing out if packets
 * are not processed in time.
 *
 * Test steps:
 * 1. Reset DUT using a reset sequence.
 * 2. Send and receive 3 jumbo packets.
 * 3. Wait for TX scoreboard and MAC monitor confirmation.
 * 4. Reset DUT again.
 * 5. Send and receive 5 jumbo packets.
 * 6. Wait for completion or timeout.
 *
 * @author Oguz Kahraman
 * @version 1.0
 * @date 2025-05-29
 * @copyright Kebag Logic
 */

`ifndef ETHERNET_JUMBO_FRAME_TEST_SV
`define ETHERNET_JUMBO_FRAME_TEST_SV

/**
 * @class ethernet_jumbo_frame_test
 * @extends ethernet_base_test
 * @brief UVM test class for jumbo frame TX/RX using ethernet_base_test as base.
 *
 * Extends the base test and creates two sequences:
 * - `reset_sequence` to reset the DUT,
 * - `ethernet_sequence` to generate and drive jumbo packet traffic.
 *
 * The test synchronizes with scoreboard and monitor events to ensure packet processing.
 */
class ethernet_jumbo_frame_test extends ethernet_base_test;
  /// UVM factory registration macro
  `uvm_component_utils(ethernet_jumbo_frame_test);

  /// Packet generation sequence
  ethernet_sequence seq;
  /// DUT reset sequence
  reset_sequence reset_seq;

  /**
   * @brief Constructor
   * @param name Component instance name
   * @param parent Parent UVM component
   */
  function new(string name = "ethernet_jumbo_frame_test", uvm_component parent = null);
    super.new(name,parent);
  endfunction : new

  /**
   * @brief Build phase to create the sequences.
   * 
   * Creates:
   * - ethernet_sequence instance for jumbo packets,
   * - reset_sequence instance for DUT reset.
   * 
   * Fatal errors occur if sequences cannot be created.
   * 
   * @param phase The current UVM phase handle.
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
   * @brief Run phase to execute test sequences.
   *
   * This task:
   * - Raises objection to keep simulation running.
   * - Runs a reset sequence to initialize DUT.
   * - Sends 3 jumbo packets via TX and RX sequencers, waits for scoreboard and MAC monitor events.
   * - If timeout occurs before completion, logs error.
   * - Resets the DUT again.
   * - Sends 5 jumbo packets with the same verification and timeout mechanism.
   * - Drops objection to allow simulation to complete.
   *
   * @param phase The current UVM phase handle.
   */
  task run_phase(uvm_phase phase);
    phase.raise_objection(this);
    /// Initial DUT reset
    reset_seq.start(null);

    /// Configure and start the test sequence
    seq.num_pkt = 3;
    env.tx_scoreboard.expected_pkt_count = seq.num_pkt;
    env.mac_status_mon.expected_rx_count = seq.num_pkt;
    seq.is_jumbo = 1;
    `uvm_info("RUN_PHASE", $sformatf("Starting sequence with %0d packets.",seq.num_pkt), UVM_LOW)
    seq.start(env.eth_tx_agent.tx_sequencer);
    seq.start(env.eth_rx_agent.rx_sequencer);

    // Wait for packets to be processed or timeout after 500us
    fork
      begin
        env.tx_scoreboard.pkt_received_event.wait_on();
        env.mac_status_mon.rx_done_event.wait_on();
      end
      begin
        /// It should be big enough for total (3+5) packets transmission due to the fact join_any.
        #500us;
        `uvm_error("TIMEOUT", "Test timeout: not all packets were processed.");
      end
    join_any

    env.tx_scoreboard.pkt_received_event.reset();
    env.mac_status_mon.rx_done_event.reset();

    /// Reset DUT again before next phase
    reset_seq.start(null);

    /// Configure and start sequence for 5 jumbo packets
    seq.num_pkt = 5;
    env.tx_scoreboard.expected_pkt_count = seq.num_pkt;
    env.mac_status_mon.expected_rx_count = seq.num_pkt;
    `uvm_info("RUN_PHASE", $sformatf("Starting sequence with %0d packets.",seq.num_pkt), UVM_LOW)
    seq.start(env.eth_tx_agent.tx_sequencer);
    seq.start(env.eth_rx_agent.rx_sequencer);
    /// Wait for packets or timeout after 750us
    fork
      begin
        env.tx_scoreboard.pkt_received_event.wait_on();
        env.mac_status_mon.rx_done_event.wait_on();
      end
      begin
        /// It should be big enough for total (3+5) packets transmission due to the fact join_any.
        #750us;
        `uvm_error("TIMEOUT", "Test timeout: not all packets were processed.");
      end
    join_any

    env.tx_scoreboard.pkt_received_event.reset();
    env.mac_status_mon.rx_done_event.reset();
    phase.drop_objection(this);
  endtask : run_phase

endclass : ethernet_jumbo_frame_test

`endif // ETHERNET_JUMBO_FRAME_TEST_SV

