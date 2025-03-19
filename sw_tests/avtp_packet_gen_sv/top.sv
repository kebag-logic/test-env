module top;

  import avtp_pkt_common_pkg::*;
  import avtp_control_pkg::*;
  import avtp_alter_pkg::*;
  import avtp_stream_pkg::*;
  `include "avtp_control_subtype.svh"
  `include "avtp_alter_subtype.svh"
  `include "avtp_stream_subtype.svh"

  avtp_common_hdr_t avtp_common_hdr;
  subtype_t subtype_random;
  avtp_control_subtype control_subtype;
  avtp_stream_subtype stream_subtype;
  avtp_alter_subtype alter_subtype;

  initial begin
    subtype_random = subtype_t'($urandom_range(0,2));
  
    case (subtype_random)
      CONTROL_HDR : begin
        control_subtype = new();
        avtp_common_hdr = control_subtype.random_control();
        $display("[INFO][TOP] : avtp_common_hdr.name is %s ", avtp_common_hdr.name);
      end

      STREAM_HDR : begin
        stream_subtype = new();
        avtp_common_hdr = stream_subtype.random_stream();
        $display("[INFO][TOP] : avtp_common_hdr.name is %s ", avtp_common_hdr.name);
      end

      ALTER_HDR : begin
        alter_subtype = new();
        avtp_common_hdr = alter_subtype.random_alter();
        $display("[INFO][TOP] : avtp_common_hdr.name is %s ", avtp_common_hdr.name);
      end

      default : $display("Did not matched !");
    endcase

  end

endmodule