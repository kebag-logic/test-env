module top;

  `include "avtp_packet_gen_pkg.svh"
  avtp_packet_gen avtp_pkt;
  avtp_common_hdr_t avtp_common_hdr;

  initial begin
    avtp_pkt = new();
    avtp_common_hdr = avtp_pkt.gen_random_subtype();
  end

endmodule