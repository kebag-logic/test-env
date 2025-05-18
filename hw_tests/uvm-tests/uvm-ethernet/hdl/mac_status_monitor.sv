`ifndef MAC_STATUS_MONITOR_SV
`define MAC_STATUS_MONITOR_SV

class mac_status_monitor extends uvm_monitor;
  `uvm_component_utils(mac_status_monitor);

  virtual mac_ctrl_if mac_if;
  int total_rx_frame = 0;
  int expected_rx_count = 0;

  uvm_event frame_event;
  uvm_event rx_done_event;

  function new(string name, uvm_component parent);
    super.new(name,parent);
    frame_event = new("frame_event");
    rx_done_event = new("rx_done_event");
  endfunction : new

  task run_phase(uvm_phase phase);
    forever begin
      @(posedge mac_if.rx_fifo_bad_frame or posedge mac_if.rx_fifo_good_frame);
      total_rx_frame++;
      
      frame_event.trigger();

      `uvm_info("MAC_STATUS_MONITRO", $sformatf("RX frame received (good or bad). Total: %0d",
                total_rx_frame), UVM_MEDIUM)
      if (expected_rx_count > 0 && total_rx_frame >= expected_rx_count) begin
        `uvm_info("MAC_STATUS_MONITOR", "Expected RX count reached. Triggering rx_done_event.",
                  UVM_LOW)
        rx_done_event.trigger();
      end
    end
  endtask : run_phase

endclass : mac_status_monitor

`endif // MAC_STATUS_MONITOR_SV
