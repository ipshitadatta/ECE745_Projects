export ECE745_PROJECT_HOME ?= $(PWD)/../../..

include $(ECE745_PROJECT_HOME)/verification_ip/ncsu_pkg/Makefile
include $(ECE745_PROJECT_HOME)/verification_ip/interface_packages/wb_pkg/Makefile
include $(ECE745_PROJECT_HOME)/verification_ip/interface_packages/i2c_pkg/Makefile
include $(ECE745_PROJECT_HOME)/verification_ip/environment_packages/i2cmb_env_pkg/Makefile

clean:
	rm -rf work *.wlf transcript qrun.out

comp_I2C_MB:
	vcom -cover f ../rtl/iicmb_int_pkg.vhd
	vcom -cover f ../rtl/iicmb_pkg.vhd
	vcom -cover f ../rtl/mbyte.vhd
	vcom -cover f ../rtl/mbit.vhd
	vcom -cover f ../rtl/bus_state.vhd
	vcom -cover f ../rtl/filter.vhd
	vcom -cover f ../rtl/conditioner.vhd
	vcom -cover f ../rtl/conditioner_mux.vhd
	vcom -cover f ../rtl/iicmb_m.vhd
	vcom -cover f ../rtl/regblock.vhd
	vcom -cover f ../rtl/wishbone.vhd
	vcom -cover f ../rtl/iicmb_m_wb.vhd

comp_bench: comp_ncsu_pkg comp_wb_pkg comp_i2c_pkg comp_i2cmb_env_pkg comp_I2C_MB
	vlog -sv +incdir+$(ECE745_PROJECT_HOME)/verification_ip/ncsu_pkg \
	    ../testbench/top.sv

optimize:
	vopt +acc top -o optimized_debug_top_tb

compile: comp_bench optimize

debug:
	qrun -64 -gui -visualizer -onfinish stop -classdebug -uvmcontrol=all -msgmode both -permit_unmatched_virtual_intf -l run.log -f proj2_filelist.f -sv_seed 123456 -msglimit error -msglimitcount 20 +incdir+$(ECE745_PROJECT_HOME)/verification_ip/ncsu_pkg -do "set IterationLimit 140000; set NoQuitOnFinish 1; coverage attribute -name TESTNAME -value test_top; coverage save -onexit test_top.ucdb; do wave.do" -debug,livesim -qwavedb=+signal+memory=1024+report+parameter+class+assertion+uvm_schematic+msg+classmemory=1024+statictaskfunc -top top -covermultiuserenv -designfile design.bin
