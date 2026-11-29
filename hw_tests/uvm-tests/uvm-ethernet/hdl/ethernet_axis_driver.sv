/**
 * @file ethernet_axis_driver.sv
 * @brief UVM driver for sending Ethernet frames over AXI-Stream.
 *
 * This driver constructs Ethernet frames from transaction items and
 * drives them over an AXI-Stream interface to the DUT.
 *
 * @author Oguz Kahraman
 * @version 1.0
 * @date 2025-05-29
 * @copyright Kebag Logic
 */

`include "uvm_pkg.sv"
import uvm_pkg::*;
`include "ethernet_seq_item.sv"
`include "parameters.svh"

`ifndef ETHERNET_AXIS_DRIVER_SV
`define ETHERNET_AXIS_DRIVER_SV

`include "ethernet_type_pkg.sv"
import ethernet_type_pkg::*;

/**
 * @class ethernet_axis_driver
 * @extends uvm_driver
 * @brief UVM driver class for transmitting Ethernet frames over AXI-Stream.
 *
 * This driver receives ethernet_seq_items from a sequence and serializes them
 * into AXI-Stream protocol frames for transmission. It also supports frame
 * padding and communicates with a scoreboard via analysis port.
 */
class ethernet_axis_driver extends uvm_driver #(ethernet_seq_item);

  /// UVM factory registration macro
  `uvm_component_utils(ethernet_axis_driver)

  /// Virtual interface handle to drive AXI-Stream signals
  virtual axi_stream_if axis_tx_vif;

  /// Analysis port for sending completed transactions to the scoreboard
  uvm_analysis_port #(ethernet_seq_item) tx_ap;

  /**
   * @brief Constructor
   * @param name Component instance name
   * @param parent Parent UVM component
   */
  function new(string name, uvm_component parent);
    super.new(name,parent);
  endfunction : new

  /**
   * @brief Build phase - initializes analysis port and gets virtual interface from config DB.
   * @param phase Current UVM phase
   */
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    tx_ap = new("tx_ap",this);

    if(!uvm_config_db #(virtual axi_stream_if)::get(this, "","axis_tx_vif", axis_tx_vif))
      `uvm_fatal("ETHERNET_TX_DRIVER",{"Error to get virtual interface :",get_full_name(),".vif"});
  endfunction : build_phase

  /**
   * @brief Run phase - receives sequence items, sends them, and forwards to scoreboard.
   * @param phase Current UVM phase
   */
  task run_phase(uvm_phase phase);
    /// Instantiate placeholder object
    ethernet_seq_item item;

    axis_tx_vif.tvalid <= 'd0;
    axis_tx_vif.tuser <= 'd0;

    forever begin
      /// Getting new sequence item from the sequencer.
      seq_item_port.get_next_item(item);
      /// Never drive a frame while the AXI domain is held in reset
      wait (axis_tx_vif.aresetn === 1'b1);
      `uvm_info("ETHERNET_TX_DRIVER", "Got item, transmitting...",UVM_MEDIUM)
      send_ethernet_frame(item);

      /// Checking and adding padding if necessary but this padding will not be transmited, it is
      /// for only scoreboard comparison.
      padding_ethernet_frame(item);
      /// Writing the sequence item to the analysis port so that the scoreboard can access.
      tx_ap.write(item); // to the scoreboard
      /// Completed sequence item, indicating ready for the next.
      seq_item_port.item_done();
    end
  endtask : run_phase

  /**
   * @brief Pads Ethernet payload to meet minimum Ethernet frame size.
   *
   * This is used only for scoreboard comparison and does not affect actual transmission.
   * @param item Ethernet sequence item to be padded
   */
  task automatic padding_ethernet_frame(ethernet_seq_item item);
    if (item.data.size() < MIN_ETH_PAYLOAD) begin
      int old_size = item.data.size();
      int pad_size = MIN_ETH_PAYLOAD - old_size;
      bit [BYTE_WIDTH-1:0] pad_data[] = new[pad_size];
      foreach(pad_data[i])
        pad_data[i] = 8'h00;
      item.data = { item.data, pad_data };
    end
    else
      item.data = item.data;
  endtask

  /**
   * @brief Serializes and transmits Ethernet frame over AXI-Stream.
   * @param item Ethernet sequence item to be sent
   */
  task automatic send_ethernet_frame(ethernet_seq_item item);
    bit [BYTE_WIDTH-1:0] bytes[];
    bit [AXIS_TDATA_WIDTH-1:0] word;
    int i;

    /// Detecting random generated payload size
    int payload_len = item.data.size();
    /// Adding Header(DEST_MAC_ADDR + SRC_MAC_ADDR + ETH_TYPE) length to the payload size
    int total_len = HEADER_LEN + payload_len;
    /// Creating byte stream array
    bytes = new[total_len];

    /// Filling up the byte stream with Destination MAC address' bytes
    for(i=0; i < DST_MAC_LEN; i++)
      bytes[i] = item.dest_mac[(DST_MAC_LEN * BYTE_WIDTH)-1-(BYTE_WIDTH*i)-:BYTE_WIDTH];

    /// Filling up the byte stream with Source MAC address' bytes
    for(i=0; i < SRC_MAC_LEN; i++)
      bytes[DST_MAC_LEN+i] = item.src_mac[(SRC_MAC_LEN * BYTE_WIDTH)-1-
                            (BYTE_WIDTH*i)-:BYTE_WIDTH];

    /// Filling up the byte stream with EthernetType's bytes
    for(i=0; i < ETH_TYPE_LEN; i++)
      bytes[DST_MAC_LEN+SRC_MAC_LEN+i] = item.eth_type[(ETH_TYPE_LEN * BYTE_WIDTH)-1-
                                          (BYTE_WIDTH*i)-:BYTE_WIDTH];

    /// Filling up the byte stream with Payload's bytes
    for(i=0;i<payload_len;i++)
      bytes[HEADER_LEN+i] = item.data[i];

    /// Align to the clock so that every word is driven right after a rising edge.
    @(posedge axis_tx_vif.aclk);
    /// Converting byte stream to 64-bit AXI-Stream word and call the helper function.
    for(i=0; i <bytes.size(); i=i+AXIS_WORD_BYTES)begin
      word = '0;
      for(int j = 0; j < AXIS_WORD_BYTES; j++)begin
        if((i+j) < bytes.size())
          word[j * BYTE_WIDTH +: BYTE_WIDTH] = bytes[i+j];
      end
      /// The simulation time is registered for the first word in order to calculate latency.
      if(i==0)begin
        item.start_time = $realtime;
      end
      /// Send AXI word with appropriate tlast and tkeep.
      drive_axis_word(word, ((i+AXIS_WORD_BYTES) >= bytes.size()),
                    ((i+AXIS_WORD_BYTES) >= bytes.size() ? bytes.size() - i : AXIS_WORD_BYTES));
    end
    /// Release the bus after the last accepted word.
    axis_tx_vif.tvalid <= 'd0;
    axis_tx_vif.tdata <= 'd0;
    axis_tx_vif.tlast <= 'd0;
  endtask : send_ethernet_frame

  /**
   * @brief Drives an AXI-Stream word on the interface.
   *
   * Must be called right after a rising edge of aclk. Signals are driven with nonblocking
   * assignments so the DUT samples them on the next edge, and the task returns on the edge
   * where tready is sampled high, i.e. when the beat has been accepted.
   * @param tdata Data word
   * @param tlast Indicates last transfer of a frame
   * @param num_bytes Number of valid bytes in tdata
   */
  task automatic drive_axis_word(bit [AXIS_TDATA_WIDTH-1:0] tdata, bit tlast,
                      int num_bytes);
    axis_tx_vif.tvalid <= 'd1;
    axis_tx_vif.tdata <= tdata;
    axis_tx_vif.tlast <= tlast;
    axis_tx_vif.tkeep <= calculate_tkeep(num_bytes);
    /// tuser on tlast marks a bad frame for the MAC, frames from the driver are always good
    axis_tx_vif.tuser <= 'd0;
    do
      @(posedge axis_tx_vif.aclk);
    while (!axis_tx_vif.tready);
  endtask : drive_axis_word

  /**
   * @brief Calculates the tkeep signal based on number of valid bytes.
   * @param num_bytes Number of valid bytes in the data word
   * @return tkeep signal with one bit per valid byte
   */
  function bit [AXIS_WORD_BYTES-1:0] calculate_tkeep(int num_bytes);
    bit [AXIS_WORD_BYTES-1:0] tkeep;
    tkeep = '0;
    for(int i=0; i<num_bytes; i++)
      tkeep[i] = 1'b1;
    return tkeep;
  endfunction : calculate_tkeep

endclass : ethernet_axis_driver

`endif // ETHERNET_AXIS_DRIVER_SV
