/**
 * @file ethernet_env.sv
 * @brief UVM environment class to instantiate and connect Ethernet TX and RX agents, scoreboards, and status monitor.
 *
 * This environment sets up the Ethernet testbench components including:
 * - TX and RX scoreboards for packet checking,
 * - TX and RX agents (driver, sequencer, monitor),
 * - MAC status monitor to observe MAC control interface signals.
 * Usage:
 * - The virtual interface `mac_ctrl_if` must be set through the UVM config DB before simulation start.
 * - Configurable inter-frame gap (IFG) defaults to 12 if not specified.
 *
 * @author Oguz Kahraman
 * @version 1.0
 * @date 2025-05-29
 * @copyright Kebag Logic
 */

`include "ethernet_scoreboard.sv"
`include "mac_status_monitor.sv"
`include "ethernet_tx_agent.sv"
`include "ethernet_rx_agent.sv"
`include "reset_sequence.sv"
`include "parameters.svh"
`ifndef ETHERNET_ENV_SV
`define ETHERNET_ENV_SV

 /**
 * @class ethernet_env
 * @extends uvm_env
 * @brief UVM environment to instantiate and wire Ethernet TX/RX testbench components.
 *
 * The ethernet_env class extends `uvm_env` and encapsulates:
 * - Two Ethernet scoreboards (TX and RX),
 * - TX and RX agents,
 * - A MAC status monitor,
 * - Virtual interface handle to the MAC control signals,
 * - Configuration value for inter-frame gap (IFG).
 *
 * It handles building components, connecting analysis ports, and configuring the MAC interface.
 */
class ethernet_env extends uvm_env;
  /// UVM factory registration macro
  `uvm_component_utils(ethernet_env);

  /// Scoreboard for TX path packet checking
  ethernet_scoreboard tx_scoreboard;
  /// Scoreboard for RX path packet checking
  ethernet_scoreboard rx_scoreboard;
  /// Transmit agent (driver, sequencer, monitor)
  ethernet_tx_agent eth_tx_agent;
  /// Receive agent (driver, sequencer, monitor)
  ethernet_rx_agent eth_rx_agent;
  /// Monitor for MAC control/status signals
  mac_status_monitor mac_status_mon;

  /// Virtual interface to the MAC control signals
  virtual mac_ctrl_if mac_ctrl_vif;
  /// Configurable inter-frame gap value, default is 12 if not set
  int cfg_ifg_val;

  /**
   * @brief Constructor
   * @param name Component instance name
   * @param parent Parent UVM component
   */
  function new(string name, uvm_component parent);
    super.new(name,parent);
  endfunction : new

  /**
   * @brief Build phase for creating subcomponents and retrieving virtual interface.
   *
   * Creates:
   * - TX and RX scoreboards,
   * - TX and RX agents,
   * - MAC status monitor.
   *
   * Also attempts to get the `mac_ctrl_vif` virtual interface from the UVM configuration DB.
   *
   * @param phase The current UVM phase handle.
   */
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    tx_scoreboard = ethernet_scoreboard::type_id::create("tx_scoreboard",this);
    rx_scoreboard = ethernet_scoreboard::type_id::create("rx_scoreboard",this);
    uvm_config_db#(uvm_active_passive_enum)::set(this, "eth_tx_agent", "is_active", UVM_ACTIVE);
    eth_tx_agent = ethernet_tx_agent::type_id::create("eth_tx_agent",this);
    eth_rx_agent = ethernet_rx_agent::type_id::create("eth_rx_agent",this);
    mac_status_mon = mac_status_monitor::type_id::create("mac_status_mon",this);

    if(!uvm_config_db #(virtual mac_ctrl_if)::get(this, "","mac_ctrl_vif", mac_ctrl_vif))
      `uvm_fatal("ETHERNET_ENV",{"Error to get virtual interface :",get_full_name(),".vif"});
  endfunction : build_phase

  /**
   * @brief Connect phase to wire analysis ports and configure MAC control interface.
   *
   * Connects:
   * - TX driver's sequencer port and scoreboard ports,
   * - RX driver's sequencer port and scoreboard ports,
   * - Monitors to respective scoreboards,
   * - Configures MAC control interface signals (TX/RX enable, IFG value).
   *
   * If `cfg_ifg` is not set in the UVM config DB, a default value of 12 is used.
   *
   * @param phase The current UVM phase handle.
   */
  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    // --------------------- TX PATH --------------------- //
    // driver to sequencer
    eth_tx_agent.tx_driver.seq_item_port.connect(eth_tx_agent.tx_sequencer.seq_item_export);
    // driver to scoreboard
    eth_tx_agent.tx_driver.tx_ap.connect(tx_scoreboard.expected_fifo.analysis_export);
    // monitor to scoreboard
    eth_tx_agent.tx_monitor.item_collected_port.connect(tx_scoreboard.actual_fifo.analysis_export);

    // --------------------- RX PATH --------------------- //
    // driver to scoreboard
    eth_rx_agent.rx_driver.seq_item_port.connect(eth_rx_agent.rx_sequencer.seq_item_export);
    // received in RX
    eth_rx_agent.rx_driver.raw_crc_pkt_ap.connect(rx_scoreboard.expected_fifo.analysis_export);
    // monitor to scoreboard
    eth_rx_agent.rx_monitor.rx_ap.connect(rx_scoreboard.actual_fifo.analysis_export);

    // Default IFG configuration
    if(!uvm_config_db#(int)::get(this,"","cfg_ifg", cfg_ifg_val)) begin
      cfg_ifg_val = DEFAULT_IFG;
      `uvm_info("ETHERNET_ENV",$sformatf("Default IFG value selected : %d", cfg_ifg_val),
                  UVM_MEDIUM);
    end

    // Configure MAC control interface signals
    mac_status_mon.mac_if = mac_ctrl_vif;
    mac_ctrl_vif.cfg_tx_enable = 'd1;
    mac_ctrl_vif.cfg_rx_enable = 'd1;
    mac_ctrl_vif.cfg_ifg = cfg_ifg_val;
  endfunction : connect_phase

endclass : ethernet_env

`endif

