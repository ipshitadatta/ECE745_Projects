class wb_monitor extends ncsu_component #(wb_transaction);
  `ncsu_register_object(wb_monitor)
  wb_configuration                 configuration;
  ncsu_component #(wb_transaction) predictor;
  ncsu_component #(wb_transaction) coverage;
  ncsu_component #(wb_transaction) wb_coverage_h;
  function new(string name = "wb_monitor", ncsu_component_base parent = null);
    super.new(name, parent);
  endfunction
  function void set_configuration(wb_configuration cfg);
    configuration = cfg;
  endfunction
  virtual task run();
    wb_transaction trans;
    forever begin
      trans = new("wb_monitored");
      configuration.wb_bus.master_monitor(trans.addr, trans.data, trans.we);
      if (predictor    != null) predictor.nb_put(trans);
      if (coverage     != null) coverage.nb_put(trans);
      if (wb_coverage_h != null) wb_coverage_h.nb_put(trans);
    end
  endtask
endclass
