`ifndef RESET_SEQUENCE_SV
`define RESET_SEQUENCE_SV
class reset_sequence extends uvm_sequence #(uvm_sequence_item);
  `uvm_object_utils(reset_sequence);

  virtual dut_if vif;

  function new(string name = "reset_sequence");
    super.new();
    if(!uvm_config_db #(virtual dut_if)::get(null, "","dut_if", vif))
      `uvm_fatal("RESET_SEQ",{"Error to get virtual interface :",get_full_name(),".vif"});
  endfunction : new

  virtual task body();
    `uvm_info("RESET_SEQ", "Applying reset", UVM_MEDIUM);
    #100ns;
    vif.logic_rst = 1;
    vif.gtx_rst = 1;
    #100ns;
    vif.logic_rst = 0;
    vif.gtx_rst = 0;
    #100ns;
    `uvm_info("RESET_SEQ", "Reset deasserted", UVM_MEDIUM);
  endtask : body
endclass

`endif // RESET_SEQUENCE_SV
