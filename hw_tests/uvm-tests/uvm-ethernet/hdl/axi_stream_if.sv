`ifndef AXIS_INF_SV
`define AXIS_INF_SV
interface axi_stream_if #(
    parameter int TDATA = 64,
    parameter int TUSER = 1,
    parameter int TDEST = 1,
    parameter int TID = 1
);
    logic aclk;
    logic aresetn;

    logic [TDATA-1:0] tdata;
    logic [TDATA/8-1:0] tkeep;
    logic [TUSER-1:0] tuser;
    logic [TID-1:0] tid;
    logic [TDEST-1:0] tdest;
    logic tvalid;
    logic tready;
    logic tlast;

    modport master (
        output tdata, tvalid, tlast, tuser, tid, tdest, tkeep,
        input  tready
    );

    modport slave (
        input  tdata, tvalid, tlast, tuser, tid, tdest, tkeep,
        output tready
    );

endinterface

`endif 
