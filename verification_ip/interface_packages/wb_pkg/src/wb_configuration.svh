class wb_configuration extends ncsu_configuration;
  `ncsu_register_object(wb_configuration)

  virtual wb_if #(.ADDR_WIDTH(2), .DATA_WIDTH(8)) wb_bus;

  function new(string name = "wb_configuration");
    super.new(name);
  endfunction

endclass
