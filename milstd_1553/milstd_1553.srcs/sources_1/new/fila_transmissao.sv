//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 26.12.2026 17:43:08
// Design Name: 
// Module Name: fila_transmissao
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

module fila_transmissao (
    input  logic        clk_d,
    input  logic        reset_d,
    input  logic [15:0] dados_tx,
    input  logic        tx_dv,
    input  logic        tx_inicia,
    output logic        tx_pronto,

    input  logic        clk_m,
    input  logic        reset_m,
    output logic        TX,
    output logic        TX_n
);

    // =====================================
    // MEMORIA E CONTADORES
    // =====================================

    logic [15:0] memoria [0:15];

    logic [4:0] quantidade;
    logic [3:0] indice_leitura;
    logic [8:0] contador_tx;

    // Sinais do codificador
    logic [15:0] bits;
    logic sync_t;
    logic gatilho;
    logic sync_tx;

    // =====================================
    // SINAIS DO HANDSHAKE
    // =====================================

    logic req;
    logic ack;

    //logic req_ff1, req_ff2;
    //logic ack_ff1, ack_ff2;
    
    logic req, ack;

    // Sincronizador: clk_d -> clk_m
    (* ASYNC_REG = "TRUE" *)
    logic req_ff1, req_ff2;
    
    // Sincronizador: clk_m -> clk_d
    (* ASYNC_REG = "TRUE" *)
    logic ack_ff1, ack_ff2;

    // =====================================
    // ESTADOS DO DOMINIO clk_d
    // =====================================

    typedef enum logic [1:0] {
        CARREGAR,
        AGUARDAR,
        LIBERAR
    } estado_d_t;

    estado_d_t estado_d;

    // =====================================
    // ESTADOS DO DOMINIO clk_m
    // =====================================

    typedef enum logic [1:0] {
        ESPERA,
        ENVIAR,
        TRANSMITIR,
        CONFIRMAR
    } estado_m_t;

    estado_m_t estado_m;

    // =====================================
    // SINCRONIZADOR DA SOLICITACAO
    // clk_d -> clk_m
    // =====================================

    always_ff @(posedge clk_m) begin
        if (reset_m) begin
            req_ff1 <= 0;
            req_ff2 <= 0;
        end
        else begin
            req_ff1 <= req;
            req_ff2 <= req_ff1;
        end
    end

    // =====================================
    // SINCRONIZADOR DA CONFIRMACAO
    // clk_m -> clk_d
    // =====================================

    always_ff @(posedge clk_d) begin
        if (reset_d) begin
            ack_ff1 <= 0;
            ack_ff2 <= 0;
        end
        else begin
            ack_ff1 <= ack;
            ack_ff2 <= ack_ff1;
        end
    end

    // =====================================
    // CONTROLE DE ESCRITA
    // DOMINIO clk_d
    // =====================================

    always_ff @(posedge clk_d) begin

        if (reset_d) begin

            estado_d   <= CARREGAR;
            quantidade <= 0;
            req        <= 0;
            tx_pronto  <= 0;

        end
        else begin

            // Pulso de apenas um ciclo
            tx_pronto <= 0;

            case (estado_d)

                CARREGAR: begin

                    // Armazena uma palavra
                    if (tx_dv &&
                        (quantidade < 5'd16)) begin

                        memoria[quantidade[3:0]]
                            <= dados_tx;

                        quantidade <= quantidade + 1'b1;

                    end

                    // Solicita a transmissao
                    else if (tx_inicia &&
                             (quantidade != 0)) begin

                        req      <= 1;
                        estado_d <= AGUARDAR;

                    end

                end

                AGUARDAR: begin

                    // Aguarda o fim da transmissao
                    if (ack_ff2) begin

                        req      <= 0;
                        estado_d <= LIBERAR;

                    end

                end

                LIBERAR: begin

                    // Aguarda o encerramento do handshake
                    if (!ack_ff2) begin

                        quantidade <= 0;
                        tx_pronto  <= 1;
                        estado_d   <= CARREGAR;

                    end

                end

                default: estado_d <= CARREGAR;

            endcase
        end
    end

    // =====================================
    // CONTROLE DE TRANSMISSAO
    // DOMINIO clk_m
    // =====================================

    always_ff @(posedge clk_m) begin

        if (reset_m) begin

            estado_m       <= ESPERA;
            indice_leitura <= 0;
            contador_tx    <= 0;
            bits           <= 0;
            sync_t         <= 0;
            gatilho        <= 0;
            ack            <= 0;

        end
        else begin

            // Gatilho de apenas um ciclo
            gatilho <= 0;

            case (estado_m)

                ESPERA: begin

                    // Aguarda solicitacao sincronizada
                    if (req_ff2) begin

                        indice_leitura <= 0;
                        estado_m       <= ENVIAR;

                    end

                end

                ENVIAR: begin

                    // Le a palavra da memoria
                    bits <= memoria[indice_leitura];

                    // Primeira palavra: comando
                    // Demais palavras: dados
                    sync_t <= (indice_leitura == 0);

                    // Aciona o codificador
                    gatilho <= 1;

                    contador_tx <= 0;
                    estado_m    <= TRANSMITIR;

                end

                TRANSMITIR: begin

                    // Aguarda a transmissao completa
                    if (contador_tx == 9'd320) begin

                        contador_tx <= 0;

                        // Verifica a ultima palavra
                        if ({1'b0, indice_leitura} ==
                            (quantidade - 5'd1)) begin

                            ack      <= 1;
                            estado_m <= CONFIRMAR;

                        end
                        else begin

                            indice_leitura <=
                                indice_leitura + 1'b1;

                            estado_m <= ENVIAR;

                        end

                    end
                    else begin

                        contador_tx <= contador_tx + 1'b1;

                    end

                end

                CONFIRMAR: begin

                    // Aguarda a retirada da solicitacao
                    if (!req_ff2) begin

                        ack      <= 0;
                        estado_m <= ESPERA;

                    end

                end

                default: estado_m <= ESPERA;

            endcase
        end
    end

    // =====================================
    // INSTANCIA DO CODIFICADOR MANCHESTER
    // =====================================

    codificador_manchester COD (
        .clk     (clk_m),
        .reset   (reset_m),
        .bits    (bits),
        .sync_t  (sync_t),
        .gatilho (gatilho),
        .TX      (TX),
        .TX_n    (TX_n),
        .sync    (sync_tx)
    );

endmodule
