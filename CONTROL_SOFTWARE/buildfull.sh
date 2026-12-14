#!/bin/bash
#Compile source files.  Note size optimisation.
echo BUILDING ML571
zpu-elf-gcc -g -Os -phi -Wall -Wl,--relax -Wl,--gc-sections -I `pwd`/SRC/ML571 -D PLAT_ML571 \
                     `pwd`/SRC/format_utils.c \
                     `pwd`/SRC/i2c.c \
                     `pwd`/SRC/main.c \
                     `pwd`/SRC/miniuart.c \
                     `pwd`/SRC/platform.c\
                     `pwd`/SRC/config_genlock.c\
                     `pwd`/SRC/debug.c\
                     `pwd`/SRC/reg.c\
                     -o ml571.elf  
echo BUILDING AVNET
zpu-elf-gcc -g -Os -phi -Wall -Wl,--relax -Wl,--gc-sections -I `pwd`/SRC/AVNET -D PLAT_AVNET \
                     `pwd`/SRC/format_utils.c \
                     `pwd`/SRC/i2c.c \
                     `pwd`/SRC/main.c \
                     `pwd`/SRC/miniuart.c \
                     `pwd`/SRC/platform.c\
                     `pwd`/SRC/config_genlock.c\
                     `pwd`/SRC/debug.c\
                     `pwd`/SRC/reg.c\
                     -o avnet.elf  
echo BUILDING ALTERA
zpu-elf-gcc -g -Os -phi -Wall -Wl,--relax -Wl,--gc-sections -I `pwd`/SRC/ALTERA -D PLAT_ALTERA \
                     `pwd`/SRC/format_utils.c \
                     `pwd`/SRC/i2c.c \
                     `pwd`/SRC/main.c \
                     `pwd`/SRC/miniuart.c \
                     `pwd`/SRC/platform.c\
                     `pwd`/SRC/config_genlock.c\
                     `pwd`/SRC/debug.c\
                     `pwd`/SRC/reg.c\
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
