#!/bin/bash
#Compile source files.  Note size optimisation.
echo BUILDING ML571
zpu-elf-gcc -g -Os -phi -Wall -Wl,--relax -Wl,--gc-sections -I `pwd`/SRC/ML571 -D PLAT_ML571 \
                     `pwd`/SRC/ML571/format_utils.c \
                     `pwd`/SRC/ML571/i2c.c \
                     `pwd`/SRC/ML571/main.c \
                     `pwd`/SRC/ML571/miniuart.c \
                     `pwd`/SRC/ML571/platform.c\
                     `pwd`/SRC/ML571/config_genlock.c\
                     `pwd`/SRC/ML571/debug.c\
                     `pwd`/SRC/ML571/reg.c\
                     -o ml571.elf  
echo BUILDING AVNET
zpu-elf-gcc -g -Os -phi -Wall -Wl,--relax -Wl,--gc-sections -I `pwd`/SRC/AVNET -D PLAT_AVNET \
                     `pwd`/SRC/avnet/format_utils.c \
                     `pwd`/SRC/avnet/i2c.c \
                     `pwd`/SRC/avnet/main.c \
                     `pwd`/SRC/avnet/miniuart.c \
                     `pwd`/SRC/avnet/platform.c\
                     `pwd`/SRC/avnet/config_genlock.c\
                     `pwd`/SRC/avnet/debug.c\
                     `pwd`/SRC/avnet/reg.c\
                     -o avnet.elf  
echo BUILDING ALTERA
zpu-elf-gcc -g -Os -phi -Wall -Wl,--relax -Wl,--gc-sections -I `pwd`/SRC/ALTERA -D PLAT_ALTERA \
                     `pwd`/SRC/altera/format_utils.c \
                     `pwd`/SRC/altera/i2c.c \
                     `pwd`/SRC/altera/main.c \
                     `pwd`/SRC/altera/miniuart.c \
                     `pwd`/SRC/altera/platform.c\
                     `pwd`/SRC/altera/config_genlock.c\
                     `pwd`/SRC/altera/debug.c\
                     `pwd`/SRC/altera/reg.c\
                     -o altera.elf  
zpu-elf-objdump --disassemble-all -S >ml571.dis ml571.elf
zpu-elf-objdump --disassemble-all -S >avnet.dis avnet.elf
zpu-elf-objdump --disassemble-all -S >altera.dis altera.elf

zpu-elf-objcopy -O binary ml571.elf ml571.bin
zpu-elf-objcopy -O binary avnet.elf avnet.bin
zpu-elf-objcopy -O binary altera.elf altera.bin

java -classpath ./simulator/zpusim.jar com.zylin.zpu.simulator.tools.MakeRam ml571.bin >ml571.ram
java -classpath ./simulator/zpusim.jar com.zylin.zpu.simulator.tools.MakeRam altera.bin >altera.ram
java -classpath ./simulator/zpusim.jar com.zylin.zpu.simulator.tools.MakeRam avnet.bin >avnet.ram

sh build_ram.sh
ml571ramsize=`tail -n 1 ml571.ram`
alteraramsize=`tail -n 1 altera.ram`
avnetramsize=`tail -n 1 avnet.ram`

echo ML571  Compiled size: ${ml571ramsize:0:4} / 4096 
echo Altera Compiled size: ${alteraramsize:0:4} / 4096 
echo Avnet  Compiled size: ${avnetramsize:0:4} / 4096 
