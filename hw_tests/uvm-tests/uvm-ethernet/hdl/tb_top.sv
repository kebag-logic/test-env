`timescale 1ps/1ps

`include "uvm_pkg.sv"

import uvm_pkg::*;

`include "axi_stream_if.sv"
`include "rgmii_if.sv"
`include "ethernet_base_test.sv"
`include "ethernet_basic_test.sv"

module tb_top;

// Parameters
parameter AXIS_TDATA_WIDTH = 64;
parameter AXIS_TUSER_WIDTH = 1;
parameter TX_FIFO_DEPTH = 131072;
parameter RX_FIFO_DEPTH = 131072;

realtime T_125 =  8.0ns;
realtime T_200 = 5.0ns; 

// Signals
logic gtx_clk, gtx_clk90, logic_clk;
realtime jitter;
realtime delay;
int skew_max;
int skew_prob;

dut_if dut_if();

axi_stream_if #(
  .TDATA(AXIS_TDATA_WIDTH),
  .TUSER(AXIS_TUSER_WIDTH)
) axis_tx();

axi_stream_if #(
  .TDATA(AXIS_TDATA_WIDTH),
  .TUSER(AXIS_TUSER_WIDTH)
) axis_rx();

rgmii_if rgmii_if();
mac_ctrl_if mac_ctrl_if();

// Instantiate MAC module
eth_mac_1g_rgmii_fifo #(
  .AXIS_DATA_WIDTH(AXIS_TDATA_WIDTH),
  .TX_FIFO_DEPTH(TX_FIFO_DEPTH),
  .RX_FIFO_DEPTH(RX_FIFO_DEPTH)
) DUT (
  .gtx_clk(gtx_clk),
  .gtx_clk90(gtx_clk90),
  .gtx_rst(dut_if.gtx_rst),
  .logic_clk(logic_clk),
  .logic_rst(dut_if.logic_rst),
  .tx_axis_tdata (axis_tx.tdata ),
  .tx_axis_tkeep (axis_tx.tkeep ),
  .tx_axis_tvalid(axis_tx.tvalid),
  .tx_axis_tready(axis_tx.tready),
  .tx_axis_tlast (axis_tx.tlast ),
  .tx_axis_tuser (axis_tx.tuser ),
  .rx_axis_tdata(axis_rx.tdata),
  .rx_axis_tkeep(axis_rx.tkeep),
  .rx_axis_tvalid(axis_rx.tvalid),
  .rx_axis_tready(axis_rx.tready),
  .rx_axis_tlast(axis_rx.tlast),
  .rx_axis_tuser(axis_rx.tuser),
  .rgmii_rx_clk(rgmii_if.tx_clk),
  .rgmii_rxd(rgmii_if.txd),
  .rgmii_rx_ctl(rgmii_if.tx_ctl),
  .rgmii_tx_clk(rgmii_if.tx_clk),
  .rgmii_txd(rgmii_if.txd),
  .rgmii_tx_ctl(rgmii_if.tx_ctl),
  .tx_error_underflow(mac_ctrl_if.tx_error_underflow),
  .tx_fifo_overflow(mac_ctrl_if.tx_fifo_overflow),
  .tx_fifo_bad_frame(mac_ctrl_if.tx_fifo_bad_frame),
  .tx_fifo_good_frame(mac_ctrl_if.tx_fifo_good_frame),
  .rx_error_bad_frame(mac_ctrl_if.rx_error_bad_frame),
  .rx_error_bad_fcs(mac_ctrl_if.rx_error_bad_fcs),
  .rx_fifo_overflow(mac_ctrl_if.rx_fifo_overflow),
  .rx_fifo_bad_frame(mac_ctrl_if.rx_fifo_bad_frame),
  .rx_fifo_good_frame(mac_ctrl_if.rx_fifo_good_frame),
  .speed(mac_ctrl_if.speed),
  .cfg_ifg(mac_ctrl_if.cfg_ifg),
  .cfg_tx_enable(mac_ctrl_if.cfg_tx_enable),
  .cfg_rx_enable(mac_ctrl_if.cfg_rx_enable)
);

assign axis_tx.aclk = logic_clk;
assign axis_tx.aresetn = !dut_if.logic_rst;

assign axis_rx.aclk = logic_clk;
assign axis_rx.aresetn = !dut_if.logic_rst;

