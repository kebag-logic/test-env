module top;

  `include "avtp_packet_gen_pkg.svh"
  avtp_packet_gen avtp_pkt;
  avtp_common_hdr_t avtp_common_hdr;
  logic [7:0] pkt[$];

  initial begin
    avtp_pkt = new();
    avtp_common_hdr = avtp_pkt.gen_random_subtype(pkt);
    $display("[INFO][TOP] : The First byte of the queue is 0x%X", pkt[0]);
  end

endmodule