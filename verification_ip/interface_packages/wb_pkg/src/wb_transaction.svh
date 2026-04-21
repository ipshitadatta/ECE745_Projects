class wb_transaction extends ncsu_transaction;
  `ncsu_register_object(wb_transaction)

  bit [1:0] addr;
  bit [7:0] data;
  bit       we;

  function new(string name = "wb_transaction");
    super.new(name);
  endfunction

  virtual function string convert2string();
    return $sformatf("%s addr=0x%0h data=0x%02h we=%0b",
                     super.convert2string(), addr, data, we);
  endfunction

endclass
