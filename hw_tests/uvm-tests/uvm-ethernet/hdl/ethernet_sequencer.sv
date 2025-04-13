`ifndef ETHERNET_SEQUENCER_SV
`define ETHERNET_SEQUENCER_SV

`ifdef VERILATOR
class ethernet_sequencer extends uvm_sequencer#(ethernet_seq_item,ethernet_seq_item);
`else
class ethernet_sequencer extends uvm_sequencer#(ethernet_seq_item);
`endif

  `uvm_component_utils(ethernet_sequencer)

  function new(string name, uvm_component parent);
    super.new(name,parent);
    `uvm_info("[ETH_SEQUENCER]","Sequencer created..",UVM_MEDIUM);
  endfunction : new

endclass : ethernet_sequencer

`endif