`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 26.12.2026 13:46:52
// Design Name: 
// Module Name: condificador_manchester_tb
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

module codificador_manchester_tb;

    // Sinais de entrada
    logic clk;
    logic reset;
    logic [15:0] bits;
    logic sync_t;
    logic gatilho;

    // Sinais de saida
    logic TX;
    logic TX_n;
    logic sync;

    // Contadores de verificacao
    integer erros = 0;
    integer verificacoes = 0;

    // Instancia do circuito testado
    codificador_manchester DUV (
        .clk(clk),
        .reset(reset),
        .bits(bits),
        .sync_t(sync_t),
        .gatilho(gatilho),
        .TX(TX),
        .TX_n(TX_n),
        .sync(sync)
    );

    // Clock de 16 MHz
    initial clk = 0;
    always #31.25 clk = ~clk;

    // Verifica as saidas durante N ciclos
    task automatic verificar(
        input logic tx_esperado,
        input logic txn_esperado,
        input logic sync_esperado,
        input integer ciclos
    );
        repeat (ciclos) begin

            // Verifica na borda de descida,
            // quando as saidas estao estaveis
            @(negedge clk);

            verificacoes = verificacoes + 1;

            if ({TX, TX_n, sync} !==
                {tx_esperado, txn_esperado, sync_esperado}) begin

                erros = erros + 1;

                $display("ERRO em %0t: TX=%b TX_n=%b sync=%b",
                         $time, TX, TX_n, sync);

                $display("Esperado: TX=%b TX_n=%b sync=%b",
                         tx_esperado, txn_esperado, sync_esperado);
            end
        end
    endtask

    // Testa a transmissao de uma palavra
    task automatic testar_palavra(
        input logic [15:0] palavra,
        input logic tipo_sync
    );

        logic p;
        integer i;

        // Calcula a paridade esperada
        p = ~^palavra;

        $display("Testando palavra %h, SYNC=%b, paridade=%b",
                 palavra, tipo_sync, p);

        // Configura os dados e inicia a transmissao
        @(negedge clk);
        bits    = palavra;
        sync_t  = tipo_sync;
        gatilho = 1;

        @(posedge clk);
        #1;
        gatilho = 0;

        // Verifica o SYNC: 48 ciclos
        verificar(tipo_sync, ~tipo_sync, 1'b1, 24);
        verificar(~tipo_sync, tipo_sync, 1'b1, 24);

        // Verifica os 16 bits: MSB primeiro
        for (i = 15; i >= 0; i = i - 1) begin

            // Primeira metade do bit
            verificar(palavra[i], ~palavra[i], 1'b0, 8);

            // Segunda metade do bit
            verificar(~palavra[i], palavra[i], 1'b0, 8);

        end

        // Verifica o bit de paridade
        verificar(p, ~p, 1'b0, 8);
        verificar(~p, p, 1'b0, 8);

        // Verifica o retorno ao barramento livre
        verificar(1'b0, 1'b0, 1'b0, 4);

    endtask

    // Sequencia principal de testes
    initial begin

        $timeformat(-9, 2, " ns", 12);

        reset   = 1;
        bits    = 0;
        sync_t  = 0;
        gatilho = 0;

        // Mantem o reset durante quatro ciclos
        repeat (4) @(negedge clk);
        reset = 0;

        // Teste inicial do barramento livre
        verificar(1'b0, 1'b0, 1'b0, 4);

        // Testes de transmissao
        testar_palavra(16'hA5A5, 1'b1);
        testar_palavra(16'h0001, 1'b0);
        testar_palavra(16'h0000, 1'b0);
        testar_palavra(16'hFFFF, 1'b1);

        // Resultado final
        $display("====================================");
        $display("Verificacoes realizadas: %0d", verificacoes);
        $display("Erros encontrados: %0d", erros);

        if (erros == 0)
            $display("SIMULACAO CONCLUIDA COM SUCESSO");
        else
            $display("SIMULACAO CONCLUIDA COM ERROS");

        $display("====================================");

        $finish;
    end

endmodule

