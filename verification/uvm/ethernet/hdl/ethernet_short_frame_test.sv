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
 * The test sends two batches of short frames. On TX the DUT must pad them to the minimum
 * size. On RX they carry a valid FCS and the MAC must drop them for their length: the test
 * fails if `rx_fifo_good_frame` pulses for any of them.
 */
class ethernet_short_frame_test extends ethernet_base_test;
  /// UVM factory registration macro
  `uvm_component_utils(ethernet_short_frame_test);

  /// Packet generation sequence
  ethernet_sequence seq;
  /// DUT reset sequence
  reset_sequence reset_seq;
  /// MAC good RX frame count at the start of the current batch
  int good_before;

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
    good_before = env.mac_status_mon.good_rx_frame;
    /// TX: the DUT pads the runt, so the expected CRC covers the padded payload
    seq.pad_crc_payload = 1;
    seq.start(env.eth_tx_agent.tx_sequencer);
    /// RX: the runt goes on the wire unpadded with a valid FCS, only its length is wrong
    seq.pad_crc_payload = 0;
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
    check_runts_dropped(good_before);
    env.tx_scoreboard.pkt_received_event.reset();
    env.mac_status_mon.rx_done_event.reset();
    /// Second batch
    /// Reset DUT again
    /// Let in-flight frames reach the scoreboards before flushing the DUT
    wait_scoreboards_idle();
    reset_seq.start(null);

    /// Configure and start the test sequence
    seq.num_pkt = 30;
    env.tx_scoreboard.expected_pkt_count = seq.num_pkt;
    env.mac_status_mon.expected_rx_count = seq.num_pkt;
    `uvm_info("RUN_PHASE", $sformatf("Starting sequence with %0d packets.",seq.num_pkt), UVM_LOW)
    good_before = env.mac_status_mon.good_rx_frame;
    /// TX: the DUT pads the runt, so the expected CRC covers the padded payload
    seq.pad_crc_payload = 1;
    seq.start(env.eth_tx_agent.tx_sequencer);
    /// RX: the runt goes on the wire unpadded with a valid FCS, only its length is wrong
    seq.pad_crc_payload = 0;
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
    check_runts_dropped(good_before);
    env.tx_scoreboard.pkt_received_event.reset();
    env.mac_status_mon.rx_done_event.reset();
    phase.drop_objection(this);
  endtask : run_phase

  /**
   * @brief Fails the test if the MAC accepted any RX runt as a good frame.
   * @param good_start MAC good RX frame count before the batch was sent
   */
  function void check_runts_dropped(int good_start);
    int accepted = env.mac_status_mon.good_rx_frame - good_start;
    if (accepted != 0)
      `uvm_error("SHORT_FRAME", $sformatf("MAC accepted %0d RX runt(s) as good frames", accepted))
    else
      `uvm_info("SHORT_FRAME", "MAC dropped all RX runts", UVM_LOW)
  endfunction : check_runts_dropped

endclass : ethernet_short_frame_test

`endif // ETHERNET_SHORT_FRAME_TEST_SV

