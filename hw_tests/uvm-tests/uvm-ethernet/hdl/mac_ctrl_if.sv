interface mac_ctrl_if();

  // Status signals
  logic tx_error_underflow;
  logic tx_fifo_overflow;
  logic tx_fifo_bad_frame;
  logic tx_fifo_good_frame;
  logic rx_error_bad_frame;
  logic rx_error_bad_fcs;
  logic rx_fifo_overflow;
  logic rx_fifo_bad_frame;
  logic rx_fifo_good_frame;

  // Control signals
  logic [1:0] speed;
  logic [7:0] cfg_ifg;
  logic cfg_tx_enable;
  logic cfg_rx_enable;

endinterface