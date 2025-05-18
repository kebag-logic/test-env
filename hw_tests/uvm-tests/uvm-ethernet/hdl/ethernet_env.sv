`include "ethernet_scoreboard.sv"
`include "mac_status_monitor.sv"
`include "ethernet_tx_agent.sv"
`include "ethernet_rx_agent.sv"
`include "reset_sequence.sv"
`ifndef ETHERNET_ENV_SV
`define ETHERNET_ENV_SV

class ethernet_env extends uvm_env;
  `uvm_component_utils(ethernet_env);

  ethernet_scoreboard tx_scoreboard;
  ethernet_scoreboard rx_scoreboard;
  ethernet_tx_agent eth_tx_agent;
  ethernet_rx_agent eth_rx_agent;
  mac_status_monitor mac_status_mon;

  virtual mac_ctrl_if mac_ctrl_vif;
  int cfg_ifg_val;

  function new(string name, uvm_component parent);
    super.new(name,parent);
  endfunction : new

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

    if(!uvm_config_db#(int)::get(this,"","cfg_ifg", cfg_ifg_val)) begin
      cfg_ifg_val = 12;
      `uvm_info("ETHERNET_ENV",$sformatf("Default IFG value selected : %d", cfg_ifg_val),UVM_MEDIUM);
    end

    mac_status_mon.mac_if = mac_ctrl_vif;
    // Move to config pkg or randomize
    mac_ctrl_vif.cfg_tx_enable = 'd1;
    mac_ctrl_vif.cfg_rx_enable = 'd1;
    mac_ctrl_vif.cfg_ifg = cfg_ifg_val;
  endfunction : connect_phase

endclass : ethernet_env

`endif

