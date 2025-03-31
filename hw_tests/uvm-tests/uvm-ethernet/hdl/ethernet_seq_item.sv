

class ethernet_seq_item #(int TDATA_WIDTH = 8) extends uvm_sequence_item;
  rand bit [TDATA_WIDTH-1:0] data[];
  rand bit [47:0] dest_mac;
  rand bit [47:0] src_mac;
  rand bit [15:0] eth_type;

  constaint c_payload_length {data.size() inside {[46:1500]};}

  `uvm_object_utils_begin(ethernet_seq_item#(TDATA_WIDTH))
    `uvm_field_int(data,UVM_ALL_ON)
    `uvm_field_int(dest_mac,UVM_ALL_ON)
    `uvm_field_int(src_mac,UVM_ALL_ON)
    `uvm_field_int(eth_type,UVM_ALL_ON)
  `uvm_object_utils_end

  function new(string name = "ethernet_seq_item");
    super.new(name);
  endfunction : new

  // Generate a random Ethernet frame
  function void randomize_frame();
    if (!randomize()) begin
      `uvm_error("RANDOMIZE", "Failed to randomize Ethernet frame")
    end
  endfunction : randomize_frame

endclass