class avtp_alter_subtype;

  avtp_common_hdr_t avtp_common_hdr;
  bit8 stream_rnd;
  static int count = 0;

  function new();
    $display("[INFO][AVTP_ALTER_SUBTYPE] : The Alternative Packet is being Generated");
    count++;
  endfunction

  virtual function avtp_common_hdr_t random_alter();
    subtype_alter_t subtype_alter;
    subtype_alter = subtype_alter.first();
    stream_rnd = $urandom_range(subtype_alter.first(), subtype_alter.last());

    while(stream_rnd != subtype_alter) begin
      for (int i = 0; i < subtype_alter.num() - 1; i++) begin
        if (stream_rnd == subtype_alter) break;
        else subtype_alter = subtype_alter.next();
      end
      if (stream_rnd == subtype_alter) break;
      else stream_rnd = $urandom_range(subtype_alter.first(), subtype_alter.last());
    end
    $display("[INFO][AVTP_ALTER_SUBTYPE] : The subtype of the Alternative header is %s", subtype_alter.name());
    avtp_common_hdr.subtype = stream_rnd;
    avtp_common_hdr.name = subtype_alter.name();
    return avtp_common_hdr;
  endfunction


endclass