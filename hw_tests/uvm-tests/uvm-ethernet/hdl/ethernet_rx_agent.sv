`include "ethernet_seq_item.sv"
`include "ethernet_rx_monitor.sv"

`ifndef ETHERNET_RX_AGENT_SV
`define ETHERNET_RX_AGENT_SV

class ethernet_rx_agent extends uvm_agent;
  `uvm_component_utils(ethernet_rx_agent);
  ethernet_rx_monitor rx_monitor;

  function new(string name, uvm_component parent);
    super.new(name, parent);
    is_active = UVM_PASSIVE;
  endfunction : new

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    rx_monitor = ethernet_rx_monitor::type_id::create("rx_monitor", this);

  endfunction : build_phase

endclass : ethernet_rx_agent

`endif // ETHERNET_RX_AGENT_SV
