class i2cmb_scoreboard extends ncsu_component #(i2c_transaction);
  `ncsu_register_object(i2cmb_scoreboard)

  i2c_transaction predicted_q[$];
  i2c_transaction actual_q[$];
  int pass_count = 0;
  int fail_count = 0;

  function new(string name = "i2cmb_scoreboard", ncsu_component_base parent = null);
    super.new(name, parent);
  endfunction

  function void add_predicted(i2c_transaction trans);
    predicted_q.push_back(trans);
    try_compare();
  endfunction

  virtual function void nb_put(input i2c_transaction trans);
    actual_q.push_back(trans);
    try_compare();
  endfunction

  local function void try_compare();
    i2c_transaction predicted, actual;
    bit pass;
    while (predicted_q.size() > 0 && actual_q.size() > 0) begin
      predicted = predicted_q.pop_front();
      actual    = actual_q.pop_front();
      pass      = compare(predicted, actual);
      if (pass) begin
        $display("SCOREBOARD PASS : op=%-5s addr=0x%02h  predicted=%s  actual=%s",
                 predicted.op.name(), predicted.addr,
                 data_str(predicted.data), data_str(actual.data));
        pass_count++;
      end else begin
        $display("SCOREBOARD FAIL : op=%-5s addr=0x%02h  predicted=%s  actual=%s",
                 predicted.op.name(), predicted.addr,
                 data_str(predicted.data), data_str(actual.data));
        fail_count++;
      end
    end
  endfunction

  local function bit compare(i2c_transaction p, i2c_transaction a);
    if (p.op   != a.op)               return 1'b0;
    if (p.addr != a.addr)             return 1'b0;
    if (p.data.size() != a.data.size()) return 1'b0;
    foreach (p.data[i])
      if (p.data[i] != a.data[i])    return 1'b0;
    return 1'b1;
  endfunction

  local function string data_str(bit [7:0] d[]);
    string s = "";
    foreach (d[i]) s = {s, $sformatf("0x%02h ", d[i])};
    return s;
  endfunction

  function void report();
    $display("SCOREBOARD SUMMARY : PASS=%0d  FAIL=%0d", pass_count, fail_count);
  endfunction

endclass
