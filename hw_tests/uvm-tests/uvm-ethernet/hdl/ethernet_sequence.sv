`ifndef ETHERNET_SEQUENCE_SV
`define ETHERNET_SEQUENCE_SV

`include "ethernet_type_pkg.sv"
import ethernet_type_pkg::*;

class ethernet_sequence extends uvm_sequence #(ethernet_seq_item);
  `uvm_object_utils(ethernet_sequence);

  int num_pkt = 1;
  bit is_jumbo = 0;
  bit is_invalid_frame = 0;
  bit is_malformed = 0;
  bit [7:0] crc_payload[];
  int payload_len;

  function new(string name = "ethernet_sequence");
    super.new(name);
  endfunction : new

  virtual task body();
    ethernet_seq_item pkt;
    for(int i=0; i < num_pkt; i++)begin
      pkt = ethernet_seq_item::type_id::create("pkt");

      //Filling the packet fields
      pkt.dest_mac = 48'hBEEFDEADBEEF;
      pkt.src_mac = 48'hCAFECAFECAFE;
      pkt.eth_type = 16'h0800;
      pkt.is_jumbo = is_jumbo;
      pkt.is_invalid_frame = is_invalid_frame;
      pkt.is_malformed = is_malformed;
      // Randomize payload length and content
      if (!pkt.randomize()) begin
        `uvm_error("ETH_SEQ", "Randomization failed for ethernet_seq_item")
      end

      // CRC Calculation Payload

      payload_len = pkt.data.size();
      crc_payload = new[payload_len > MIN_ETH_PAYLOAD ? payload_len : MIN_ETH_PAYLOAD];
      for (int i = 0; i < payload_len; i++) begin
        crc_payload[i] = pkt.data[i];
      end

      for (int j = payload_len; j < MIN_ETH_PAYLOAD; j++) begin
        crc_payload[j] = 8'h00;
      end

      pkt.crc = calculate_crc(pkt.dest_mac, pkt.src_mac,
                              pkt.eth_type, crc_payload);

      `uvm_info("ETH_SEQ", $sformatf("Randomized packet no: %0d and packet:\n%s", 
                i+1,pkt.convert2string()), UVM_HIGH);

      start_item(pkt);
      finish_item(pkt);
    end
  endtask : body

  function automatic [31:0] calculate_crc(
    bit [47:0] dest_mac,
    bit [47:0] src_mac,
    bit [15:0] eth_type,
    bit [7:0] data[]
  );
    bit [31:0] crc_val = 32'hFFFFFFFF;

    // Create flat byte stream
    byte full_packet[$];

    // Append dest MAC
    full_packet.push_back(dest_mac[47:40]);
    full_packet.push_back(dest_mac[39:32]);
    full_packet.push_back(dest_mac[31:24]);
    full_packet.push_back(dest_mac[23:16]);
    full_packet.push_back(dest_mac[15:8]);
    full_packet.push_back(dest_mac[7:0]);

    // Append src MAC
    full_packet.push_back(src_mac[47:40]);
    full_packet.push_back(src_mac[39:32]);
    full_packet.push_back(src_mac[31:24]);
    full_packet.push_back(src_mac[23:16]);
    full_packet.push_back(src_mac[15:8]);
    full_packet.push_back(src_mac[7:0]);

    // Append eth_type (16-bit)
    full_packet.push_back(eth_type[15:8]);
    full_packet.push_back(eth_type[7:0]);

    // Append payload
    foreach (data[i]) begin
        full_packet.push_back(data[i]);
    end

    // CRC calculation over flat stream
    foreach (full_packet[i]) begin
        crc_val = crc(crc_val, full_packet[i]);
    end

    return ~crc_val;
  endfunction : calculate_crc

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
endclass : ethernet_sequence

`endif
