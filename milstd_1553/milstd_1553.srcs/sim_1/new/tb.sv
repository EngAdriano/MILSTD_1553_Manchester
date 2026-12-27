//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 27.12.2026 09:10:45
// Design Name: 
// Module Name: tb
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

module tb;

    // =====================================
    // Parametros dos clocks
    // =====================================

    parameter real FREQ_D_MHZ = 100.0;
    parameter real FREQ_M_MHZ = 16.0;

    localparam real HALF_D = 500.0 / FREQ_D_MHZ;
    localparam real HALF_M = 500.0 / FREQ_M_MHZ;

    // =====================================
    // Declaracao dos sinais
    // =====================================

    logic clk_d = 0;
    logic clk_m = 0;

    logic reset_d = 1;
    logic reset_m = 1;

    logic [15:0] dados_tx = 0;
    logic tx_dv = 0;
    logic tx_inicia = 0;
    logic tx_pronto;

    logic TX, TX_n;
    logic RX, RX_n;

    logic [15:0] dado;
    logic dado_valido;
    logic sync;
    logic paridade_ok;

    // Memoria de referencia do testbench
    logic [15:0] esperado [0:15];

    // Variaveis de verificacao
    integer recebidos = 0;
    integer total = 0;
    integer erros = 0;
    integer testes = 0;
    integer total_recebidos = 0;
    integer pulsos_pronto = 0;

    logic valido_anterior = 0;
    logic pronto_anterior = 0;

    // =====================================
    // Geracao dos clocks
    // =====================================

    always #(HALF_D) clk_d = ~clk_d;
    always #(HALF_M) clk_m = ~clk_m;

    // =====================================
    // Loopback externo
    // =====================================

    assign RX   = TX;
    assign RX_n = TX_n;

    // =====================================
    // Circuito sob teste
    // =====================================

    milstd_1553_topo DUV (

        .clk_m       (clk_m),
        .reset_m     (reset_m),

        .RX          (RX),
        .RX_n        (RX_n),

        .dado_valido (dado_valido),
        .dado        (dado),
        .sync        (sync),
        .paridade_ok (paridade_ok),

        .TX          (TX),
        .TX_n        (TX_n),

        .clk_d       (clk_d),
        .reset_d     (reset_d),

        .dados_tx    (dados_tx),
        .tx_dv       (tx_dv),
        .tx_inicia   (tx_inicia),
        .tx_pronto   (tx_pronto)

    );

    // =====================================
    // Task para armazenar uma palavra
    // =====================================

    task automatic armazenar(
        input logic [15:0] palavra
    );

        @(negedge clk_d);

        dados_tx = palavra;
        tx_dv = 1;

        @(negedge clk_d);

        tx_dv = 0;

    endtask

    // =====================================
    // Monitor da recepcao
    // =====================================

    always @(negedge clk_m) begin

        if (reset_m) begin
            valido_anterior = 0;
        end
        else begin

            // Verifica a duracao de dado_valido
            if (dado_valido && valido_anterior) begin
                $display("ERRO: pulso dado_valido longo");
                erros++;
            end

            valido_anterior = dado_valido;

            if (dado_valido) begin

                // Verifica palavras excedentes
                if (recebidos >= total) begin

                    $display("ERRO: palavra excedente");
                    erros++;

                end
                else begin

                    // Verifica o dado recebido
                    if (dado !== esperado[recebidos]) begin
                        $display("ERRO: dado incorreto");
                        erros++;
                    end

                    // Primeira palavra: comando
                    // Demais palavras: dados
                    if (sync !== (recebidos == 0)) begin
                        $display("ERRO: sync incorreto");
                        erros++;
                    end

                    // Verifica a paridade
                    if (paridade_ok !== 1'b1) begin
                        $display("ERRO: paridade incorreta");
                        erros++;
                    end

                    $display(
                        "Palavra %0d: ESP=%h RX=%h SYNC=%b PAR=%b",
                        recebidos,
                        esperado[recebidos],
                        dado,
                        sync,
                        paridade_ok
                    );

                end

                recebidos++;
                total_recebidos++;

            end
        end
    end

    // =====================================
    // Monitor de tx_pronto
    // =====================================

    always @(negedge clk_d) begin

        if (reset_d) begin
            pronto_anterior = 0;
        end
        else begin

            if (tx_pronto && pronto_anterior) begin
                $display("ERRO: pulso tx_pronto longo");
                erros++;
            end

            if (tx_pronto && !pronto_anterior)
                pulsos_pronto++;

            pronto_anterior = tx_pronto;

        end
    end

    // =====================================
    // Task para testar um pacote
    // =====================================

    task automatic testar_pacote(
        input integer quantidade
    );

        recebidos = 0;
        total = quantidade;
        pulsos_pronto = 0;
        testes++;

        $display("==============================");
        $display("TESTE %0d: %0d palavras",
                 testes, quantidade);
        $display("==============================");

        // Carrega a fila com dados variados
        for (int i = 0; i < quantidade; i++) begin

            esperado[i] = 16'hA500 ^
                          (quantidade * 257 + i * 73);

            armazenar(esperado[i]);

        end

        // Solicita o inicio da transmissao
        @(negedge clk_d);
        tx_inicia = 1;

        @(negedge clk_d);
        tx_inicia = 0;

        // Aguarda a conclusao da transmissao
        wait (tx_pronto === 1'b1);

        // Verifica se todas as palavras chegaram
        if (recebidos != quantidade) begin

            $display("ERRO: quantidade incorreta");
            erros++;

        end

        wait (tx_pronto === 1'b0);

        // Intervalo para detectar pulsos extras
        repeat (10) @(negedge clk_d);
        repeat (10) @(negedge clk_m);

        if (recebidos != quantidade) begin
            $display("ERRO: quantidade final incorreta");
            erros++;
        end

        if (pulsos_pronto != 1) begin
            $display("ERRO: quantidade de tx_pronto");
            erros++;
        end

    endtask

    // =====================================
    // Sequencia principal de testes
    // =====================================

    initial begin

        // Reset inicial dos dois dominios
        repeat (5) @(negedge clk_m);
        reset_m = 0;

        repeat (5) @(negedge clk_d);
        reset_d = 0;

        // Testa todos os tamanhos de pacote
        for (int n = 1; n <= 16; n++) begin
            testar_pacote(n);
        end

        // Relatorio final
        $display("==============================");
        $display("RESULTADO FINAL");
        $display("Pacotes testados: %0d", testes);
        $display("Palavras recebidas: %0d",
                 total_recebidos);
        $display("Total de erros: %0d", erros);

        if (erros == 0)
            $display("SIMULACAO CONCLUIDA COM SUCESSO");
        else
            $display("SIMULACAO COM FALHAS");

        $display("==============================");

        $finish;

    end

    // =====================================
    // Timeout de seguranca: 5 ms
    // =====================================

    initial begin

        #5000000;

        $fatal(1, "ERRO: timeout da simulacao");

    end

endmodule
