/**
 * @file ethernet_short_frame_test.sv
 * @brief UVM test for transmitting and verifying short Ethernet frames.
 *
 * This test case sends a series of short Ethernet frames, including invalid ones,
 * to the DUT and monitors if the system processes them correctly.
 *
 * @author Oguz Kahraman
 * @version 1.0
 * @date 2025-05-29
 * @copyright Kebag Logic
 */

`ifndef ETHERNET_SHORT_FRAME_TEST_SV
`define ETHERNET_SHORT_FRAME_TEST_SV
/**
 * @class ethernet_short_frame_test
 * @extends ethernet_base_test
 * @brief Sends invalid, short Ethernet frames and verifies their handling.
 *
 * The test sends two batches of short frames. It includes reset handling and
 * synchronization with the scoreboard and monitor to ensure correct packet processing.
 */
class ethernet_short_frame_test extends ethernet_base_test;
  /// UVM factory registration macro
  `uvm_component_utils(ethernet_short_frame_test);

  /// Packet generation sequence
  ethernet_sequence seq;
  /// DUT reset sequence
  reset_sequence reset_seq;

  /**
   * @brief Constructor
   * @param name Component instance name
   * @param parent Parent UVM component
   */
  function new(string name = "ethernet_short_frame_test", uvm_component parent = null);
    super.new(name,parent);
  endfunction : new

  /**
   * @brief Build phase - creates the packet and reset sequences.
   * @param phase Current UVM phase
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

  /*
   * @brief Main test procedure.
   *
   * Executes two batches of invalid short Ethernet frames. Synchronizes on events
   * from the scoreboard and MAC status monitor. If the events do not occur within
   * 50us, a timeout error is triggered.
   */
  task run_phase(uvm_phase phase);
    phase.raise_objection(this);
    /// Start DUT reset
    reset_seq.start(null);

    /// Configure and start the test sequence
    seq.num_pkt = 20;
    env.tx_scoreboard.expected_pkt_count = seq.num_pkt;
    env.mac_status_mon.expected_rx_count = seq.num_pkt;
    seq.is_invalid_frame = 1;
    seq.is_jumbo = 0;
    `uvm_info("RUN_PHASE", $sformatf("Starting sequence with %0d packets.",seq.num_pkt), UVM_LOW)
    seq.start(env.eth_tx_agent.tx_sequencer);
    seq.start(env.eth_rx_agent.rx_sequencer);
    
    /// Wait for expected events or timeout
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
    env.tx_scoreboard.pkt_received_event.reset();
    env.mac_status_mon.rx_done_event.reset();
    /// Second batch
    /// Reset DUT again
    reset_seq.start(null);

    /// Configure and start the test sequence
    seq.num_pkt = 30;
    env.tx_scoreboard.expected_pkt_count = seq.num_pkt;
    env.mac_status_mon.expected_rx_count = seq.num_pkt;
    `uvm_info("RUN_PHASE", $sformatf("Starting sequence with %0d packets.",seq.num_pkt), UVM_LOW)
    seq.start(env.eth_tx_agent.tx_sequencer);
    seq.start(env.eth_rx_agent.rx_sequencer);
    /// Wait for expected events or timeout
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
    env.tx_scoreboard.pkt_received_event.reset();
    env.mac_status_mon.rx_done_event.reset();
    phase.drop_objection(this);
  endtask : run_phase

endclass : ethernet_short_frame_test

`endif // ETHERNET_SHORT_FRAME_TEST_SV

