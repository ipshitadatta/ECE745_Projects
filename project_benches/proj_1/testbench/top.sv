`timescale 1ns / 10ps

import i2c_pkg::*;

module top();

// ============================================================
// Parameters
// ============================================================
parameter int WB_ADDR_WIDTH  = 2;
parameter int WB_DATA_WIDTH  = 8;
parameter int NUM_I2C_BUSSES = 1;

// ============================================================
// Register addresses
// ============================================================
localparam bit [WB_ADDR_WIDTH-1:0] ADDR_CSR  = 2'h0;
localparam bit [WB_ADDR_WIDTH-1:0] ADDR_DPR  = 2'h1;
localparam bit [WB_ADDR_WIDTH-1:0] ADDR_CMDR = 2'h2;

// ============================================================
// I2C command encodings
// ============================================================
localparam bit [WB_DATA_WIDTH-1:0] I2C_CMD_WRITE    = 8'h01;
localparam bit [WB_DATA_WIDTH-1:0] I2C_CMD_READ_ACK = 8'h02;
localparam bit [WB_DATA_WIDTH-1:0] I2C_CMD_READ_NAK = 8'h03;
localparam bit [WB_DATA_WIDTH-1:0] I2C_CMD_START    = 8'h04;
localparam bit [WB_DATA_WIDTH-1:0] I2C_CMD_STOP     = 8'h05;
localparam bit [WB_DATA_WIDTH-1:0] I2C_CMD_SET_BUS  = 8'h06;

// ============================================================
// I2C slave address under test
// ============================================================
localparam bit [6:0] SLAVE_ADDR = 7'h22;
localparam bit [7:0] BUS_ID     = 8'h01; //using bus 1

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
triand  [NUM_I2C_BUSSES-1:0] scl;
triand  [NUM_I2C_BUSSES-1:0] sda;

// Scratch register used by wait_for_irq
bit [WB_DATA_WIDTH-1:0] rd_scratch;

// Shared read-response counter for i2c_slave_response block
int unsigned read_xfer_count = 0;

// ============================================================
// TASK: wait_for_irq
// Waits for DUT IRQ then reads CMDR to clear it
// ============================================================
task automatic wait_for_irq();
    @(posedge irq);
    wb_bus.master_read(ADDR_CMDR, rd_scratch);
endtask

// ============================================================
// TASK: i2c_write
// Performs a complete I2C WRITE transfer through the DUT:
//   START → slave addr (W) → data byte → STOP
// ============================================================
task automatic i2c_write(
    input bit [6:0] addr,
    input bit [7:0] data
);
    wb_bus.master_write(ADDR_CMDR, I2C_CMD_START);
    wait_for_irq();

    wb_bus.master_write(ADDR_DPR,  {addr, 1'b0});   // addr + WRITE bit
    wb_bus.master_write(ADDR_CMDR, I2C_CMD_WRITE);
    wait_for_irq();

    wb_bus.master_write(ADDR_DPR,  data);
    wb_bus.master_write(ADDR_CMDR, I2C_CMD_WRITE);
    wait_for_irq();

    wb_bus.master_write(ADDR_CMDR, I2C_CMD_STOP);
    wait_for_irq();
endtask

// ============================================================
// TASK: i2c_read
// Performs a complete I2C READ transfer through the DUT:
//   START → slave addr (R) → read 1 byte (NAK) → STOP
// The i2c_slave_response block provides the data via i2c_if.
// ============================================================
task automatic i2c_read(
    input  bit [6:0] addr
);
    wb_bus.master_write(ADDR_CMDR, I2C_CMD_START);
    wait_for_irq();

    wb_bus.master_write(ADDR_DPR,  {addr, 1'b1});   // addr + READ bit
    wb_bus.master_write(ADDR_CMDR, I2C_CMD_WRITE);
    wait_for_irq();

    wb_bus.master_write(ADDR_CMDR, I2C_CMD_READ_NAK);
    wait_for_irq();

    // Read the byte received from slave (in DPR after READ_NAK)
    wb_bus.master_read(ADDR_DPR, rd_scratch);

    wb_bus.master_write(ADDR_CMDR, I2C_CMD_STOP);
    wait_for_irq();
endtask

// ============================================================
// clk_gen — 10 ns clock
// ============================================================
initial begin : clk_gen
    clk = 1'b0;
    forever #5 clk = ~clk;
end

// ============================================================
// rst_gen — 113 ns reset pulse
// ============================================================
initial begin : rst_gen
    rst = 1'b1;
    #113;
    rst = 1'b0;
end

// ============================================================
// i2c_slave_response
// Runs concurrently with test_flow.
// Responds to every I2C transfer on the bus as a slave:
//   - For WRITE: receives and discards data (monitor logs it)
//   - For READ:  provides data via provide_read_data()
//
// Read data schedule:
//   Reads  0 – 31  : return 100, 101, ..., 131  (phase 2)
//   Reads 32 – 95  : return  63,  62, ...,   0  (phase 3)
// ============================================================
initial begin : i2c_slave_response
    i2c_pkg::i2c_op_t           op;
    bit [7:0]                  write_data [];
    bit [7:0]                  read_data  [];
    bit                        xfer_done;

    @(negedge rst);

    forever begin
        i2c_bus.wait_for_i2c_transfer(op, write_data);

        if (op == i2c_pkg::READ) begin
            read_data = new[1];

            if (read_xfer_count < 32)
                read_data[0] = 8'(100 + read_xfer_count);
            else if (read_xfer_count < 96)
                read_data[0] = 8'(63  - (read_xfer_count - 32));
            else
                read_data[0] = 8'hFF; // should not be reached

            i2c_bus.provide_read_data(read_data, xfer_done);
            read_xfer_count++;
        end
    end
end

// ============================================================
// monitor_i2c_bus
// Passively observes the I2C bus and prints each transfer.
// WRITE transfers: "I2C_BUS WRITE Transfer:"
// READ  transfers: "I2C_BUS READ  Transfer:"
// ============================================================
initial begin : monitor_i2c_bus
    i2c_pkg::i2c_op_t  op;
    bit [6:0]          addr;
    bit [7:0]          data [];

    @(negedge rst);

    forever begin
        i2c_bus.monitor(addr, op, data);

        if (op == i2c_pkg::WRITE) begin
            $write("I2C_BUS WRITE Transfer: addr=0x%02h  data=", addr);
            foreach (data[i]) $write("0x%02h ", data[i]);
            $display("");
        end else begin
            $write("I2C_BUS READ  Transfer: addr=0x%02h  data=", addr);
            foreach (data[i]) $write("0x%02h ", data[i]);
            $display("");
        end
    end
end

// ============================================================
// test_flow
//
// Phase 1: Write 32 bytes (0 – 31) to slave
// Phase 2: Read 32 bytes  (slave returns 100 – 131)
// Phase 3: Alternate 128 transfers
//            Writes: data 64 – 127 (incrementing)
//            Reads:  slave returns 63 – 0 (decrementing)
// ============================================================
initial begin : test_flow

    @(negedge rst);
    repeat(3) @(posedge clk);

    // Enable core (bit7) and interrupts (bit6)
    wb_bus.master_write(ADDR_CSR, 8'hC0);

    // Select I2C bus #5 (done once; stays selected)
    wb_bus.master_write(ADDR_DPR,  BUS_ID);
    wb_bus.master_write(ADDR_CMDR, I2C_CMD_SET_BUS);
    wait_for_irq();

    // ----------------------------------------------------------
    // Phase 1: Write 32 incrementing values (0 to 31)
    // ----------------------------------------------------------
    for (int i = 0; i < 32; i++) begin
        i2c_write(SLAVE_ADDR, 8'(i));
    end

    // ----------------------------------------------------------
    // Phase 2: Read 32 values (slave returns 100 to 131)
    // ----------------------------------------------------------
    for (int i = 0; i < 32; i++) begin
        i2c_read(SLAVE_ADDR);
    end

    // ----------------------------------------------------------
    // Phase 3: 128 alternating transfers
    //   Even index → WRITE, data increments 64 → 127
    //   Odd  index → READ,  slave decrements 63 → 0
    // ----------------------------------------------------------
    for (int i = 0; i < 128; i++) begin
        if (i % 2 == 0)
            i2c_write(SLAVE_ADDR, 8'(64 + i / 2));
        else
            i2c_read(SLAVE_ADDR);
    end

    $display("All transfers complete.");
    #100 $finish;

end

// ============================================================
// timeout_watchdog — kills sim if something hangs
// ============================================================
initial begin : timeout_watchdog
    #100_000_000; // 100 ms
    $display("TIMEOUT: simulation exceeded 100 ms");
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
// I2C Slave BFM — connected to bus 0 of the DUT
// ============================================================
// VHDL DUT declares scl/sda as std_logic_vector(0 to g_bus_num-1) — big-endian.
// SystemVerilog tri[NUM_I2C_BUSSES-1:0] is little-endian.
// VHDL bus index N maps to SV bit (NUM_I2C_BUSSES-1-N).
// BUS_ID = 5  →  SV index = 15 - 5 = 10

i2c_if i2c_bus (
    .scl(scl[0]),
    .sda(sda[0])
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
