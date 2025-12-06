/**
 * @file ethernet_rx_agent.sv
 * * @brief UVM Agent for transmitting Ethernet frames via RGMII interface.
 *
 * This agent consist of a monitor, driver, and sequencer
 * If active,it drives packets using `ethernet_rgmii_driver` and sequences via `ethernet_sequencer`
 * In passive mode, only `ethernet_rx_monitor` is active.
 *
 * @author Oguz Kahraman
 * @version 1.0
 * @date 2025-05-29
 * @copyright Kebag Logic
 */

`include "ethernet_seq_item.sv"
`include "ethernet_sequencer.sv"
`include "ethernet_sequence.sv"
`include "ethernet_rgmii_driver.sv"
`include "ethernet_rx_monitor.sv"

`ifndef ETHERNET_RX_AGENT_SV
`define ETHERNET_RX_AGENT_SV

/**
 * @class ethernet_rx_agent
 * @extends uvm_agent
 * @brief UVM active/passive agent for RX path that includes a monitor, driver, and sequencer.
 *
 * This agent connects to the DUT’s RGMII receive interface.
 * If active,it drives packets using `ethernet_rgmii_driver` and sequences via `ethernet_sequencer`
 * In passive mode, only `ethernet_rx_monitor` is active.
 */

class ethernet_rx_agent extends uvm_agent;
  /// UVM registration macro
  `uvm_component_utils(ethernet_rx_agent);
  /// Monitor that observes the AXIS RX interface
  ethernet_rx_monitor rx_monitor;
  /// Sequencer that controls the RX-side driver
  ethernet_sequencer rx_sequencer;
  /// Driver that stimulates the DUT via RGMII
  ethernet_rgmii_driver rx_driver;

  /**
   * @brief Constructor
   * @param name Instance name
   * @param parent Parent UVM component
   */
  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction : new

  /**
   * @brief UVM build phase - creates sub-components
   */
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    rx_monitor = ethernet_rx_monitor::type_id::create("rx_monitor", this);

    if(get_is_active() == UVM_ACTIVE)begin
      rx_driver = ethernet_rgmii_driver::type_id::create("rx_driver", this);
      rx_sequencer = ethernet_sequencer::type_id::create("rx_sequencer", this);
    end
  endfunction : build_phase

  /**
   * @brief UVM connect phase - connects sequencer to driver
   */
  function void connect_phase(uvm_phase phase);
  super.connect_phase(phase);
  if(get_is_active() == UVM_ACTIVE)begin
    rx_driver.seq_item_port.connect(rx_sequencer.seq_item_export);
  end
endfunction : connect_phase

endclass : ethernet_rx_agent

`endif // ETHERNET_RX_AGENT_SV
