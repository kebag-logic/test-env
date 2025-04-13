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
parameter TX_FIFO_DEPTH = 4096;
parameter RX_FIFO_DEPTH = 4096;

realtime T_125 =  8.0ns;
realtime T_100 = 10.0ns; 

// Signals
logic gtx_clk, gtx_clk90, gtx_rst, logic_clk, logic_rst;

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
  .gtx_rst(gtx_rst),
  .logic_clk(logic_clk),
  .logic_rst(logic_rst),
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
  .rgmii_rx_clk(rgmii_if.rx_clk),
  .rgmii_rxd(rgmii_if.rxd),
  .rgmii_rx_ctl(rgmii_if.rx_ctl),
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
assign axis_tx.aresetn = !logic_rst;

assign axis_rx.aclk = logic_clk;
assign axis_rx.aresetn = !logic_rst;

// Clock generation for gtx_clk
// initial begin
//     gtx_clk = 1'b0;
//     forever #(T_125 / 2) gtx_clk = ~gtx_clk;
// end

// // Clock generation for logic_clk
// initial begin
//     logic_clk = 1'b0;
//     forever #(T_100 / 2) logic_clk = ~logic_clk;
// end

// // Clock generation for gtx_clk90 (90 degrees out of phase with gtx_clk)
// initial begin
//     gtx_clk90 = 1'b0;
//     #(T_125 / 4); // Phase shift to make gtx_clk90 90 degrees out of phase with gtx_clk
//     forever #(T_125 / 2) gtx_clk90 = ~gtx_clk90;
// end

// 125 MHz clock = 8 ns period, 4 ns half-period
initial begin
  gtx_clk = 0;
  forever #4 gtx_clk = ~gtx_clk;
end

// 100 MHz clock = 10 ns period, 5 ns half-period
initial begin
  logic_clk = 0;
  forever #5 logic_clk = ~logic_clk;
end

initial begin
  gtx_clk90 = 0;
  #2; // 90 degree phase shift (1/4 of 8ns)
  forever #4 gtx_clk90 = ~gtx_clk90;
end


// Reset signals
initial begin
  gtx_rst = 1'b1;
  logic_rst = 1'b1;
  #(T_100 * 10);
  gtx_rst = 1'b0;
  logic_rst = 1'b0;
end


initial begin
  $dumpfile("output.vcd");
  $dumpvars(0,tb_top);
end

initial begin
  uvm_config_db #(virtual axi_stream_if)::set(null,"*","axis_tx_vif",axis_tx);
  uvm_config_db #(virtual axi_stream_if)::set(null,"*","axis_rx_vif",axis_rx);
  uvm_config_db #(virtual rgmii_if)::set(null,"*","rgmii_vif",rgmii_if);
  #10000;
  run_test();
end

endmodule