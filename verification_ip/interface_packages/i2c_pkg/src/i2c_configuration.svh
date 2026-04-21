class i2c_configuration extends ncsu_configuration;
  `ncsu_register_object(i2c_configuration)

  virtual i2c_if i2c_bus;

  function new(string name = "i2c_configuration");
    super.new(name);
  endfunction

endclass
