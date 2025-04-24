`ifndef ETHERNET_SCOREBOARD_SV
`define ETHERNET_SCOREBOARD_SV

class ethernet_scoreboard extends  uvm_scoreboard;
  `uvm_component_utils(ethernet_scoreboard);

  uvm_tlm_analysis_fifo #(ethernet_seq_item) expected_fifo; // from driver
  uvm_tlm_analysis_fifo #(ethernet_seq_item) actual_fifo; // from monitor

  function new(string name, uvm_component parent);
    super.new(name, parent);
    `uvm_info("[ETH_SCRBRD]","Scoreboard created..",UVM_MEDIUM);
  endfunction : new

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    expected_fifo = new("expected_fifo", this);
    actual_fifo = new("actual_fifo",this);
    `uvm_info("[ETH_SCRBRD]","End of build phase..",UVM_MEDIUM);
  endfunction : build_phase

  task run_phase(uvm_phase phase);
    ethernet_seq_item exp_item;
    ethernet_seq_item act_item;

    forever begin
      if (!expected_fifo.try_get(exp_item)) begin
        `uvm_info("ETH_SCRBRD", "No expected item available", UVM_MEDIUM)
        continue;// Skip this iteration if no expected item is available
      end

      if (!actual_fifo.try_get(act_item)) begin
        `uvm_info("ETH_SCRBRD", "No actual item available", UVM_MEDIUM)
        continue;
      end

      // Compare the expected and actual items
      if (!compare_items(exp_item, act_item)) begin
        `uvm_error("ETH_SCRBRD", $sformatf("Mismatch!\nExpected: %s\nActual: %s",
                    exp_item.convert2string(), act_item.convert2string()));
      end else begin
        `uvm_info("ETH_SCRBRD", "Packet match!", UVM_MEDIUM);
      end
    end
  endtask : run_phase

  function bit compare_items(ethernet_seq_item exp, ethernet_seq_item act);
  // Compare the fields of the two ethernet_seq_item objects
  if (exp.dest_mac != act.dest_mac) return 0;
  if (exp.src_mac != act.src_mac) return 0;
  if (exp.eth_type != act.eth_type) return 0;
  if (exp.data.size() != act.data.size()) return 0;

  // Compare each byte of the data array
  foreach (exp.data[i]) begin
    if (exp.data[i] != act.data[i]) begin
      return 0;
    end
  end

  return 1;
endfunction : compare_items

endclass : ethernet_scoreboard

`endif
