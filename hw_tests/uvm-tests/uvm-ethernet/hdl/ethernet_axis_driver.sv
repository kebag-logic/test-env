
class ethernet_axis_driver extends uvm_driver #(ethernet_seq_item);
  `uvm_component_utils(ethernet_axis_driver)
  
  virtual axi_stream_if #(TDATA=64) axis_tx_vif;

  function new(string name, uvm_component parent);
    super.new(name,parent);
  endfunction : new

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if(!uvm_config_db #(virtual axis_tx)::get(this, "*","axis_tx_vif",
      axis_tx_vif))
      `uvm_fatal("ETHERNET_DRIVER",{"Error to get virtual interface :",
        get_full_name(),".vif"});
  endfunction : build_phase

  task run_phase(uvm_phase phase);
    ethernet_seq_item item;
    forever begin
      seq_item_port.get_next_item(item);
      `uvm_info("ETHERNET_DRIVER", "Got item, transmitting...",UVM_MEDIUM)
      send_ethernet_frame(item);
      seq_item_port.item_done();
    end
  endtask : run_phase

  task send_ethernet_frame(ethernet_seq_item item);
    bit [7:0] bytes[];
    bit [63:0] word;
    int i;

    int payload_len = item.data.size();
    int total_len = 6 + 6 + 2 + payload_len;
    bytes = new[total_len];

    for(i=0;i<6;i++)
      bytes[i] = item.dest_mac[47-8*i-:8];

    for(i=0;i<6;i++)
      bytes[6+i] = item.source_mac[47-8*i-:8];
    
    bytes[12] = item.eth_type[15:8];
    bytes[13] = item.eth_type[7:0];

    for(i=0;i<payload_len;i++)
      bytes[14+i] = item.data[i];

    for(i=0; i <bytes.size(); i=i+8)begin
      word = '0;
      for(int j=0; j<8;j++)begin
        if((i+j) < bytes.size())
          word[63-j*8-:8] = bytes[i+j];
      end

      drive_axis_word(word, ((i+8) >= bytes.size()),
                    ((i+8) >= bytes.size() ? bytes.size() - i : 8));
    end
  endtask : send_ethernet_frame

  task automatic drive_axis_word(bit [63:0] tdata, bit tlast,
                      int num_bytes);
    @(posedge ) // TODO clocks are in vif
    axis_tx_vif.tvalid <= 'd1;
    axis_tx_vif.tdata <= tdata;
    axis_tx_vif.tlast <= tlast;
    axis_tx_vif.tkeep <= calculate_tkeep(num_bytes);

    wait( axis_tx_vif.tready == 1'd1);
    @(posedge ) // TODO clock
    axis_tx_vif.tvalid <= 'd0;
    axis_tx_vif.tdata <= 'd0;
    axis_tx_vif.tlast <= 'd0;
  endtask

  function bit [7:0] calculate_tkeep(int num_bytes);
    bit [7:0] tkeep;
    tkeep = 'd0;
    for(int i=0; i<num_bytes; i++)
      tkeep[i] = 'd1;
    return tkeep;
  endfunction : calculate_tkeep

endclass
