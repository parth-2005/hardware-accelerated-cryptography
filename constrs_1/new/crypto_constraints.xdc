set_property PACKAGE_PIN E3 [get_ports clk]							
set_property IOSTANDARD LVCMOS33 [get_ports clk]
create_clock -add -name sys_clk_pin -period 10.00 -waveform {0 5} [get_ports clk]

set_property PACKAGE_PIN C12 [get_ports rst_n]						
set_property IOSTANDARD LVCMOS33 [get_ports rst_n]

set_property PACKAGE_PIN H17 [get_ports s_axis_tready]					
set_property IOSTANDARD LVCMOS33 [get_ports s_axis_tready]
set_property PACKAGE_PIN K15 [get_ports m_axis_tvalid]					
set_property IOSTANDARD LVCMOS33 [get_ports m_axis_tvalid]
set_property PACKAGE_PIN N17 [get_ports m_axis_tready]					
set_property IOSTANDARD LVCMOS33 [get_ports m_axis_tready]

set_property PACKAGE_PIN J15 [get_ports s_axis_tvalid]					
set_property IOSTANDARD LVCMOS33 [get_ports s_axis_tvalid]

set_property BITSTREAM.Config.UnusedPin Pullnone [current_design]
set_property SEVERITY {Warning} [get_drc_checks UCIO-1]
set_property SEVERITY {Warning} [get_drc_checks NSTD-1]

set_property IOSTANDARD LVCMOS33 [get_ports s_axis_tdata*]
set_property IOSTANDARD LVCMOS33 [get_ports m_axis_tdata*]
set_property IOSTANDARD LVCMOS33 [get_ports s_axis_tdest*]
