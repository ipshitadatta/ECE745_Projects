class i2cmb_generator extends ncsu_component #(wb_transaction);
  `ncsu_register_object(i2cmb_generator)

  localparam bit [1:0] ADDR_CSR  = 2'h0;
  localparam bit [1:0] ADDR_DPR  = 2'h1;
  localparam bit [1:0] ADDR_CMDR = 2'h2;
  localparam bit [1:0] ADDR_FSMR = 2'h3;

  localparam bit [7:0] CMD_WRITE    = 8'h01;
  localparam bit [7:0] CMD_READ_ACK = 8'h02;
  localparam bit [7:0] CMD_READ_NAK = 8'h03;
  localparam bit [7:0] CMD_START    = 8'h04;
  localparam bit [7:0] CMD_STOP     = 8'h05;
  localparam bit [7:0] CMD_SET_BUS  = 8'h06;

  localparam bit [7:0] CSR_EN_IE   = 8'hC0;
  localparam bit [7:0] CSR_EN_NOIE = 8'h80;
  localparam bit [7:0] CSR_DIS     = 8'h00;

  localparam bit [6:0] LOW_SLAVE   = 7'h22;
  localparam bit [6:0] HIGH_SLAVE  = 7'h55;
  localparam bit [7:0] BUS_ID      = 8'h01;

  wb_driver  wb_drv;
  i2c_driver i2c_drv;

  function new(string name = "i2cmb_generator", ncsu_component_base parent = null);
    super.new(name, parent);
  endfunction

  virtual task run();
    string test_type;
    if (!$value$plusargs("TEST_TYPE=%s", test_type))
      test_type = "base";
    $display("i2cmb_generator: TEST_TYPE = %s", test_type);
    case (test_type)
      "base"             : run_base();
      "directed_fsmr"    : run_directed_fsmr();
      "directed_high"    : run_directed_high();
      "directed_read_ack": run_directed_read_ack();
      "directed_data128" : run_directed_data128();
      "directed_wb_gaps" : run_directed_wb_gaps();
      "repeated_start"   : run_repeated_start();
      "abort_test"       : run_abort();
      "arb_lost_write"  : run_arb_lost_write();
      "arb_lost_rstart" : run_arb_lost_rstart();
      "random"           : run_random();
      default            : run_base();
    endcase
    $display("i2cmb_generator: %s complete", test_type);
  endtask

  local task run_base();
    for (int i = 0; i < 96; i++) begin
      i2c_transaction rd;
      rd = new("i2c_read_resp"); rd.op = READ; rd.data = new[1];
      if (i < 32) rd.data[0] = 8'(100 + i);
      else        rd.data[0] = 8'(63 - (i - 32));
      i2c_drv.bl_put(rd);
    end
    dut_init();
    for (int i = 0; i < 32; i++) i2c_write(LOW_SLAVE, 8'(i));
    for (int i = 0; i < 32; i++) i2c_read_nak(LOW_SLAVE);
    for (int i = 0; i < 128; i++) begin
      if (i % 2 == 0) i2c_write(LOW_SLAVE, 8'(64 + i/2));
      else            i2c_read_nak(LOW_SLAVE);
    end
  endtask

  local task run_directed_fsmr();
    bit [7:0] scratch;
    queue_reads(1);
    dut_init();
    wb_read(ADDR_FSMR, scratch);
    wb_write(ADDR_FSMR, 8'hFF);
    wb_read(ADDR_FSMR, scratch);
    wb_read(ADDR_CSR,  scratch);
    wb_write(ADDR_CSR, CSR_EN_NOIE);
    wb_write(ADDR_CSR, CSR_EN_IE);
    wb_write(ADDR_DPR,  BUS_ID);
    wb_write(ADDR_CMDR, CMD_SET_BUS);
    i2c_write(LOW_SLAVE, 8'h10);
    i2c_read_nak(LOW_SLAVE);
    wb_read(ADDR_FSMR, scratch);
  endtask

  local task run_directed_high();
    for (int i = 0; i < 16; i++) begin
      i2c_transaction rd;
      rd = new("rd_high"); rd.op = READ; rd.data = new[1];
      rd.data[0] = 8'(8'hA0 + i);
      i2c_drv.bl_put(rd);
    end
    dut_init();
    for (int i = 0; i < 16; i++) i2c_write(HIGH_SLAVE, 8'(i * 4));
    for (int i = 0; i < 16; i++) i2c_read_nak(HIGH_SLAVE);
    queue_reads(4);
    for (int i = 0; i < 4; i++) i2c_write(LOW_SLAVE, 8'(32 + i));
    for (int i = 0; i < 4; i++) i2c_read_nak(LOW_SLAVE);
  endtask

  local task run_directed_read_ack();
    for (int i = 0; i < 8; i++) begin
      i2c_transaction rd;
      rd = new("rd_ack_multi"); rd.op = READ; rd.data = new[3];
      rd.data[0] = 8'(8'h80 + i*3 + 0);
      rd.data[1] = 8'(8'h80 + i*3 + 1);
      rd.data[2] = 8'(8'h80 + i*3 + 2);
      i2c_drv.bl_put(rd);
    end
    dut_init();
    for (int i = 0; i < 8; i++) i2c_read_multi(LOW_SLAVE, 3);
    queue_reads(4);
    for (int i = 0; i < 4; i++) i2c_write(LOW_SLAVE, 8'(i + 10));
    for (int i = 0; i < 4; i++) i2c_read_nak(LOW_SLAVE);
  endtask

  local task run_directed_data128();
    for (int i = 0; i < 32; i++) begin
      i2c_transaction rd;
      rd = new("rd_high_data"); rd.op = READ; rd.data = new[1];
      rd.data[0] = 8'(128 + i * 4);
      i2c_drv.bl_put(rd);
    end
    dut_init();
    for (int i = 0; i < 32; i++) i2c_write(LOW_SLAVE, 8'(128 + i * 4));
    for (int i = 0; i < 32; i++) i2c_read_nak(LOW_SLAVE);
    for (int i = 0; i < 8; i++) begin
      i2c_transaction rd;
      rd = new("rd_hh"); rd.op = READ; rd.data = new[1];
      rd.data[0] = 8'(200 + i);
      i2c_drv.bl_put(rd);
    end
    for (int i = 0; i < 8; i++) i2c_write(HIGH_SLAVE, 8'(192 + i));
    for (int i = 0; i < 8; i++) i2c_read_nak(HIGH_SLAVE);
  endtask

  local task run_directed_wb_gaps();
    bit [7:0] scratch;
    queue_reads(4);
    dut_init();
    wb_read(ADDR_CSR,  scratch);
    wb_read(ADDR_DPR,  scratch);
    repeat(4) wb_read(ADDR_FSMR, scratch);
    wb_write(ADDR_FSMR, 8'hAA);
    wb_write(ADDR_CSR, CSR_EN_NOIE);
    wb_write(ADDR_CSR, CSR_EN_IE);
    wb_write(ADDR_DPR,  BUS_ID);
    wb_write(ADDR_CMDR, CMD_SET_BUS);
    for (int i = 0; i < 4; i++) i2c_write(LOW_SLAVE, 8'(128 + i * 32));
    for (int i = 0; i < 4; i++) i2c_read_nak(LOW_SLAVE);
  endtask

  local task run_repeated_start();
    for (int i = 0; i < 8; i++) begin
      i2c_transaction rd;
      rd = new("rd_rstart"); rd.op = READ; rd.data = new[1];
      rd.data[0] = 8'(50 + i);
      i2c_drv.bl_put(rd);
    end
    dut_init();
    for (int i = 0; i < 8; i++)
      i2c_repeated_start_write_read(LOW_SLAVE, 8'(i + 5));
    queue_reads(4);
    for (int i = 0; i < 4; i++) i2c_write(HIGH_SLAVE, 8'(64 + i));
    for (int i = 0; i < 4; i++) i2c_read_nak(HIGH_SLAVE);
  endtask

  local task run_abort();
    bit [7:0] scratch;
    queue_reads(4);
    dut_init();
    for (int i = 0; i < 4; i++) i2c_write(LOW_SLAVE, 8'(i));
    for (int i = 0; i < 4; i++) i2c_read_nak(LOW_SLAVE);
    wb_write(ADDR_DPR,  8'h00);
    wb_write(ADDR_CMDR, 8'h00);
    dut_init();
    wb_write(ADDR_CSR, CSR_EN_NOIE);
    wb_write(ADDR_CSR, CSR_EN_IE);
    wb_write(ADDR_DPR,  BUS_ID);
    wb_write(ADDR_CMDR, CMD_SET_BUS);
    wb_write(ADDR_CSR, CSR_DIS);
    wb_read(ADDR_CSR,  scratch);
    wb_write(ADDR_CSR, CSR_EN_IE);
    wb_write(ADDR_DPR,  BUS_ID);
    wb_write(ADDR_CMDR, CMD_SET_BUS);
    queue_reads(4);
    for (int i = 0; i < 4; i++) i2c_write(LOW_SLAVE, 8'(32 + i));
    for (int i = 0; i < 4; i++) i2c_read_nak(LOW_SLAVE);
  endtask

  local task run_random();
    int       num_transfers;
    bit [6:0] raddr;
    bit [7:0] rdata;
    int       rop;
    num_transfers = $urandom_range(60, 100);
    for (int i = 0; i < num_transfers + 20; i++) begin
      i2c_transaction rd;
      rd = new("rd_rand"); rd.op = READ; rd.data = new[1];
      rd.data[0] = $urandom();
      i2c_drv.bl_put(rd);
    end
    dut_init();
    for (int i = 0; i < num_transfers; i++) begin
      raddr = $urandom(); rdata = $urandom(); rop = $urandom_range(0,1);
      if (rop == 0) i2c_write(raddr, rdata);
      else          i2c_read_nak(raddr);
      if ($urandom_range(0,9) == 0) begin
        bit [7:0] scratch; wb_read(ADDR_FSMR, scratch);
      end
    end
  endtask

  local task dut_init();
    wb_write(ADDR_CSR,  CSR_EN_IE);
    wb_write(ADDR_DPR,  BUS_ID);
    wb_write(ADDR_CMDR, CMD_SET_BUS);
  endtask

  local task queue_reads(int n);
    for (int i = 0; i < n; i++) begin
      i2c_transaction rd;
      rd = new("rd_q"); rd.op = READ; rd.data = new[1];
      rd.data[0] = 8'(8'hAA + i);
      i2c_drv.bl_put(rd);
    end
  endtask

  local task wb_write(input bit [1:0] addr, input bit [7:0] data);
    wb_transaction t = new("wb_wr");
    t.addr = addr; t.data = data; t.we = 1'b1;
    wb_drv.bl_put(t);
  endtask

  local task wb_read(input bit [1:0] addr, output bit [7:0] data);
    wb_transaction t = new("wb_rd");
    t.addr = addr; t.we = 1'b0;
    wb_drv.bl_put(t);
    data = t.data;
  endtask

  local task i2c_write(input bit [6:0] addr, input bit [7:0] data);
    wb_write(ADDR_CMDR, CMD_START);
    wb_write(ADDR_DPR,  {addr, 1'b0});
    wb_write(ADDR_CMDR, CMD_WRITE);
    wb_write(ADDR_DPR,  data);
    wb_write(ADDR_CMDR, CMD_WRITE);
    wb_write(ADDR_CMDR, CMD_STOP);
  endtask

  local task i2c_read_nak(input bit [6:0] addr);
    wb_transaction rd_dpr = new("wb_rd_dpr");
    wb_write(ADDR_CMDR, CMD_START);
    wb_write(ADDR_DPR,  {addr, 1'b1});
    wb_write(ADDR_CMDR, CMD_WRITE);
    wb_write(ADDR_CMDR, CMD_READ_NAK);
    rd_dpr.addr = ADDR_DPR; rd_dpr.we = 1'b0;
    wb_drv.bl_put(rd_dpr);
    wb_write(ADDR_CMDR, CMD_STOP);
  endtask

  local task i2c_read_multi(input bit [6:0] addr, input int n_bytes);
    wb_transaction rd_dpr;
    wb_write(ADDR_CMDR, CMD_START);
    wb_write(ADDR_DPR,  {addr, 1'b1});
    wb_write(ADDR_CMDR, CMD_WRITE);
    for (int i = 0; i < n_bytes - 1; i++)
      wb_write(ADDR_CMDR, CMD_READ_ACK);
    wb_write(ADDR_CMDR, CMD_READ_NAK);
    rd_dpr = new("wb_rd_dpr_multi");
    rd_dpr.addr = ADDR_DPR; rd_dpr.we = 1'b0;
    wb_drv.bl_put(rd_dpr);
    wb_write(ADDR_CMDR, CMD_STOP);
  endtask

  local task i2c_repeated_start_write_read(input bit [6:0] addr,
                                            input bit [7:0] wdata);
    wb_transaction rd_dpr = new("wb_rd_rstart");
    wb_write(ADDR_CMDR, CMD_START);
    wb_write(ADDR_DPR,  {addr, 1'b0});
    wb_write(ADDR_CMDR, CMD_WRITE);
    wb_write(ADDR_DPR,  wdata);
    wb_write(ADDR_CMDR, CMD_WRITE);
    wb_write(ADDR_CMDR, CMD_START);
    wb_write(ADDR_DPR,  {addr, 1'b1});
    wb_write(ADDR_CMDR, CMD_WRITE);
    wb_write(ADDR_CMDR, CMD_READ_NAK);
    rd_dpr.addr = ADDR_DPR; rd_dpr.we = 1'b0;
    wb_drv.bl_put(rd_dpr);
    wb_write(ADDR_CMDR, CMD_STOP);
  endtask

  // ================================================================
  //  ARB LOST WRITE
  //  join_any+disable fork: inject arm exits naturally, kills main arm
  //  or main arm exits after arb-lost IRQ, kills inject arm.
  //  Either way: no deadlock.
  // ================================================================
  local task run_arb_lost_write();
    virtual i2c_if vi2c = i2c_drv.configuration.i2c_bus;
    wb_transaction clr;
    dut_init();
    fork
      begin : arb_write_main
        wb_write(ADDR_CMDR, CMD_START);
        wb_write(ADDR_DPR,  {7'h7F, 1'b0});
        wb_write(ADDR_CMDR, CMD_WRITE);   // arb-lost IRQ fires here
      end
      vi2c.inject_arb_lost_write();
    join_any
    disable fork;
    // Clear any pending IRQ (CMDR read does not wait for interrupt)
    clr = new("clr_irq"); clr.addr = ADDR_CMDR; clr.we = 1'b0;
    wb_drv.bl_put(clr);
    // DUT is now in s_idle; slave unblocked by abort_xfer
    dut_init();
    queue_reads(2);
    for (int i = 0; i < 2; i++) i2c_write(LOW_SLAVE, 8'(i+1));
    for (int i = 0; i < 2; i++) i2c_read_nak(LOW_SLAVE);
  endtask

  // ================================================================
  //  ARB LOST RSTART
  //  Full sequence in fork so inject task can count address+data SCL cycles.
  //  inject_arb_lost_rstart detects initial START then counts 18+1 posedges
  //  to reach s_rstart_b, fires arb_force, abort_xfer, exits -> join_any kills main.
  // ================================================================
  local task run_arb_lost_rstart();
    virtual i2c_if vi2c = i2c_drv.configuration.i2c_bus;
    wb_transaction clr;
    queue_reads(2);
    dut_init();
    fork
      begin : arb_rstart_main
        wb_write(ADDR_CMDR, CMD_START);          // initial START
        wb_write(ADDR_DPR,  {LOW_SLAVE, 1'b0}); // address
        wb_write(ADDR_CMDR, CMD_WRITE);           // write address (9 SCL)
        wb_write(ADDR_DPR,  8'h01);              // data
        wb_write(ADDR_CMDR, CMD_WRITE);           // write data   (9 SCL)
        wb_write(ADDR_CMDR, CMD_START);           // repeated START -> arb-lost
      end
      vi2c.inject_arb_lost_rstart();
    join_any
    disable fork;
    // Clear any pending IRQ
    clr = new("clr_irq2"); clr.addr = ADDR_CMDR; clr.we = 1'b0;
    wb_drv.bl_put(clr);
    dut_init();
    for (int i = 0; i < 2; i++) i2c_read_nak(LOW_SLAVE);
  endtask

endclass
