/**
 * @file ethernet_sequencer.sv
 * @brief UVM sequencer for Ethernet sequence items.
 *
 * @author Oguz Kahraman
 * @version 1.0
 * @date 2025-05-29
 * @copyright Kebag Logic
 */
`ifndef ETHERNET_SEQUENCER_SV
`define ETHERNET_SEQUENCER_SV
`include "uvm_macros.svh"
import uvm_pkg::*;

/**
 * @class ethernet_sequencer
 * @extends uvm_sequencer
 * @brief Standard UVM sequencer for `ethernet_seq_item`.
 *
 * Responsible for managing item flow from sequences to drivers.
 */
`ifdef VERILATOR
class ethernet_sequencer extends uvm_sequencer#(ethernet_seq_item,ethernet_seq_item);
`else
class ethernet_sequencer extends uvm_sequencer#(ethernet_seq_item);
`endif

  /// UVM registration macro
  `uvm_component_utils(ethernet_sequencer)

  /**
   * @brief Constructor
   * @param name Instance name
   * @param parent Parent UVM component
   */
  function new(string name = "ethernet_sequencer", uvm_component parent=null);
    super.new(name,parent);
  endfunction : new

endclass : ethernet_sequencer

`endif