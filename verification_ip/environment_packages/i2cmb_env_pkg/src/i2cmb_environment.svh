class i2cmb_environment extends ncsu_component #(wb_transaction);
  `ncsu_register_object(i2cmb_environment)
  i2cmb_env_configuration configuration;
  wb_agent          wb_agt;
  i2c_agent         i2c_agt;
  i2cmb_generator   generator;
  i2cmb_predictor   predictor;
  i2cmb_scoreboard  scoreboard;
  i2cmb_coverage    coverage;
  function new(string name = "i2cmb_environment", ncsu_component_base parent = null);
    super.new(name, parent);
  endfunction
  function void set_configuration(i2cmb_env_configuration cfg);
    configuration = cfg;
  endfunction
  virtual function void build();
    super.build();
    wb_agt  = new("wb_agent",  this);
    i2c_agt = new("i2c_agent", this);
    wb_agt.set_configuration(configuration.wb_cfg);
    i2c_agt.set_configuration(configuration.i2c_cfg);
    wb_agt.build();
    i2c_agt.build();
    predictor  = new("i2cmb_predictor",  this);
    scoreboard = new("i2cmb_scoreboard", this);
    coverage   = new("i2cmb_coverage",   this);
    generator  = new("i2cmb_generator",  this);
    generator.wb_drv  = wb_agt.driver;
    generator.i2c_drv = i2c_agt.driver;
    wb_agt.monitor.predictor     = predictor;
    wb_agt.monitor.coverage      = coverage;
    wb_agt.monitor.wb_coverage_h = wb_agt.coverage;
    predictor.scoreboard         = scoreboard;
    i2c_agt.monitor.scoreboard   = scoreboard;
    i2c_agt.monitor.coverage     = i2c_agt.coverage;
  endfunction
  virtual task run();
    fork
      wb_agt.run();
      i2c_agt.run();
    join_none
    generator.run();
    scoreboard.report();
  endtask
endclass
