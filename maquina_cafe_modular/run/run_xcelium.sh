#!/bin/bash
# ============================================================
# Compilacao e simulacao RTL da Maquina de Cafe Inteligente
# Simulador: Cadence Xcelium (xrun)
#
# Uso:
#   bash run_xcelium.sh          # simulacao em batch (linha de comando)
#   bash run_xcelium.sh gui      # abre o SimVision com as ondas
#   bash run_xcelium.sh clean    # remove arquivos gerados
# ============================================================
set -e

RTL=../rtl
TB=../tb

# Ordem importa: o pacote de definicoes deve ser compilado primeiro.
FILES="\
$RTL/cafe_pkg.sv \
$RTL/user_interface.sv \
$RTL/credit_control.sv \
$RTL/stock_control.sv \
$RTL/change_generator.sv \
$RTL/coffee_fsm.sv \
$RTL/coffee_machine_top.sv \
$TB/tb_coffee_machine_top.sv"

# Opcoes comuns do xrun
OPTS="-64bit -sv -timescale 1ns/1ps -access +rwc -top tb_coffee_machine_top"

case "$1" in
    gui)
        # Simulacao com interface grafica (SimVision) para ver as ondas.
        xrun $OPTS -gui $FILES
        ;;
    clean)
        rm -rf xcelium.d waves.shm *.vcd *.log *.key *.diag \
               xrun.history .simvision INCA_libs
        echo "Arquivos gerados removidos."
        ;;
    *)
        # Simulacao em batch: imprime o relatorio autochecking no terminal.
        xrun $OPTS $FILES
        ;;
esac
