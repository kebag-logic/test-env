`include "ethernet_seq_item.sv"
`include "ethernet_sequencer.sv"
`include "ethernet_sequence.sv"
`include "ethernet_axis_driver.sv"
`include "ethernet_tx_monitor.sv"

`ifndef ETHERNET_TX_AGENT_SV
`define ETHERNET_TX_AGENT_SV
class ethernet_tx_agent extends uvm_agent;
  `uvm_component_utils(ethernet_tx_agent);
  ethernet_tx_monitor tx_monitor;
  ethernet_sequencer tx_sequencer;
  ethernet_axis_driver tx_driver;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction : new

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    tx_monitor = ethernet_tx_monitor::type_id::create("tx_monitor", this);

    if(get_is_active() == UVM_ACTIVE)begin
      tx_driver = ethernet_axis_driver::type_id::create("tx_driver", this);
      tx_sequencer = ethernet_sequencer::type_id::create("tx_sequencer", this);
    end
  endfunction : build_phase

  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    if(get_is_active() == UVM_ACTIVE)begin
      tx_driver.seq_item_port.connect(tx_sequencer.seq_item_export);
    end
  endfunction : connect_phase

 
endclass : ethernet_tx_agent

`endif

