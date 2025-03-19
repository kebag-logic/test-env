class avtp_stream_subtype;

  avtp_common_hdr_t avtp_common_hdr;
  bit8 stream_rnd;
  static int count = 0;

  function new();
    $display("[INFO][AVTP_STREAM_SUBTYPE] : The Stream Packet is being Generated");
    count++;
  endfunction

  virtual function avtp_common_hdr_t random_stream();
    subtype_stream_t subtype_stream;
    subtype_stream = subtype_stream.first();
    stream_rnd = $urandom_range(subtype_stream.first(), subtype_stream.last());

    // Generate random number
    // Check whether generated random number is match with any value in struct
    // Re-generate the random if necessary
    while(stream_rnd != subtype_stream) begin
      for (int i = 0; i < subtype_stream.num() - 1; i++) begin
        if (stream_rnd == subtype_stream) break;
        else subtype_stream = subtype_stream.next();
      end
      if (stream_rnd == subtype_stream) break;
      else stream_rnd = $urandom_range(subtype_stream.first(), subtype_stream.last());
    end
    $display("[INFO][AVTP_STREAM_SUBTYPE] : The subtype of the Stream header is %s", subtype_stream.name());
    avtp_common_hdr.subtype = stream_rnd;
    avtp_common_hdr.name = subtype_stream.name();
    return avtp_common_hdr;
  endfunction

endclass