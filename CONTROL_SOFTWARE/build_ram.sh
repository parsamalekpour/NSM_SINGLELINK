# #!/bin/bash
#Use m4 macro processor to generate 
#m4 <./dualport_ram.vhd_preprocess > ../RTL_VHDL/CONTROL/dualport_ram.vhd
m4 <./dualport_ram_ml571.vhd_preprocess >   ../ML571/RTL_VHDL/CONTROL/dualport_ram.vhd
m4 <./dualport_ram_altera.vhd_preprocess >  ../NSM_SINGLELINK/CONTROL_ALTERA/dualport_ram.vhd
m4 <./dualport_ram_avnet.vhd_preprocess > ../NSM_SINGLELINK/CONTROL_XILINX/dualport_ram.vhd

