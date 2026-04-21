`timescale 1ns / 10ps

module top();

// ============================================================
// Parameters
// ============================================================
parameter int WB_ADDR_WIDTH  = 2;
parameter int WB_DATA_WIDTH  = 8;
parameter int NUM_I2C_BUSSES = 16;

// ============================================================
// Register addresses
// ============================================================
localparam bit [WB_ADDR_WIDTH-1:0] ADDR_CSR  = 2'h0;
localparam bit [WB_ADDR_WIDTH-1:0] ADDR_DPR  = 2'h1;
localparam bit [WB_ADDR_WIDTH-1:0] ADDR_CMDR = 2'h2;

// ============================================================
// I2C command encodings
// ============================================================
localparam bit [WB_DATA_WIDTH-1:0] I2C_CMD_WRITE   = 8'h01;
localparam bit [WB_DATA_WIDTH-1:0] I2C_CMD_START   = 8'h04;
localparam bit [WB_DATA_WIDTH-1:0] I2C_CMD_STOP    = 8'h05;
localparam bit [WB_DATA_WIDTH-1:0] I2C_CMD_SET_BUS = 8'h06;

// ============================================================
// Signals
// ============================================================
bit  clk;
bit  rst = 1'b1;
wire cyc, stb, we;
tri1 ack;
wire [WB_ADDR_WIDTH-1:0] adr;
wire [WB_DATA_WIDTH-1:0] dat_wr_o;
wire [WB_DATA_WIDTH-1:0] dat_rd_i;
wire irq;
tri1  [NUM_I2C_BUSSES-1:0] scl;
tri1  [NUM_I2C_BUSSES-1:0] sda;

bit [WB_DATA_WIDTH-1:0] rd_scratch;

// ============================================================
// TASK: wait_for_irq
// Waits for IRQ then reads CMDR to clear the interrupt
// ============================================================
task automatic wait_for_irq();
    @(posedge irq);
    wb_bus.master_read(ADDR_CMDR, rd_scratch);
endtask

// ============================================================
// clk_gen — 10 ns clock
// ============================================================
initial begin : clk_gen
    clk = 1'b0;
    forever #5 clk = ~clk;
end

// ============================================================
// rst_gen — 113 ns reset
// ============================================================
initial begin : rst_gen
    rst = 1'b1;
    #113;
    rst = 1'b0;
end

// ============================================================
// wb_monitoring
// Samples every completed Wishbone transfer on the clock edge
// where cyc, stb, and ack are all high. We watch the raw
// interface signals directly instead of calling master_monitor,
// because cyc_o starts as X before reset_bus() settles and
// !X evaluates as false, causing master_monitor to spin at t=0.
// ============================================================
initial begin : wb_monitoring
    $timeformat(-9, 2, " ns", 8);
    @(negedge rst);
    forever begin
        @(posedge clk iff (cyc === 1'b1 && stb === 1'b1 && ack === 1'b1));
        if (we)
            $display("[%0t] WB WRITE  addr=0x%0h  data=0x%02h", $time, adr, dat_wr_o);
        else
            $display("[%0t] WB READ   addr=0x%0h  data=0x%02h", $time, adr, dat_rd_i);
    end
end

// ============================================================
// test_flow
// Example 1: Enable the IICMB core (Section 6.1)
// Example 3: Write 0x78 to slave 0x22 on I2C bus #5 (Section 6.3)
// ============================================================
initial begin : test_flow

    @(negedge rst);
    repeat(3) @(posedge clk);

    // ---------------------------------------------------
    // Example 1: Enable core (bit7) and interrupts (bit6)
    // ---------------------------------------------------
    wb_bus.master_write(ADDR_CSR, 8'hC0);

    // ---------------------------------------------------
    // Example 3: Write 0x78 to slave 0x22 on bus #5
    // ---------------------------------------------------

    // Steps 1-3: Set I2C bus to bus #5
    wb_bus.master_write(ADDR_DPR,  8'h05);
    wb_bus.master_write(ADDR_CMDR, I2C_CMD_SET_BUS);
    wait_for_irq();

    // Steps 4-5: Issue START
    wb_bus.master_write(ADDR_CMDR, I2C_CMD_START);
    wait_for_irq();

    // Steps 6-8: Send slave address (0x22 << 1 | W=0 = 0x44)
    wb_bus.master_write(ADDR_DPR,  8'h44);
    wb_bus.master_write(ADDR_CMDR, I2C_CMD_WRITE);
    wait_for_irq();

    // Steps 9-11: Send data byte 0x78
    wb_bus.master_write(ADDR_DPR,  8'h78);
    wb_bus.master_write(ADDR_CMDR, I2C_CMD_WRITE);
    wait_for_irq();

    // Steps 12-13: Issue STOP
    wb_bus.master_write(ADDR_CMDR, I2C_CMD_STOP);
    wait_for_irq();

    $display("[%0t] Test complete.", $time);
    #100 $finish;

end

// ============================================================
// timeout_watchdog — kills sim if it hangs
// ============================================================
initial begin : timeout_watchdog
    #200000;
    $display("[%0t] TIMEOUT", $time);
    $finish;
end

// ============================================================
// Wishbone BFM
// ============================================================
wb_if #(
    .ADDR_WIDTH(WB_ADDR_WIDTH),
    .DATA_WIDTH(WB_DATA_WIDTH)
) wb_bus (
    .clk_i(clk),
    .rst_i(rst),
    .cyc_o(cyc),
    .stb_o(stb),
    .ack_i(ack),
    .adr_o(adr),
    .we_o (we),
    .cyc_i(),
    .stb_i(),
    .ack_o(),
    .adr_i(),
    .we_i (),
    .dat_o(dat_wr_o),
    .dat_i(dat_rd_i)
);

// ============================================================
// DUT — IICMB Multi-Bus Controller
// ============================================================
\work.iicmb_m_wb(str) #(
    .g_bus_num(NUM_I2C_BUSSES)
) DUT (
    .clk_i(clk),
    .rst_i(rst),
    .cyc_i(cyc),
    .stb_i(stb),
    .ack_o(ack),
    .adr_i(adr),
    .we_i (we),
    .dat_i(dat_wr_o),
    .dat_o(dat_rd_i),
    .irq  (irq),
    .scl_i(scl),
    .sda_i(sda),
    .scl_o(scl),
    .sda_o(sda)
);

endmodule