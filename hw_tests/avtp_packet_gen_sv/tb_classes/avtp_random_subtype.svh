class avtp_random_subtype extends avtp_base_packet_gen;

  static int count = 0;

  function new();
    super.new();
    $display("[INFO][AVTP_RANDOM_SUBTYPE] : The random subtype is being generated");
    count++;
  endfunction

  function subtype_t subtype_gen();
    subtype = subtype_t'($urandom_range(0,2));
    return subtype;
  endfunction

  function avtp_common_hdr_t subtype_header_gen();
  endfunction

  function void avtp_packet_gen(ref logic [7:0] q[$]);
  endfunction

endclass