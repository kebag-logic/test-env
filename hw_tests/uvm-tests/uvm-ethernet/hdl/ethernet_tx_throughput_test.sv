/**
 * @file ethernet_tx_throughput_test.sv
 * @brief UVM test for verifying Ethernet TX throughput
 *
 * This file defines a test class that drives Ethernet traffic to the DUT
 * and monitors throughput.The test ensures the expected number of packets are received,
 * and it raises a timeout error if not all packets are processed.
 *
 * @author Oguz Kahraman
 * @version 1.0
 * @date 2025-05-29
 * @copyright Kebag Logic
 */

`ifndef ETHERNET_TX_THROUGHPUT_TEST_SV
`define ETHERNET_TX_THROUGHPUT_TEST_SV
 /**
 * @class ethernet_tx_throughput_test
 * @extends ethernet_base_test
 * @brief UVM test class for measuring Ethernet TX throughput.
 *
 * Inherits from `ethernet_base_test`. It starts a reset sequence followed by an
 * Ethernet sequence. The number of packets to send and expected receive count are
 * configured. It uses an event to detect TX completion and handles test timeout
 * if RX doesn't complete in time.
 */
class ethernet_tx_throughput_test extends ethernet_base_test;
  /// UVM factory registration macro
  `uvm_component_utils(ethernet_tx_throughput_test);

  /// Ethernet sequence instance
  ethernet_sequence seq;
  /// Reset sequence instance
  reset_sequence reset_seq;

  /**
   * @brief Constructor
   * @param name Component instance name
   * @param parent Parent UVM component
   */
  function new(string name = "ethernet_tx_throughput_test", uvm_component parent = null);
    super.new(name,parent);
  endfunction : new

  /**
   * @brief UVM build phase to construct and configure the test components.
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
   * @brief Run phase: reset, run sequence, wait for TX completion or timeout
   */
  task run_phase(uvm_phase phase);
    phase.raise_objection(this);
    /// Apply initial reset
    reset_seq.start(null);
    /// Configure and start the test sequence
    seq.num_pkt = 200;
    env.tx_scoreboard.expected_pkt_count = seq.num_pkt;
    seq.is_jumbo = 0;
    `uvm_info("RUN_PHASE", $sformatf("Starting sequence with %0d packets.",seq.num_pkt), UVM_LOW)
    seq.start(env.eth_tx_agent.tx_sequencer);

    /// Wait for expected events or timeout
    fork
      begin
        env.tx_scoreboard.pkt_received_event.wait_on();
      end
      begin
        #1000us;
        `uvm_error("TIMEOUT", "Test timeout: not all packets were processed.");
      end
    join_any
    disable fork;
    
    env.tx_scoreboard.pkt_received_event.reset();
    phase.drop_objection(this);
  endtask : run_phase

endclass : ethernet_tx_throughput_test

`endif // ETHERNET_TX_THROUGHPUT_TEST_SV

