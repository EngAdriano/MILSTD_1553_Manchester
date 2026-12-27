# =====================================================
# PROJETO FINAL - MIL-STD-1553
# Arquivo: milstd_1553.xdc
# =====================================================

# -----------------------------------------------------
# 1. CLOCK DO DOMINIO DE DADOS
# Frequencia maxima: 100 MHz
# Periodo: 10 ns
# -----------------------------------------------------

create_clock -name clk_d \
    -period 10.000 \
    -waveform {0.000 5.000} \
    [get_ports clk_d]


# -----------------------------------------------------
# 2. CLOCK DO DOMINIO MANCHESTER
# Frequencia: 16 MHz
# Periodo: 62,5 ns
# -----------------------------------------------------

create_clock -name clk_m \
    -period 62.500 \
    -waveform {0.000 31.250} \
    [get_ports clk_m]


# -----------------------------------------------------
# 3. CDC - SINCRONIZADOR DE REQUISICAO
# Exclui somente a entrada do primeiro flip-flop
# -----------------------------------------------------

set_false_path \
    -from [get_clocks clk_d] \
    -to [get_pins FILA/req_ff1_reg/D]


# -----------------------------------------------------
# 4. CDC - SINCRONIZADOR DE CONFIRMACAO
# Exclui somente a entrada do primeiro flip-flop
# -----------------------------------------------------

set_false_path \
    -from [get_clocks clk_m] \
    -to [get_pins FILA/ack_ff1_reg/D]


# -----------------------------------------------------
# 5. CDC - BARRAMENTO QUANTIDADE
# Atraso maximo de um periodo de clk_m
# -----------------------------------------------------

set_max_delay 62.500 -datapath_only \
    -from [get_cells -hierarchical \
        -filter {NAME =~ FILA/quantidade_reg*}] \
    -to [get_clocks clk_m]


# -----------------------------------------------------
# 6. CDC - BARRAMENTO DE DADOS DA MEMORIA
# Atraso maximo de um periodo de clk_m
# -----------------------------------------------------

set_max_delay 62.500 -datapath_only \
    -from [get_clocks clk_d] \
    -to [get_pins -hierarchical \
        -filter {NAME =~ FILA/bits_reg*/D}]


# =====================================================
# FIM DO ARQUIVO
# =====================================================