`include "ethernet_seq_item.sv"
`include "ethernet_sequencer.sv"
`include "ethernet_sequence.sv"
`include "ethernet_rgmii_driver.sv"
`include "ethernet_rx_monitor.sv"

`ifndef ETHERNET_RX_AGENT_SV
`define ETHERNET_RX_AGENT_SV
class ethernet_rx_agent extends uvm_agent;
  `uvm_component_utils(ethernet_rx_agent);
  ethernet_rx_monitor rx_monitor;
  ethernet_sequencer rx_sequencer;
  ethernet_rgmii_driver rx_driver;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction : new

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    rx_monitor = ethernet_rx_monitor::type_id::create("rx_monitor", this);

    if(get_is_active() == UVM_ACTIVE)begin
      rx_driver = ethernet_rgmii_driver::type_id::create("rx_driver", this);
      rx_sequencer = ethernet_sequencer::type_id::create("rx_sequencer", this);
    end
  endfunction : build_phase

  function void connect_phase(uvm_phase phase);
  super.connect_phase(phase);
  if(get_is_active() == UVM_ACTIVE)begin
    rx_driver.seq_item_port.connect(rx_sequencer.seq_item_export);
  end
endfunction : connect_phase

endclass : ethernet_rx_agent

`endif // ETHERNET_RX_AGENT_SV
