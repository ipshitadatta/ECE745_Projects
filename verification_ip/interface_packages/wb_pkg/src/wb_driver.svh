class wb_driver extends ncsu_component #(wb_transaction);
  `ncsu_register_object(wb_driver)

  localparam bit [1:0] ADDR_CMDR = 2'h2;

  wb_configuration configuration;

  function new(string name = "wb_driver", ncsu_component_base parent = null);
    super.new(name, parent);
  endfunction

  function void set_configuration(wb_configuration cfg);
    configuration = cfg;
  endfunction

  virtual task bl_put(input wb_transaction trans);
    if (trans.we) begin
      configuration.wb_bus.master_write(trans.addr, trans.data);
      if (trans.addr == ADDR_CMDR) begin
        bit [7:0] scratch;
        configuration.wb_bus.wait_for_interrupt();
        configuration.wb_bus.master_read(ADDR_CMDR, scratch);
      end
    end else begin
      configuration.wb_bus.master_read(trans.addr, trans.data);
    end
  endtask

endclass
