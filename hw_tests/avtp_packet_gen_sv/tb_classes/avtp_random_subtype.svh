class avtp_random_subtype extends avtp_base_packet_gen;

  static int count = 0;

  function new();
    super.new();
    $display("[INFO][AVTP_RANDOM_SUBTYPE] : The random subtype is being generated");
  endfunction

  function subtype_t subtype_gen();
  endfunction

  function avtp_common_hdr_t subtype_header_gen();
    avtp_common_hdr.subtype = $urandom_range(0,255);
    $display("[INFO][AVTP_RANDOM_SUBTYPE] : The Generated subtype is 0x%X", avtp_common_hdr.subtype);
    // 
    count++;
    return avtp_common_hdr;
  endfunction

  function void avtp_packet_gen(ref logic [7:0] q[$]);
    q.push_back(avtp_common_hdr.subtype);
  endfunction

endclass