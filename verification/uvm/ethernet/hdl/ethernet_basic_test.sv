/**
 * @file ethernet_basic_test.sv
 * @brief UVM test class for basic packet transmit and receive.
 *
 * This test scenario resets the DUT and uses both the RX and TX sequencers
 * to send and receive 5 packets. It verifies packet integrity through the
 * TX scoreboard and MAC status monitor.
 *
 * @author Oguz Kahraman
 * @version 1.0
 * @date 2025-05-29
 * @copyright Kebag Logic
 */

`ifndef ETHERNET_BASIC_TEST_SV
`define ETHERNET_BASIC_TEST_SV

/**
 * @class ethernet_basic_test
 * @extends ethernet_base_test
 * @brief Concrete UVM test for basic TX/RX packet functionality.
 */
class ethernet_basic_test extends ethernet_base_test;
  /// UVM factory registration macro
  `uvm_component_utils(ethernet_basic_test);

  /// Packet generation sequence
  ethernet_sequence seq;

  /// DUT reset sequence
  reset_sequence reset_seq;

  /**
   * @brief Constructor
   * @param name Component instance name
   * @param parent Parent UVM component
   */
  function new(string name = "ethernet_basic_test", uvm_component parent = null);
    super.new(name,parent);
  endfunction : new

  /**
   * @brief Build phase - creates the packet and reset sequences.
   * @param phase Current UVM phase
   */
  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    /// Create the packet sequence
    seq = ethernet_sequence::type_id::create("seq");
    if(seq == null)
      `uvm_fatal("TEST", "tehere is no seq..");
    /// Create the reset sequence
    reset_seq = reset_sequence::type_id::create("reset_seq");
    if(reset_seq == null)
      `uvm_fatal("TEST", "tehere is no reset_seq..");
  endfunction : build_phase

  /**
   * @brief Run phase - executes the reset and test sequences and waits for completion.
   * @param phase Current UVM phase
   */
  task run_phase(uvm_phase phase);
    phase.raise_objection(this);
    /// Start DUT reset
    reset_seq.start(null);

    /// Configure and start the test sequence
    seq.num_pkt = 5;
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
    disable fork;

    env.tx_scoreboard.pkt_received_event.reset();
    env.mac_status_mon.rx_done_event.reset();
    phase.drop_objection(this);
  endtask : run_phase

endclass : ethernet_basic_test

`endif // ETHERNET_BASIC_TEST_SV

