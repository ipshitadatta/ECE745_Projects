onerror resume
wave tags  sim
wave update off

delete wave *

# -- Wishbone Signals ------------------------------------------
add wave -group "WB Signals" /top/DUT/clk_i
add wave -group "WB Signals" /top/DUT/rst_i
add wave -group "WB Signals" /top/DUT/cyc_i
add wave -group "WB Signals" /top/DUT/stb_i
add wave -group "WB Signals" /top/DUT/ack_o
add wave -group "WB Signals" -radix hex /top/DUT/adr_i
add wave -group "WB Signals" /top/DUT/we_i
add wave -group "WB Signals" -radix hex /top/DUT/dat_i
add wave -group "WB Signals" -radix hex /top/DUT/dat_o
add wave -group "WB Signals" /top/DUT/irq

# -- I2C Bus Signals (all 16 buses) ---------------------------
add wave -group "I2C Signals" -radix hex /top/DUT/scl_i
add wave -group "I2C Signals" -radix hex /top/DUT/sda_i
add wave -group "I2C Signals" -radix hex /top/DUT/scl_o
add wave -group "I2C Signals" -radix hex /top/DUT/sda_o

# -- I2C Bus #5 (VHDL bus 5 = SV bit 10, since 15-5=10) -------
add wave -group "I2C bus #5" /top/scl(10)
add wave -group "I2C bus #5" /top/sda(10)

wave zoom full
wave update on
