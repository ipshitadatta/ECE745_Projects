`timescale 1ns / 10ps

import i2c_pkg::*;

interface i2c_if #(
    parameter int I2C_ADDR_WIDTH = 7,
    parameter int I2C_DATA_WIDTH = 8
)(
    input wire scl,
    inout triand sda
);

    bit sda_drv   = 1'b1;
    bit arb_force = 1'b0;

    // arb_force pulls SDA low to simulate a competing master
    assign sda = (sda_drv && !arb_force) ? 1'bz : 1'b0;

    task automatic wait_for_i2c_transfer(
        output i2c_op_t                 op,
        output bit [I2C_DATA_WIDTH-1:0] write_data []
    );
        bit [7:0] addr_byte;
        bit [7:0] rx_byte;
        bit [I2C_DATA_WIDTH-1:0] byte_q [$];
        bit stop_seen;

        @(negedge sda iff (scl === 1'b1));

        for (int i = 7; i >= 0; i--) begin
            @(posedge scl);
            addr_byte[i] = sda;
        end
        op = i2c_op_t'(addr_byte[0]);

        @(negedge scl);
        sda_drv = 1'b0;
        @(posedge scl);
        @(negedge scl);
        sda_drv = 1'b1;

        if (op == READ) begin
            write_data = new[0];
            return;
        end

        stop_seen = 0;
        while (!stop_seen) begin
            @(posedge scl);
            rx_byte[7] = sda;

            fork
                begin : detect_stop
                    @(posedge sda iff (scl === 1'b1));
                    stop_seen = 1;
                end
                begin : detect_continue
                    @(negedge scl);
                end
            join_any
            disable fork;

            if (stop_seen) break;

            for (int i = 6; i >= 0; i--) begin
                @(posedge scl);
                rx_byte[i] = sda;
                @(negedge scl);
            end

            byte_q.push_back(rx_byte);

            sda_drv = 1'b0;
            @(posedge scl);
            @(negedge scl);
            sda_drv = 1'b1;
        end

        write_data = new[byte_q.size()];
        foreach (byte_q[i]) write_data[i] = byte_q[i];
    endtask

    task automatic provide_read_data(
        input  bit [I2C_DATA_WIDTH-1:0] read_data [],
        output bit                      transfer_complete
    );
        bit master_ack;
        transfer_complete = 0;

        foreach (read_data[idx]) begin
            for (int b = 7; b >= 0; b--) begin
                sda_drv = read_data[idx][b];
                @(posedge scl);
                @(negedge scl);
            end
            sda_drv = 1'b1;
            @(posedge scl);
            master_ack = sda;
            @(negedge scl);
            if (master_ack === 1'b1) begin
                transfer_complete = 1;
                break;
            end
        end

        if (!transfer_complete) transfer_complete = 1;
        sda_drv = 1'b1;
    endtask

    task automatic monitor(
        output bit [I2C_ADDR_WIDTH-1:0] addr,
        output i2c_op_t                 op,
        output bit [I2C_DATA_WIDTH-1:0] data []
    );
        bit [7:0] addr_byte;
        bit [7:0] rx_byte;
        bit [I2C_DATA_WIDTH-1:0] byte_q [$];
        bit stop_seen;

        @(negedge sda iff (scl === 1'b1));

        for (int i = 7; i >= 0; i--) begin
            @(posedge scl);
            addr_byte[i] = sda;
        end
        addr = addr_byte[7:1];
        op   = i2c_op_t'(addr_byte[0]);

        @(posedge scl);
        @(negedge scl);

        stop_seen = 0;
        while (!stop_seen) begin
            @(posedge scl);
            rx_byte[7] = sda;

            fork
                begin : mon_stop
                    @(posedge sda iff (scl === 1'b1));
                    stop_seen = 1;
                end
                begin : mon_cont
                    @(negedge scl);
                end
            join_any
            disable fork;

            if (stop_seen) break;

            for (int i = 6; i >= 0; i--) begin
                @(posedge scl);
                rx_byte[i] = sda;
                @(negedge scl);
            end

            byte_q.push_back(rx_byte);
            @(posedge scl);
            @(negedge scl);
        end

        data = new[byte_q.size()];
        foreach (byte_q[i]) data[i] = byte_q[i];
    endtask

    // ========================================================
    // TASK: inject_arb_lost_write
    // Fires on first SCL posedge during CMD_WRITE address byte.
    // mbit in s_rw_c sees sda_i != d_reg -> mbr_arb_lost -> IRQ fires.
    // wb_driver gets IRQ with AL bit and unblocks naturally - no abort needed.
    // ========================================================
    task automatic inject_arb_lost_write();
        @(posedge scl);      // first SCL rise during address byte write
        arb_force = 1'b1;    // pull SDA low while DUT drives SDA=1
        @(negedge scl);      // mbit s_rw_c detects mismatch -> s_idle
        @(negedge scl);      // let arb-lost propagate -> IRQ
        arb_force = 1'b0;    // release SDA
    endtask

    // ========================================================
    // TASK: inject_arb_lost_rstart
    // Counts 9+9 SCL pulses (addr+data) then fires during s_rstart_b/c.
    // mbit s_rstart_c: scl_i=1 AND sda_i=0 -> mbr_arb_lost -> IRQ fires.
    // ========================================================
    task automatic inject_arb_lost_rstart();
        @(negedge sda iff (scl === 1'b1)); // wait for initial START
        repeat(9) @(posedge scl);           // skip addr byte (8 bits + ACK)
        repeat(9) @(posedge scl);           // skip data byte (8 bits + ACK)
        @(posedge scl);                     // SCL rises in s_rstart_b
        arb_force = 1'b1;                   // SDA=0 while SCL=1 -> arb-lost
        @(negedge scl);
        @(negedge scl);
        arb_force = 1'b0;                   // IRQ fires, wb_driver unblocks
    endtask

endinterface
