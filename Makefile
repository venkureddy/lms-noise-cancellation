sim:
	iverilog -g2012 -o results/sim.out rtl/lms_filter.v tb/tb_lms_filter.v
	vvp results/sim.out
