//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 26.12.2026 10:26:13
// Design Name: 
// Module Name: codificador_manchester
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

module codificador_manchester (
    input  logic        clk,
    input  logic        reset,
    input  logic [15:0] bits,
    input  logic        sync_t,
    input  logic        gatilho,

    output logic        TX,
    output logic        TX_n,
    output logic        sync
);

    // Estados da maquina de estados
    typedef enum logic [1:0] {
        IDLE,
        SYNC,
        DADOS,
        PARIDADE
    } estado_t;

    estado_t estado;

    // Sinais internos
    logic [5:0]  contador;
    logic [3:0]  indice_bit;
    logic [15:0] dados_reg;
    logic        sync_reg;
    logic        paridade;

    // Calculo da paridade impar
    assign paridade = ~^dados_reg;

    // ==========================================
    // LOGICA SEQUENCIAL
    // ==========================================

    always_ff @(posedge clk) begin
        if (reset) begin
            estado     <= IDLE;
            contador   <= 6'd0;
            indice_bit <= 4'd15;
            dados_reg  <= 16'd0;
            sync_reg   <= 1'b0;
        end
        else begin
            case (estado)

                // Aguarda solicitacao de transmissao
                IDLE: begin
                    if (gatilho) begin
                        dados_reg  <= bits;
                        sync_reg   <= sync_t;
                        contador   <= 6'd0;
                        indice_bit <= 4'd15;
                        estado     <= SYNC;
                    end
                end

                // Transmite SYNC durante 48 ciclos
                SYNC: begin
                    if (contador == 6'd47) begin
                        contador <= 6'd0;
                        estado   <= DADOS;
                    end
                    else begin
                        contador <= contador + 1'b1;
                    end
                end

                // Transmite os 16 bits, do MSB ao LSB
                DADOS: begin
                    if (contador == 6'd15) begin
                        contador <= 6'd0;

                        if (indice_bit == 4'd0) begin
                            estado <= PARIDADE;
                        end
                        else begin
                            indice_bit <= indice_bit - 1'b1;
                        end
                    end
                    else begin
                        contador <= contador + 1'b1;
                    end
                end

                // Transmite o bit de paridade
                PARIDADE: begin
                    if (contador == 6'd15) begin
                        contador <= 6'd0;
                        estado   <= IDLE;
                    end
                    else begin
                        contador <= contador + 1'b1;
                    end
                end

                default: estado <= IDLE;

            endcase
        end
    end

    // ==========================================
    // LOGICA COMBINACIONAL
    // ==========================================

    always_comb begin

        // Valores padrao: barramento livre
        TX   = 1'b0;
        TX_n = 1'b0;
        sync = 1'b0;

        case (estado)

            // Geracao do SYNC
            SYNC: begin
                sync = 1'b1;

                if (contador < 6'd24) begin
                    TX   = sync_reg;
                    TX_n = ~sync_reg;
                end
                else begin
                    TX   = ~sync_reg;
                    TX_n = sync_reg;
                end
            end

            // Codificacao Manchester dos dados
            DADOS: begin
                if (contador < 6'd8) begin
                    TX   = dados_reg[indice_bit];
                    TX_n = ~dados_reg[indice_bit];
                end
                else begin
                    TX   = ~dados_reg[indice_bit];
                    TX_n = dados_reg[indice_bit];
                end
            end

            // Codificacao Manchester da paridade
            PARIDADE: begin
                if (contador < 6'd8) begin
                    TX   = paridade;
                    TX_n = ~paridade;
                end
                else begin
                    TX   = ~paridade;
                    TX_n = paridade;
                end
            end

            default: begin
                TX   = 1'b0;
                TX_n = 1'b0;
                sync = 1'b0;
            end

        endcase
    end

endmodule

