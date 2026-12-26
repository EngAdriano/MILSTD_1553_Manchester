//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 26.12.2026 14:14:30
// Design Name: 
// Module Name: decodificador_manchester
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

module decodificador_manchester (
    input  logic        clk,
    input  logic        reset,
    input  logic        RX,
    input  logic        RX_n,

    output logic        dado_valido,
    output logic [15:0] dado,
    output logic        sync,
    output logic        paridade_ok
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
    logic        amostra;

    // Logica sequencial do decodificador
    always_ff @(posedge clk) begin

        if (reset) begin

            estado      <= IDLE;
            contador    <= 6'd0;
            indice_bit  <= 4'd15;
            dados_reg   <= 16'd0;
            sync_reg    <= 1'b0;
            amostra     <= 1'b0;

            dado        <= 16'd0;
            dado_valido <= 1'b0;
            sync        <= 1'b0;
            paridade_ok <= 1'b0;

        end
        else begin

            // Pulso de apenas um ciclo de clock
            dado_valido <= 1'b0;

            case (estado)

                // Aguarda atividade no barramento
                IDLE: begin

                    if (RX ^ RX_n) begin
                        sync_reg   <= RX;
                        contador   <= 6'd0;
                        indice_bit <= 4'd15;
                        dados_reg  <= 16'd0;
                        estado     <= SYNC;
                    end

                end

                // Identifica e valida o SYNC
                SYNC: begin

                    // Primeira metade do SYNC
                    if ((contador == 6'd11) &&
                        ((RX != sync_reg) ||
                         (RX_n != ~sync_reg))) begin

                        estado <= IDLE;

                    end

                    // Segunda metade do SYNC
                    else if ((contador == 6'd35) &&
                             ((RX != ~sync_reg) ||
                              (RX_n != sync_reg))) begin

                        estado <= IDLE;

                    end

                    // Finaliza o SYNC
                    else if (contador == 6'd47) begin

                        contador <= 6'd0;
                        estado   <= DADOS;

                    end
                    else begin
                        contador <= contador + 1'b1;
                    end

                end

                // Recebe os 16 bits de dados
                DADOS: begin

                    // Primeira amostragem
                    if (contador == 6'd3) begin

                        if (RX ^ RX_n)
                            amostra <= RX;
                        else
                            estado <= IDLE;

                    end

                    // Segunda amostragem
                    else if (contador == 6'd11) begin

                        if ((RX == ~amostra) &&
                            (RX_n == amostra))

                            dados_reg[indice_bit] <= amostra;

                        else
                            estado <= IDLE;

                    end

                    // Finaliza a recepcao do bit
                    if (contador == 6'd15) begin

                        contador <= 6'd0;

                        if (indice_bit == 4'd0)
                            estado <= PARIDADE;
                        else
                            indice_bit <= indice_bit - 1'b1;

                    end
                    else begin
                        contador <= contador + 1'b1;
                    end

                end

                PARIDADE: begin

                // Amostra a primeira metade da paridade
                if (contador == 6'd3) begin
            
                    if (RX ^ RX_n)
                        amostra <= RX;
                    else
                        estado <= IDLE;
            
                end
            
                // Verifica a segunda metade da paridade
                if (contador == 6'd11) begin
            
                    if (!(RX ^ RX_n) || (RX == amostra))
                        estado <= IDLE;
            
                end
            
                // Finaliza a recepcao da palavra
                if (contador == 6'd14) begin
            
                    dado <= dados_reg;
            
                    sync <= sync_reg;
            
                    // Verificacao da paridade impar
                    paridade_ok <= ^{dados_reg, amostra};
            
                    // Indica que a palavra foi recebida
                    dado_valido <= 1'b1;
            
                    contador <= 0;
                    estado <= IDLE;
            
                end
                else begin
            
                    contador <= contador + 1'b1;
            
                end
            
            end 

                default: estado <= IDLE;

            endcase
        end
    end

endmodule
