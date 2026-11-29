/**
 * @file ethernet_crc_fail_test.sv
 * @brief UVM test class to verify DUT discards malformed packets (CRC failures).
 *
 * This negative test verifies the robustness of the RX path by sending
 * randomly corrupted Ethernet frames with CRC, header, or payload errors.
 * The DUT is expected to drop all malformed packets.
 *
 * Only the RX path is stimulated in this test.
 *
 * @author Oguz Kahraman
 * @version 1.0
 * @date 2025-05-29
 * @copyright Kebag Logic
 */

`ifndef ETHERNET_CRC_FAIL_TEST_SV
`define ETHERNET_CRC_FAIL_TEST_SV

/**
 * @class ethernet_crc_fail_test
 * @extends ethernet_base_test
 * @brief Negative test that sends malformed Ethernet packets and expects DUT to discard them.
 *
 * This test starts with a DUT reset, then generates 20 malformed packets by enabling
 * the `is_malformed` flag in the sequence. Only the RX path is used. The monitor
 * checks that the DUT properly discards all faulty packets and doesn’t forward them.
 */
class ethernet_crc_fail_test extends ethernet_base_test;

  /// UVM factory registration macro
  `uvm_component_utils(ethernet_crc_fail_test);

  /// Packet generation sequence
  ethernet_sequence seq;

  /// DUT reset sequence
  reset_sequence reset_seq;

  /**
   * @brief Constructor
   * @param name Component instance name
   * @param parent Parent UVM component
   */
  function new(string name = "ethernet_crc_fail_test", uvm_component parent = null);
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

  /**
   * @brief Run phase - executes the reset, injects malformed packets, and checks discard behavior.
   * @param phase Current UVM phase
   */
  task run_phase(uvm_phase phase);
    phase.raise_objection(this);
    /// Start DUT reset
    reset_seq.start(null);

    /// Configure and start the test sequence
    seq.num_pkt = 20;
    seq.is_malformed = 1;
    env.mac_status_mon.expected_rx_count = seq.num_pkt;
    `uvm_info("RUN_PHASE", $sformatf("Starting sequence with %0d packets.",seq.num_pkt), UVM_LOW)
    seq.start(env.eth_rx_agent.rx_sequencer);

    /// Wait for expected events or timeout
    fork
      begin
        env.mac_status_mon.rx_done_event.wait_on();
      end
      begin
        #50us;
        `uvm_error("TIMEOUT", "Test timeout: not all packets were processed.");
      end
    join_any
    disable fork;
    phase.drop_objection(this);
  endtask : run_phase

endclass : ethernet_crc_fail_test

`endif // ETHERNET_CRC_FAIL_TEST_SV

