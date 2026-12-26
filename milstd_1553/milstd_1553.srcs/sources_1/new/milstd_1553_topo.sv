//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 26.12.2026 18:40:04
// Design Name: 
// Module Name: milstd_1553_topo
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////

`timescale 1ns/1ps

module milstd_1553_topo (

    // Clock e reset Manchester
    input  logic        clk_m,
    input  logic        reset_m,

    // Interface de recepcao
    input  logic        RX,
    input  logic        RX_n,

    output logic        dado_valido,
    output logic [15:0] dado,
    output logic        sync,
    output logic        paridade_ok,

    // Saidas Manchester
    output logic        TX,
    output logic        TX_n,

    // Clock e reset da entrada de dados
    input  logic        clk_d,
    input  logic        reset_d,

    // Interface de entrada de dados
    input  logic [15:0] dados_tx,
    input  logic        tx_dv,
    input  logic        tx_inicia,
    output logic        tx_pronto

);

    // =====================================
    // Fila de transmissao e codificador
    // =====================================

    fila_transmissao FILA (

        .clk_d     (clk_d),
        .reset_d   (reset_d),

        .dados_tx  (dados_tx),
        .tx_dv     (tx_dv),
        .tx_inicia (tx_inicia),
        .tx_pronto (tx_pronto),

        .clk_m     (clk_m),
        .reset_m   (reset_m),

        .TX        (TX),
        .TX_n      (TX_n)

    );

    // =====================================
    // Decodificador Manchester
    // =====================================

    decodificador_manchester DEC (

        .clk         (clk_m),
        .reset       (reset_m),

        .RX          (RX),
        .RX_n        (RX_n),

        .dado_valido (dado_valido),
        .dado        (dado),
        .sync        (sync),
        .paridade_ok (paridade_ok)

    );

endmodule
