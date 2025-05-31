`ifndef RGMII_IF_SV
`define RGMII_IF_SV
interface rgmii_if();
  logic tx_clk;
  logic [3:0] txd;
  logic tx_ctl;

  logic rx_clk;
  logic [3:0] rxd;
  logic rx_ctl;

endinterface

`endif 
