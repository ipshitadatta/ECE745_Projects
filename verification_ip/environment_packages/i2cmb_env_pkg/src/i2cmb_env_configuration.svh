class i2cmb_env_configuration extends ncsu_configuration;
  `ncsu_register_object(i2cmb_env_configuration)

  wb_configuration  wb_cfg;
  i2c_configuration i2c_cfg;

  function new(string name = "i2cmb_env_configuration");
    super.new(name);
    wb_cfg  = new("wb_cfg");
    i2c_cfg = new("i2c_cfg");
  endfunction

  function void get_interfaces();
    if (!ncsu_config_db #(virtual wb_if #(2,8))::get("wb_bus", wb_cfg.wb_bus))
      $fatal(1, "i2cmb_env_configuration: wb_bus not found in config_db");
    if (!ncsu_config_db #(virtual i2c_if)::get("i2c_bus", i2c_cfg.i2c_bus))
      $fatal(1, "i2cmb_env_configuration: i2c_bus not found in config_db");
  endfunction

endclass
