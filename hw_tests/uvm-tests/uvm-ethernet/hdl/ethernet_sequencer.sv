`ifndef ETHERNET_SEQUENCER_SV
`define ETHERNET_SEQUENCER_SV
`include "uvm_macros.svh"
import uvm_pkg::*;

`ifdef VERILATOR
class ethernet_sequencer extends uvm_sequencer#(ethernet_seq_item,ethernet_seq_item);
`else
class ethernet_sequencer extends uvm_sequencer#(ethernet_seq_item);
`endif

  `uvm_component_utils(ethernet_sequencer)

  function new(string name = "ethernet_sequencer", uvm_component parent=null);
    super.new(name,parent);
  endfunction : new

endclass : ethernet_sequencer

`endif