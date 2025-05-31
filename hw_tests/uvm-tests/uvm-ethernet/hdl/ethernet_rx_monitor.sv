`include "uvm_pkg.sv"
import uvm_pkg::*;
`include "ethernet_seq_item.sv"

`ifndef ETHERNET_RX_MONITOR_SV
`define ETHERNET_RX_MONITOR_SV

`include "ethernet_type_pkg.sv"
import ethernet_type_pkg::*;

class ethernet_rx_monitor extends uvm_monitor;
  `uvm_component_utils(ethernet_rx_monitor);

  virtual axi_stream_if axis_rx_vif;
  uvm_analysis_port #(ethernet_seq_item) rx_ap;
  realtime start_time = -1;
  realtime end_time;
  int total_bytes;
  real duration_ns;
  real tp_mbps;

  function new(string name, uvm_component parent);
    super.new(name,parent);
  endfunction : new

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    rx_ap = new("rx_ap",this);
    if(!uvm_config_db #(virtual axi_stream_if)::get(this, "","axis_rx_vif", axis_rx_vif))
      `uvm_fatal("ETHERNET_RX_MON",{"Error to get virtual interface :",get_full_name(),".vif"});
  endfunction : build_phase;

  task run_phase(uvm_phase phase);
    forever begin
      @(posedge axis_rx_vif.aclk)
      if(axis_rx_vif.tready && axis_rx_vif.tvalid)begin
        capture_axis_word(axis_rx_vif.tdata, axis_rx_vif.tkeep, axis_rx_vif.tlast);
      end
    end
  endtask : run_phase

  byte unsigned data_buffer[$];

  task automatic capture_axis_word(bit [63:0] tdata, bit[7:0] tkeep, bit tlast);
    for(int i=0; i<8; i++)begin
      if(tkeep[i])
        data_buffer.push_back(tdata[i*8+:8]);
    end

    if(tlast)begin
      if (data_buffer.size() >= MIN_ETH_PAYLOAD) begin
        ethernet_seq_item pkt;
        pkt = ethernet_seq_item::type_id::create("pkt");
      
        // Extract destination MAC
        pkt.dest_mac = { data_buffer[0], data_buffer[1], data_buffer[2],
                        data_buffer[3], data_buffer[4], data_buffer[5] };

        if(start_time <0)
          start_time = $realtime;
        pkt.end_time = $realtime;

        // Extract source MAC
        pkt.src_mac = { data_buffer[6], data_buffer[7], data_buffer[8],
                        data_buffer[9], data_buffer[10], data_buffer[11] };

        // Extract ethertype
        pkt.eth_type = { data_buffer[12], data_buffer[13] };

        // Extract payload
        pkt.data = new[data_buffer.size()-14];
        for (int i = 0; i < data_buffer.size()-14; i++) begin
          pkt.data[i] = data_buffer[i+14];
        end
        `uvm_info("ETH_RX_MON", $sformatf("Packet captured: %d bytes..",data_buffer.size()),
                  UVM_MEDIUM);
        rx_ap.write(pkt);
        total_bytes += pkt.data.size();
      end
      else begin
        `uvm_error("ETH_RX_MON", $sformatf("AXIS packet too small: only %0d bytes",
                  data_buffer.size()));
      end

      data_buffer.delete();
    end
  endtask

  function void report_phase(uvm_phase phase);
    end_time = $realtime;
    duration_ns = end_time - start_time;
    tp_mbps = (total_bytes * 8.0) / duration_ns;
    `uvm_info("ETH_RX_MON",$sformatf("RX Throughput: %0.2f Mbps over %0.2f us",
              tp_mbps * 1000.0, duration_ns / 1000.0), UVM_LOW);
  endfunction : report_phase

endclass : ethernet_rx_monitor

`endif // ETHERNET_RX_MONITOR_SV
