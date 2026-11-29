/**
 * @file mac_status_monitor.sv
 * @brief UVM monitor for observing RX frame status signals from the MAC
 *
 * This monitor watches the MAC interface to count all good or bad received frames.
 * It triggers events to synchronize other components or scoreboards in the testbench.
 * Primarily, it observes `rx_fifo_good_frame` and `rx_fifo_bad_frame` signals.
 *
 * It raises an event (`rx_done_event`) once the expected number of RX frames has been received.
 *
 * @author Oguz Kahraman
 * @version 1.0
 * @date 2025-05-29
 * @copyright Kebag Logic
 */

`ifndef MAC_STATUS_MONITOR_SV
`define MAC_STATUS_MONITOR_SV

 /**
 * @class mac_status_monitor
 * @extends uvm_monitor
 * @brief UVM monitor that observes RX frame events from the MAC interface.
 *
 * This monitor observes `rx_fifo_good_frame` and `rx_fifo_bad_frame` signals from the
 * MAC and counts how many frames have been received. It triggers `frame_event` on
 * every frame, and `rx_done_event` when the total received frames meet or exceed
 * the `expected_rx_count`.
 */
class mac_status_monitor extends uvm_monitor;
  /// UVM factory registration macro
  `uvm_component_utils(mac_status_monitor);

  /// Virtual interface to the MAC control signals
  virtual mac_ctrl_if mac_if;
  /// Counter for all RX frames (good or bad)
  int total_rx_frame = 0;
  /// Counter for RX frames in the current batch, cleared when `expected_rx_count` is reached
  int batch_rx_frame = 0;
  /// Counter for RX frames the MAC accepted as good
  int good_rx_frame = 0;
  /// Counter for RX frames the MAC dropped as bad
  int bad_rx_frame = 0;
  /// Expected number of RX frames to receive
  int expected_rx_count = 0;

  /// Triggered every time a new RX frame is seen
  uvm_event frame_event;
  /// Triggered once `expected_rx_count` frames are received
  uvm_event rx_done_event;

  /**
   * @brief Constructor
   * @param name Instance name
   * @param parent Parent UVM component
   */
  function new(string name, uvm_component parent);
    super.new(name,parent);
    frame_event = new("frame_event");
    rx_done_event = new("rx_done_event");
  endfunction : new

  /**
   * @brief UVM run phase
   *
   * Monitors MAC RX frame signals. Increments frame count and triggers events.
   */
  task run_phase(uvm_phase phase);
    forever begin
      @(posedge mac_if.rx_fifo_bad_frame or posedge mac_if.rx_fifo_good_frame);
      total_rx_frame++;
      if (mac_if.rx_fifo_good_frame) good_rx_frame++;
      if (mac_if.rx_fifo_bad_frame) bad_rx_frame++;
      if (expected_rx_count > 0) batch_rx_frame++;
      
      frame_event.trigger();

      `uvm_info("MAC_STATUS_MONITOR", $sformatf("RX frame received (good or bad). Total: %0d",
                total_rx_frame), UVM_MEDIUM)
      if (expected_rx_count > 0 && batch_rx_frame >= expected_rx_count) begin
        `uvm_info("MAC_STATUS_MONITOR", "Expected RX count reached. Triggering rx_done_event.",
                  UVM_LOW)
        rx_done_event.trigger();
        batch_rx_frame = 0; // reset for next test block
        expected_rx_count = 0;
      end
    end
  endtask : run_phase

endclass : mac_status_monitor

`endif // MAC_STATUS_MONITOR_SV