string test_name;
initial begin
  // Try to get the test name from the command-line argument
  if (!$value$plusargs("UVM_TESTNAME=%s", test_name)) begin
    $display("UVM_TESTNAME not set!");
  end else begin
    $display("Detected test: %s", test_name);
  end

  if (test_name == "ethernet_tx_throughput_test") begin
    skew_max = 0;
  end else begin
    skew_max = 200;
    skew_prob = 10;
  end
  $display("skew_max set to %0d", skew_max);
end

task automatic generate_jittery_clk(
  ref logic clk,
  realtime base_period_ps,
  int jitter_range_ps,
  int jitter_prob_percent  // 0 to 100
);
  real jitter;
  int delay;
  clk = 1'b0;
    forever begin
      if($urandom_range(0,99) < jitter_prob_percent) begin
        jitter = $urandom_range(0, jitter_range_ps) * 1.0;
        if ($urandom % 2) jitter = -jitter;
      end else begin
        jitter = 0;
      end

      delay = $rtoi((base_period_ps / 2.0) + jitter);
      #(delay) clk = ~clk;
    end
endtask

// Queue to share jitter between clocks
realtime jitter_q[$];

task automatic generate_jittered_clk_pair(
  realtime base_period_ps,
  int jitter_range_ps,
  int jitter_prob_percent
);
  realtime jitter;
  int delay_half;
  bit apply_jitter;

  // gtx_clk generation
  fork
    forever begin
      apply_jitter = ($urandom_range(0, 99) < jitter_prob_percent);
      if (apply_jitter) begin
        jitter = $urandom_range(0, jitter_range_ps);
        if ($urandom % 2) jitter = -jitter;
      end else begin
        jitter = 0;
      end

      delay_half = $rtoi((base_period_ps / 2.0) + jitter);
      jitter_q.push_back(delay_half);
      #(delay_half);
      gtx_clk = ~gtx_clk;
    end

    // gtx_clk90 generation
    begin
      #(base_period_ps / 4.0);
      forever begin
        int jitter_used;
        wait (jitter_q.size() > 0);
        jitter_used = jitter_q.pop_front();
        #(jitter_used);
        gtx_clk90 = ~gtx_clk90;
      end
    end
  join_none
endtask

initial begin
  gtx_clk = 1'b0;
  gtx_clk90 = 1'b0;
  generate_jittered_clk_pair(T_125, skew_max, skew_prob);
end

// // In order to see jittered clock uncomment following code snippet
// time prev_time;
// time curr_time;

// initial begin
//   prev_time = $time;
//   @(posedge gtx_clk);
//   forever begin
//     @(posedge gtx_clk);
//     curr_time = $time;
//     $display("Time between edges: %0t ps", curr_time - prev_time);
//     prev_time = curr_time;
//   end
// end

initial begin
  rgmii_if.rx_clk = 1'b0;
  #(T_125 / 4); 
  forever #(T_125 / 2) rgmii_if.rx_clk = ~rgmii_if.rx_clk;
end

// Clock generation for logic_clk
initial begin
  logic_clk = 1'b0;
  #(1ns);
  generate_jittery_clk(logic_clk, T_200, skew_max, skew_prob);
end

// Reset signals
initial begin
  axis_rx.tready = 'd1;
end


initial begin
  $dumpfile("output.vcd");
  $dumpvars(0,tb_top);
end

int fd_axis_data;
initial begin
  fd_axis_data = $fopen("axis_packets.txt","w");
  if(fd_axis_data)$display("File was opened successfully : %0d", fd_axis_data);
  else $display("File was NOT opened successfully : %0d", fd_axis_data);
end

always @(posedge axis_tx.aclk) begin
  if (axis_tx.tvalid && axis_tx.tready) begin
    $fwrite(fd_axis_data, "[%0t time] ETH_CONFIG_TX: %0h, TDATA: %0h, TVALID: %0h, TREADY: %0h\n",
            $time, mac_ctrl_if.cfg_tx_enable, axis_tx.tdata, axis_tx.tvalid, axis_tx.tready);
  end
end


initial begin
  uvm_config_db #(virtual axi_stream_if)::set(null,"*","axis_tx_vif",axis_tx);
  uvm_config_db #(virtual axi_stream_if)::set(null,"*","axis_rx_vif",axis_rx);
  uvm_config_db #(virtual rgmii_if)::set(null,"*","rgmii_vif",rgmii_if);
  uvm_config_db #(virtual mac_ctrl_if)::set(null,"*","mac_ctrl_vif",mac_ctrl_if);
  uvm_config_db #(virtual dut_if)::set(null,"*","dut_if",dut_if);
  run_test();
  $fclose(fd_axis_data);
end

endmodule