`timescale 1ns / 10ps

import ncsu_pkg::*;
import i2c_pkg::*;
import wb_pkg::*;
import i2cmb_env_pkg::*;

module top();

parameter int WB_ADDR_WIDTH  = 2;
parameter int WB_DATA_WIDTH  = 8;
parameter int NUM_I2C_BUSSES = 1;

bit  clk;
bit  rst = 1'b1;
wire cyc, stb, we;
tri1 ack;
wire [WB_ADDR_WIDTH-1:0] adr;
wire [WB_DATA_WIDTH-1:0] dat_wr_o;
wire [WB_DATA_WIDTH-1:0] dat_rd_i;
wire irq;
triand  [NUM_I2C_BUSSES-1:0] scl;
triand  [NUM_I2C_BUSSES-1:0] sda;

wb_if #(
    .ADDR_WIDTH(WB_ADDR_WIDTH),
    .DATA_WIDTH(WB_DATA_WIDTH)
) wb_bus (
    .clk_i(clk), .rst_i(rst), .irq_i(irq),
    .cyc_o(cyc), .stb_o(stb), .ack_i(ack),
    .adr_o(adr), .we_o(we),
    .cyc_i(), .stb_i(), .ack_o(), .adr_i(), .we_i(),
    .dat_o(dat_wr_o), .dat_i(dat_rd_i)
);

i2c_if i2c_bus (.scl(scl[0]), .sda(sda[0]));

\work.iicmb_m_wb(str) #(
    .g_bus_num(NUM_I2C_BUSSES)
) DUT (
    .clk_i(clk), .rst_i(rst),
    .cyc_i(cyc), .stb_i(stb), .ack_o(ack),
    .adr_i(adr), .we_i(we),
    .dat_i(dat_wr_o), .dat_o(dat_rd_i),
    .irq(irq),
    .scl_i(scl), .sda_i(sda),
    .scl_o(scl), .sda_o(sda)
);

// ---------------------------------------------------------------
// Clock generator
// ---------------------------------------------------------------
initial begin : clk_gen
    clk = 1'b0;
    forever #5 clk = ~clk;
end

// ---------------------------------------------------------------
// Reset generator
// ---------------------------------------------------------------
initial begin : rst_gen
    rst = 1'b1;
    #113;
    rst = 1'b0;
end

// ---------------------------------------------------------------
// Tap FSM state signals from DUT hierarchy
// mbit  fsm_state: 4-bit encoded mbit  state (mbit.vhd  fsm_state port)
// mbyte fsm_state: 4-bit encoded mbyte state (mbyte.vhd fsm_state port)
// ---------------------------------------------------------------
logic [3:0] mbit_state;
logic [3:0] mbyte_state;

assign mbit_state  = DUT.iicmb_m_inst0.mbit_inst0.fsm_state;
assign mbyte_state = DUT.iicmb_m_inst0.mbyte_inst0.fsm_state;

// ---------------------------------------------------------------
// Include FSM covergroup definitions
// ---------------------------------------------------------------
`include "i2cmb_fsm_coverage.svh"

// Instantiate covergroups passing DUT state signals by reference
mbit_state_cg  mbit_cg  = new(mbit_state);
mbyte_state_cg mbyte_cg = new(mbyte_state);

// ---------------------------------------------------------------
// ASSERTION: assert_IRQ_is_set  (testplan 3.5 Interrupt Check)
// Fires when CSR written E=1 IE=0 -> irq must clear within 5 clocks
// ---------------------------------------------------------------
property p_irq_clears_on_ie_reset;
    @(posedge clk) disable iff (rst === 1'b1)
    (cyc && stb && we && (adr == 2'b00) && dat_wr_o[7] && !dat_wr_o[6])
    |-> ##[1:5] !irq;
endproperty

assert_IRQ_is_set: assert property (p_irq_clears_on_ie_reset)
    $display("ASSERT PASS [assert_IRQ_is_set] at time %0t", $time);
else
    $error  ("ASSERT FAIL [assert_IRQ_is_set] at time %0t", $time);

// ---------------------------------------------------------------
// Test flow
// ---------------------------------------------------------------
initial begin : test_flow
    i2cmb_test test;
    virtual wb_if #(2, 8) vwb = wb_bus;
    virtual i2c_if        vi2c = i2c_bus;
    ncsu_config_db #(virtual wb_if #(2, 8))::set("wb_bus", vwb);
    ncsu_config_db #(virtual i2c_if)::set("i2c_bus", vi2c);
    test = new("i2cmb_test");
    test.build();
    wb_bus.wait_for_reset();
    repeat(3) @(posedge clk);
    test.run();
    $finish;
end

// ---------------------------------------------------------------
// Timeout watchdog
// ---------------------------------------------------------------
initial begin : timeout_watchdog
    #200_000_000;
    $display("TIMEOUT: simulation exceeded 200ms");
    $finish;
end

endmodule
