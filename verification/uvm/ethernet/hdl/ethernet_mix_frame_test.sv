/**
 * @file ethernet_mix_frame_test.sv
 * @brief UVM test class for sending and receiving a mix of Ethernet frames.
 *
 * This test dynamically generates a random number of packets (1 to 100), 
 * each of which may be a jumbo frame or a malformed frame. The test also 
 * randomizes the Inter-Frame Gap (IFG) value using a virtual interface.
 *
 * For each packet:
 * - A reset is applied initially.
 * - Packet properties such as jumbo status, malformed status, and IFG are randomized.
 * - The test monitors and verifies packet integrity using a scoreboard and status monitor.
 *
 * @author Oguz Kahraman
 * @version 1.0
 * @date 2025-05-29
 * @copyright Kebag Logic
 */

`ifndef ETHERNET_MIX_FRAME_TEST_SV
`define ETHERNET_MIX_FRAME_TEST_SV

/**
 * @class ethernet_mix_frame_test
 * @extends ethernet_base_test
 * @brief UVM test class for mixed frame TX/RX using ethernet_base_test as base.
 *
 * Extends the base test and creates two sequences:
 * - `reset_sequence` to reset the DUT,
 * - `ethernet_sequence` to generate and drive various types of Ethernet packets.
 *
 * Each packet may randomly be a jumbo frame or a malformed frame. The IFG (inter-frame gap)
 * is randomized per packet via the `mac_ctrl_if` virtual interface.
 * Scoreboard and monitor events are used to verify correct packet transmission and reception.
 */
class ethernet_mix_frame_test extends ethernet_base_test;
  /// UVM factory registration macro
  `uvm_component_utils(ethernet_mix_frame_test);

  /// Packet generation sequence
  ethernet_sequence seq;
  /// DUT reset sequence
  reset_sequence reset_seq;
  /// Virtual interface to configure MAC control parameters (e.g., IFG).
  virtual mac_ctrl_if mac_ctrl_vif;
   /// Number of packets to be sent in the test.
  int packet_number;
  /// Configurable Inter-Frame Gap value to be randomized per packet.
  int cfg_ifg_val;

  /**
   * @brief Constructor
   * @param name Component instance name
   * @param parent Parent UVM component
   */
  function new(string name = "ethernet_mix_frame_test", uvm_component parent = null);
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
    if(!uvm_config_db #(virtual mac_ctrl_if)::get(this, "","mac_ctrl_vif", mac_ctrl_vif))
      `uvm_fatal("TEST",{"Error to get virtual interface :",get_full_name(),".vif"});
  endfunction : build_phase

  /**
   * @brief UVM run phase to execute the randomized test scenario.
   */
  task run_phase(uvm_phase phase);
    phase.raise_objection(this);
    /// Apply initial reset
    reset_seq.start(null);
    /// Generate random number of packets between 1 and 100
    packet_number = $urandom_range(1,100);
    for (int i =0; i< packet_number; i++)begin
      seq.num_pkt = 1;
      /// Update expected packet counts for scoreboard and monitor
      env.tx_scoreboard.expected_pkt_count = seq.num_pkt;
      env.mac_status_mon.expected_rx_count = seq.num_pkt;
      /// Randomize jumbo and malformed flags
      seq.is_jumbo = $urandom_range(0,1);
      `uvm_info("RUN_PHASE", $sformatf("IS JUMBO? %0d .",seq.is_jumbo), UVM_LOW)
      seq.is_malformed = $urandom_range(0,1);
      `uvm_info("RUN_PHASE", $sformatf("IS MALFORMED? %0d .",seq.is_malformed), UVM_LOW)
      /// Randomize Inter-Frame Gap (IFG) and apply through interface
      cfg_ifg_val = $urandom_range(12,100);
      mac_ctrl_vif.cfg_ifg = cfg_ifg_val;
      `uvm_info("RUN_PHASE", $sformatf("CFG_IFG VAL %0d.",cfg_ifg_val), UVM_LOW)
      `uvm_info("RUN_PHASE", $sformatf("Starting sequence with %0d packets.",i), UVM_LOW)
      /// Start sequences for TX and RX paths
      seq.start(env.eth_tx_agent.tx_sequencer);
      seq.start(env.eth_rx_agent.rx_sequencer);

      /// Wait for packet receipt confirmation
      env.tx_scoreboard.pkt_received_event.wait_on();
      env.mac_status_mon.rx_done_event.wait_on();

      /// Reset event flags for next iteration
      env.tx_scoreboard.pkt_received_event.reset();
      env.mac_status_mon.rx_done_event.reset();
    end
    phase.drop_objection(this);
  endtask : run_phase

endclass : ethernet_mix_frame_test

`endif // ETHERNET_MIX_FRAME_TEST_SV

