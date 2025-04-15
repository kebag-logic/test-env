`ifndef ETHERNET_SEQ_ITEM_SV
`define ETHERNET_SEQ_ITEM_SV

class ethernet_seq_item extends uvm_sequence_item;

  rand bit [7:0] data[]; // Dynamic array
  bit [47:0] dest_mac;
  bit [47:0] src_mac;
  bit [15:0] eth_type;

  constraint c_payload_length { data.size() inside {[46:1500]}; }

  `uvm_object_utils_begin(ethernet_seq_item)
    `uvm_field_array_int(data, UVM_ALL_ON)
    `uvm_field_int(dest_mac, UVM_ALL_ON)
    `uvm_field_int(src_mac, UVM_ALL_ON)
    `uvm_field_int(eth_type, UVM_ALL_ON)
  `uvm_object_utils_end

  function new(string name = "ethernet_seq_item");
    super.new(name);
    `uvm_info("[ETH_SEQ_ITEM]","seq item is created..",UVM_MEDIUM);
  endfunction

  function string convert2string();
    string s;
    s = $sformatf("Dest MAC: %h,\nSource MAC: %h,\nEth type: %h,\nPayload: %p",
                dest_mac, src_mac, eth_type, data);
    return s;
  endfunction

endclass
`endif

