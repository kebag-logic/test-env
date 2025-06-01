/**
 * @file ethernet_tx_agent.sv
 * @brief UVM Agent for transmitting Ethernet frames via AXI-Stream.
 *
 * This agent consist of a monitor, driver, and sequencer
 * If active,it drives packets using `ethernet_axis_driver` and sequences via `ethernet_sequencer`
 * In passive mode, only `ethernet_tx_monitor` is active.
 *
 * @author Oguz Kahraman
 * @version 1.0
 * @date 2025-05-29
 * @copyright Kebag Logic
 */

`include "ethernet_seq_item.sv"
`include "ethernet_sequencer.sv"
`include "ethernet_sequence.sv"
`include "ethernet_axis_driver.sv"
`include "ethernet_tx_monitor.sv"

`ifndef ETHERNET_TX_AGENT_SV
`define ETHERNET_TX_AGENT_SV
/**
 * @class ethernet_tx_agent
 * @extends uvm_agent
 * @brief UVM agent for TX path with sequencer, monitor, and driver.
 *
 * This agent connects to the DUT’s AXI-Stream TX interface.
 * In active mode, it sequences frames through the driver.
 */
class ethernet_tx_agent extends uvm_agent;
  /// UVM registration macro
  `uvm_component_utils(ethernet_tx_agent);

  /// TX monitor that observes the RGMII TX output
  ethernet_tx_monitor tx_monitor;
  /// Sequencer that feeds frames to the driver
  ethernet_sequencer tx_sequencer;
  /// AXI-Stream driver for sending Ethernet packets
  ethernet_axis_driver tx_driver;

  /**
   * @brief Constructor
   * @param name Instance name
   * @param parent Parent UVM component
   */
  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction : new

  /**
   * @brief UVM build phase - creates monitor, sequencer, and driver if active
   */
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    tx_monitor = ethernet_tx_monitor::type_id::create("tx_monitor", this);

    if(get_is_active() == UVM_ACTIVE)begin
      tx_driver = ethernet_axis_driver::type_id::create("tx_driver", this);
      tx_sequencer = ethernet_sequencer::type_id::create("tx_sequencer", this);
    end
  endfunction : build_phase

  /**
   * @brief UVM connect phase - connects sequencer to driver
   */
  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    if(get_is_active() == UVM_ACTIVE)begin
      tx_driver.seq_item_port.connect(tx_sequencer.seq_item_export);
    end
  endfunction : connect_phase

 
endclass : ethernet_tx_agent

`endif

