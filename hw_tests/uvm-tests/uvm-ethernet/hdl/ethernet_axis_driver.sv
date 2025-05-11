`include "uvm_pkg.sv"
import uvm_pkg::*;
`include "ethernet_seq_item.sv"
`ifndef ETHERNET_DRIVER_SV
`define ETHERNET_DRIVER_SV
class ethernet_axis_driver extends uvm_driver #(ethernet_seq_item);
  `uvm_component_utils(ethernet_axis_driver)
  
  virtual axi_stream_if axis_tx_vif;
  uvm_analysis_port #(ethernet_seq_item) tx_ap;
  uvm_analysis_port #(ethernet_seq_item) raw_crc_pkt_ap;

  function new(string name, uvm_component parent);
    super.new(name,parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    tx_ap = new("tx_ap",this);
    raw_crc_pkt_ap = new("raw_crc_pkt_ap", this);
    if(!uvm_config_db #(virtual axi_stream_if)::get(this, "","axis_tx_vif", axis_tx_vif))
      `uvm_fatal("ETHERNET_DRIVER",{"Error to get virtual interface :",get_full_name(),".vif"});
  endfunction

  task run_phase(uvm_phase phase);
    ethernet_seq_item item;
    ethernet_seq_item cloned_item;
    ethernet_seq_item rx_sc_cloned_item;

    @(posedge axis_tx_vif.tready);
    repeat (5) @(posedge axis_tx_vif.aclk);

    forever begin
      seq_item_port.get_next_item(item);
      $cast(cloned_item,item.clone());
      $cast(rx_sc_cloned_item,item.clone());
      padding_ethernet_frame(rx_sc_cloned_item);
      padding_ethernet_frame(cloned_item);
      raw_crc_pkt_ap.write(rx_sc_cloned_item);
      cloned_item.crc = calculate_crc(cloned_item);
      `uvm_info("ETHERNET_DRIVER", "Got item, transmitting...",UVM_MEDIUM)
      send_ethernet_frame(item);
      seq_item_port.item_done();
      cloned_item.start_time = item.start_time;
      tx_ap.write(cloned_item); // to the scoreboard
    end
  endtask

  task automatic padding_ethernet_frame(ethernet_seq_item item);
    if (item.data.size() < 46) begin
      int old_size = item.data.size();
      int pad_size = 46 - old_size;
      bit [7:0] pad_data[] = new[pad_size];
      foreach(pad_data[i])
        pad_data[i] = 8'h00;
      item.data = { item.data, pad_data };
    end
    else
      item.data = item.data;
  endtask

  task automatic send_ethernet_frame(ethernet_seq_item item);
    bit [7:0] bytes[];
    bit [63:0] word;
    int i;

    int payload_len = item.data.size();
    int total_len = 6 + 6 + 2 + payload_len;
    bytes = new[total_len];

    for(i=0;i<6;i++)
      bytes[i] = item.dest_mac[47-8*i-:8];

    for(i=0;i<6;i++)
      bytes[6+i] = item.src_mac[47-8*i-:8];
    
    bytes[12] = item.eth_type[15:8];
    bytes[13] = item.eth_type[7:0];

    for(i=0;i<payload_len;i++)
      bytes[14+i] = item.data[i];

    for(i=0; i <bytes.size(); i=i+8)begin
      word = '0;
      for(int j=0; j<8;j++)begin
        if((i+j) < bytes.size())
          word[j*8+:8] = bytes[i+j];
      end
      if(i==0)begin
        item.start_time = $realtime;
      end
      drive_axis_word(word, ((i+8) >= bytes.size()),
                    ((i+8) >= bytes.size() ? bytes.size() - i : 8));
    end
  endtask

  task automatic drive_axis_word(bit [63:0] tdata, bit tlast,
                      int num_bytes);
    @(posedge axis_tx_vif.aclk)
    wait( axis_tx_vif.tready);
    axis_tx_vif.tvalid = 'd1;
    axis_tx_vif.tdata = tdata;
    axis_tx_vif.tlast = tlast;
    axis_tx_vif.tkeep = calculate_tkeep(num_bytes);
    wait( axis_tx_vif.tready && axis_tx_vif.tvalid);
    @(posedge axis_tx_vif.aclk)
    axis_tx_vif.tvalid = 'd0;
    axis_tx_vif.tdata = 'd0;
    axis_tx_vif.tlast = 'd0;
  endtask

  function bit [7:0] calculate_tkeep(int num_bytes);
    bit [7:0] tkeep;
    tkeep = 8'b0;
    for(int i=0; i<num_bytes; i++)
      tkeep[i] = 1'b1;
    return tkeep;
  endfunction

  function automatic [31:0] calculate_crc(input ethernet_seq_item item);
    bit [31:0] crc_val = 32'hFFFFFFFF;

    // Create flat byte stream
    byte full_packet[$];

    // Append dest MAC
    full_packet.push_back(item.dest_mac[47:40]);
    full_packet.push_back(item.dest_mac[39:32]);
    full_packet.push_back(item.dest_mac[31:24]);
    full_packet.push_back(item.dest_mac[23:16]);
    full_packet.push_back(item.dest_mac[15:8]);
    full_packet.push_back(item.dest_mac[7:0]);

    // Append src MAC
    full_packet.push_back(item.src_mac[47:40]);
    full_packet.push_back(item.src_mac[39:32]);
    full_packet.push_back(item.src_mac[31:24]);
    full_packet.push_back(item.src_mac[23:16]);
    full_packet.push_back(item.src_mac[15:8]);
    full_packet.push_back(item.src_mac[7:0]);

    // Append eth_type (16-bit)
    full_packet.push_back(item.eth_type[15:8]);
    full_packet.push_back(item.eth_type[7:0]);

    // Append payload
    foreach (item.data[i]) begin
        full_packet.push_back(item.data[i]);
    end

    // CRC calculation over flat stream
    foreach (full_packet[i]) begin
        crc_val = crc(crc_val, full_packet[i]);
    end

    return ~crc_val;
endfunction

// CRC calculation function

// THIS IS GENERATED VERILOG CODE.
// https://bues.ch/h/crcgen
// 
// This code is Public Domain.
// Permission to use, copy, modify, and/or distribute this software for any
// purpose with or without fee is hereby granted.
// 
// THE SOFTWARE IS PROVIDED "AS IS" AND THE AUTHOR DISCLAIMS ALL WARRANTIES
// WITH REGARD TO THIS SOFTWARE INCLUDING ALL IMPLIED WARRANTIES OF
// MERCHANTABILITY AND FITNESS. IN NO EVENT SHALL THE AUTHOR BE LIABLE FOR ANY
// SPECIAL, DIRECT, INDIRECT, OR CONSEQUENTIAL DAMAGES OR ANY DAMAGES WHATSOEVER
// RESULTING FROM LOSS OF USE, DATA OR PROFITS, WHETHER IN AN ACTION OF CONTRACT,
// NEGLIGENCE OR OTHER TORTIOUS ACTION, ARISING OUT OF OR IN CONNECTION WITH THE
// USE OR PERFORMANCE OF THIS SOFTWARE.

// CRC polynomial coefficients: x^32 + x^26 + x^23 + x^22 + x^16 + x^12 + x^11 + x^10 + x^8 + x^7 +
//                              x^5 + x^4 + x^2 + x + 1
//                              0xEDB88320 (hex)
// CRC width:                   32 bits
// CRC shift direction:         right (little endian)
// Input word width:            8 bits

function automatic [31:0] crc;
  input [31:0] crcIn;
  input [7:0] data;
  begin
  crc[0] = crcIn[2] ^ crcIn[8] ^ data[2];
  crc[1] = crcIn[0] ^ crcIn[3] ^ crcIn[9] ^ data[0] ^ data[3];
  crc[2] = crcIn[0] ^ crcIn[1] ^ crcIn[4] ^ crcIn[10] ^ data[0] ^ data[1] ^ data[4];
  crc[3] = crcIn[1] ^ crcIn[2] ^ crcIn[5] ^ crcIn[11] ^ data[1] ^ data[2] ^ data[5];
  crc[4] = crcIn[0] ^ crcIn[2] ^ crcIn[3] ^ crcIn[6] ^ crcIn[12] ^ data[0] ^ data[2] ^ data[3] ^
         data[6];
  crc[5] = crcIn[1] ^ crcIn[3] ^ crcIn[4] ^ crcIn[7] ^ crcIn[13] ^ data[1] ^ data[3] ^ data[4] ^
         data[7];
  crc[6] = crcIn[4] ^ crcIn[5] ^ crcIn[14] ^ data[4] ^ data[5];
  crc[7] = crcIn[0] ^ crcIn[5] ^ crcIn[6] ^ crcIn[15] ^ data[0] ^ data[5] ^ data[6];
  crc[8] = crcIn[1] ^ crcIn[6] ^ crcIn[7] ^ crcIn[16] ^ data[1] ^ data[6] ^ data[7];
  crc[9] = crcIn[7] ^ crcIn[17] ^ data[7];
  crc[10] = crcIn[2] ^ crcIn[18] ^ data[2];
  crc[11] = crcIn[3] ^ crcIn[19] ^ data[3];
  crc[12] = crcIn[0] ^ crcIn[4] ^ crcIn[20] ^ data[0] ^ data[4];
  crc[13] = crcIn[0] ^ crcIn[1] ^ crcIn[5] ^ crcIn[21] ^ data[0] ^ data[1] ^ data[5];
  crc[14] = crcIn[1] ^ crcIn[2] ^ crcIn[6] ^ crcIn[22] ^ data[1] ^ data[2] ^ data[6];
  crc[15] = crcIn[2] ^ crcIn[3] ^ crcIn[7] ^ crcIn[23] ^ data[2] ^ data[3] ^ data[7];
  crc[16] = crcIn[0] ^ crcIn[2] ^ crcIn[3] ^ crcIn[4] ^ crcIn[24] ^ data[0] ^ data[2] ^ data[3] ^
          data[4];
  crc[17] = crcIn[0] ^ crcIn[1] ^ crcIn[3] ^ crcIn[4] ^ crcIn[5] ^ crcIn[25] ^ data[0] ^ data[1] ^
          data[3] ^ data[4] ^ data[5];
  crc[18] = crcIn[0] ^ crcIn[1] ^ crcIn[2] ^ crcIn[4] ^ crcIn[5] ^ crcIn[6] ^ crcIn[26] ^ data[0] ^
          data[1] ^ data[2] ^ data[4] ^ data[5] ^ data[6];
  crc[19] = crcIn[1] ^ crcIn[2] ^ crcIn[3] ^ crcIn[5] ^ crcIn[6] ^ crcIn[7] ^ crcIn[27] ^ data[1] ^
          data[2] ^ data[3] ^ data[5] ^ data[6] ^ data[7];
  crc[20] = crcIn[3] ^ crcIn[4] ^ crcIn[6] ^ crcIn[7] ^ crcIn[28] ^ data[3] ^ data[4] ^ data[6] ^
          data[7];
  crc[21] = crcIn[2] ^ crcIn[4] ^ crcIn[5] ^ crcIn[7] ^ crcIn[29] ^ data[2] ^ data[4] ^ data[5] ^
          data[7];
  crc[22] = crcIn[2] ^ crcIn[3] ^ crcIn[5] ^ crcIn[6] ^ crcIn[30] ^ data[2] ^ data[3] ^ data[5] ^
          data[6];
  crc[23] = crcIn[3] ^ crcIn[4] ^ crcIn[6] ^ crcIn[7] ^ crcIn[31] ^ data[3] ^ data[4] ^ data[6] ^
          data[7];
  crc[24] = crcIn[0] ^ crcIn[2] ^ crcIn[4] ^ crcIn[5] ^ crcIn[7] ^ data[0] ^ data[2] ^ data[4] ^
          data[5] ^ data[7];
  crc[25] = crcIn[0] ^ crcIn[1] ^ crcIn[2] ^ crcIn[3] ^ crcIn[5] ^ crcIn[6] ^ data[0] ^ data[1] ^
          data[2] ^ data[3] ^ data[5] ^ data[6];
  crc[26] = crcIn[0] ^ crcIn[1] ^ crcIn[2] ^ crcIn[3] ^ crcIn[4] ^ crcIn[6] ^ crcIn[7] ^ data[0] ^
          data[1] ^ data[2] ^ data[3] ^ data[4] ^ data[6] ^ data[7];
  crc[27] = crcIn[1] ^ crcIn[3] ^ crcIn[4] ^ crcIn[5] ^ crcIn[7] ^ data[1] ^ data[3] ^ data[4] ^
          data[5] ^ data[7];
  crc[28] = crcIn[0] ^ crcIn[4] ^ crcIn[5] ^ crcIn[6] ^ data[0] ^ data[4] ^ data[5] ^ data[6];
  crc[29] = crcIn[0] ^ crcIn[1] ^ crcIn[5] ^ crcIn[6] ^ crcIn[7] ^ data[0] ^ data[1] ^ data[5] ^
          data[6] ^ data[7];
  crc[30] = crcIn[0] ^ crcIn[1] ^ crcIn[6] ^ crcIn[7] ^ data[0] ^ data[1] ^ data[6] ^ data[7];
  crc[31] = crcIn[1] ^ crcIn[7] ^ data[1] ^ data[7];
  end
endfunction

endclass

`endif 
