//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 26.12.2026 17:51:16
// Design Name: 
// Module Name: fila_transmissao_tb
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

module fila_transmissao_tb;

    // =====================================
    // SINAIS DE ENTRADA
    // =====================================

    logic clk_d = 0;
    logic clk_m = 0;

    logic reset_d = 1;
    logic reset_m = 1;

    logic [15:0] dados_tx = 0;
    logic tx_dv = 0;
    logic tx_inicia = 0;

    // =====================================
    // SINAIS DE SAIDA
    // =====================================

    logic tx_pronto;

    logic TX;
    logic TX_n;

    logic dado_valido;
    logic [15:0] dado;
    logic sync;
    logic paridade_ok;

    // =====================================
    // VARIAVEIS DE VERIFICACAO
    // =====================================

    logic [15:0] esperado [0:15];

    integer recebidos = 0;
    integer total = 0;
    integer erros = 0;
    integer testes = 0;

    logic pronto_anterior = 0;

    // =====================================
    // GERACAO DOS CLOCKS
    // =====================================

    //always #5     clk_d = ~clk_d;
    //always #31.25 clk_m = ~clk_m;
    
    // Parametros das frequencias de clock
    parameter real FREQ_D_MHZ = 100.0;
    parameter real FREQ_M_MHZ = 16.0;
    
    // Calculo dos meios periodos em ns
    localparam real HALF_D = 500.0 / FREQ_D_MHZ;
    localparam real HALF_M = 500.0 / FREQ_M_MHZ;
    
    // Geracao dos clocks
    always #(HALF_D) clk_d = ~clk_d;
    always #(HALF_M) clk_m = ~clk_m;

    // =====================================
    // FILA DE TRANSMISSAO
    // =====================================

    fila_transmissao DUT (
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
    // DECODIFICADOR - LOOPBACK
    // =====================================

    decodificador_manchester DEC (
        .clk         (clk_m),
        .reset       (reset_m),
        .RX          (TX),
        .RX_n        (TX_n),
        .dado_valido (dado_valido),
        .dado        (dado),
        .sync        (sync),
        .paridade_ok (paridade_ok)
    );

    // =====================================
    // TASK PARA ARMAZENAR UMA PALAVRA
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
    // VERIFICACAO DOS DADOS RECEBIDOS
    // =====================================

    always @(negedge clk_m) begin

        if (!reset_m && dado_valido) begin

            if (recebidos >= total) begin

                $display("ERRO: palavra excedente");
                erros = erros + 1;

            end
            else begin

                // Verifica o conteudo da palavra
                if (dado !== esperado[recebidos]) begin

                    $display(
                        "ERRO: esperado=%h recebido=%h",
                        esperado[recebidos], dado
                    );

                    erros = erros + 1;

                end

                // Verifica o tipo de SYNC
                if (sync !== (recebidos == 0)) begin

                    $display("ERRO: SYNC incorreto");
                    erros = erros + 1;

                end

                // Verifica a paridade
                if (paridade_ok !== 1'b1) begin

                    $display("ERRO: paridade incorreta");
                    erros = erros + 1;

                end

                $display(
                    "Palavra %0d: dado=%h sync=%b paridade=%b",
                    recebidos, dado, sync, paridade_ok
                );

            end

            recebidos = recebidos + 1;

        end
    end

    // =====================================
    // VERIFICA A DURACAO DE tx_pronto
    // =====================================

    always @(negedge clk_d) begin

        if (reset_d) begin

            pronto_anterior = 0;

        end
        else begin

            if (tx_pronto && pronto_anterior) begin

                $display("ERRO: tx_pronto maior que um ciclo");
                erros = erros + 1;

            end

            pronto_anterior = tx_pronto;

        end
    end

    // =====================================
    // TASK PARA TESTAR UM PACOTE
    // =====================================

    task automatic testar_pacote(
        input integer quantidade
    );

        integer i;

        recebidos = 0;
        total = quantidade;
        testes = testes + 1;

        $display("");
        $display("==============================");
        $display("TESTE %0d: %0d palavras",
                 testes, quantidade);
        $display("==============================");

        // Prepara e armazena as palavras
        for (i = 0; i < quantidade; i = i + 1) begin

            esperado[i] = 16'hA500 + i;

            armazenar(esperado[i]);

        end

        // Solicita o inicio da transmissao
        @(negedge clk_d);
        tx_inicia = 1;

        @(negedge clk_d);
        tx_inicia = 0;

        // Aguarda o termino do pacote
        wait (tx_pronto == 1'b1);

        // Aguarda a desativacao de tx_pronto
        wait (tx_pronto == 1'b0);

        // Verifica a quantidade recebida
        if (recebidos != quantidade) begin

            $display(
                "ERRO: esperado=%0d recebido=%0d",
                quantidade, recebidos
            );

            erros = erros + 1;

        end
        else begin

            $display("Quantidade recebida correta");

        end

        // Intervalo entre os pacotes
        repeat (10) @(negedge clk_m);

    endtask

    // =====================================
    // SEQUENCIA PRINCIPAL DE TESTES
    // =====================================

    initial begin

        // Reset dos dois dominios
        repeat (5) @(negedge clk_m);

        reset_m = 0;

        @(negedge clk_d);
        reset_d = 0;

        // Executa os tres testes
        testar_pacote(1);
        testar_pacote(3);
        testar_pacote(16);

        // Resultado final
        $display("");
        $display("==============================");
        $display("RESULTADO FINAL");
        $display("Testes realizados: %0d", testes);
        $display("Total de erros: %0d", erros);

        if (erros == 0)
            $display("SIMULACAO CONCLUIDA COM SUCESSO");
        else
            $display("SIMULACAO COM FALHAS");

        $display("==============================");

        $finish;

    end

    // =====================================
    // TIMEOUT DE SEGURANCA
    // =====================================

    initial begin

        //#500000;
        #1000000;
        
        $fatal(1, "TIMEOUT: simulacao nao concluida");

    end

endmodule
