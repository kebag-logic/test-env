`include "ethernet_scoreboard.sv"
`include "ethernet_tx_agent.sv"
`ifndef ETHERNET_ENV_SV
`define ETHERNET_ENV_SV

class ethernet_env extends uvm_env;
  `uvm_component_utils(ethernet_env);

  ethernet_scoreboard scoreboard;
  ethernet_tx_agent eth_tx_agent;

  virtual mac_ctrl_if mac_ctrl_vif;

  function new(string name, uvm_component parent);
    super.new(name,parent);
  endfunction : new

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    scoreboard = ethernet_scoreboard::type_id::create("scoreboard",this);
    uvm_config_db#(uvm_active_passive_enum)::set(this, "eth_tx_agent", "is_active", UVM_ACTIVE);
    eth_tx_agent = ethernet_tx_agent::type_id::create("eth_tx_agent",this);

    if(!uvm_config_db #(virtual mac_ctrl_if)::get(this, "","mac_ctrl_vif", mac_ctrl_vif))
      `uvm_fatal("ETHERNET_ENV",{"Error to get virtual interface :",get_full_name(),".vif"});
  endfunction : build_phase

  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    // driver to sequencer
    eth_tx_agent.driver.seq_item_port.connect(eth_tx_agent.sequencer.seq_item_export);
    // driver to scoreboard
    eth_tx_agent.driver.tx_ap.connect(scoreboard.expected_fifo.analysis_export);
    // monitor to scoreboard
    eth_tx_agent.tx_monitor.item_collected_port.connect(scoreboard.actual_fifo.analysis_export);

    mac_ctrl_vif.cfg_tx_enable = 'd1;
    mac_ctrl_vif.cfg_rx_enable = 'd1;
    mac_ctrl_vif.cfg_ifg = 'd12;
  endfunction : connect_phase

endclass : ethernet_env

`endif

