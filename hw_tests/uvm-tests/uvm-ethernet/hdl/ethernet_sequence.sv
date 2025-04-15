`ifndef ETHERNET_SEQUENCE_SV
`define ETHERNET_SEQUENCE_SV
class ethernet_sequence extends uvm_sequence #(ethernet_seq_item);
  `uvm_object_utils(ethernet_sequence);

  int num_pkt = 1;

  function new(string name = "ethernet_sequence");
    super.new(name);
    `uvm_info("[ETH_SEQ]","Sequence object created..",UVM_MEDIUM);
  endfunction : new

  virtual task body();
    ethernet_seq_item pkt;
    `uvm_info("[ETH_SEQ]","Sequence task body..",UVM_MEDIUM);
    for(int i=0; i < num_pkt; i++)begin
      pkt = ethernet_seq_item::type_id::create("pkt");

      //Filling the packet fields
      pkt.dest_mac = 48'hBEAFDEADBEEF;
      pkt.src_mac = 48'hCAFECAFECAFE;
      pkt.eth_type = 16'h0800;

      // Randomize payload length and content
      if (!pkt.randomize()) begin
        `uvm_error("ETH_SEQ", "Randomization failed for ethernet_seq_item")
      end

      `uvm_info("ETH_SEQ", $sformatf("%d th : Randomized packet:\n%s", 
                i+1,pkt.convert2string()), UVM_MEDIUM);

      start_item(pkt);
      finish_item(pkt);
    end
  endtask : body
endclass : ethernet_sequence

`endif
