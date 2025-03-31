
class ethernet_axis_driver #(int TDATA = 8)extends uvm_driver #(ethernet_seq_item#(TDATA));
  `uvm_component_utils(ethernet_driver#(TDATA))
  
  virtual axi_stream_if #(TDATA) axis_tx_vif;

  function new(string name, uvm_component parent);
    super.new(name,parent);
  endfunction : new

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if(!uvm_config_db #(virtual axis_tx)::get(this, "*","axis_tx_vif",axis_tx_vif))
      `uvm_fatal("ETHERNET_DRIVER",{"Error to get virtual interface :",get_full_name(),".vif"});
  endfunction : build_phase

  task run_phase(uvm_phase phase);
    ethernet_seq_item #(TDATA) item;
    forever begin
      seq_item_port.get_next_item(item);

    

  