//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 26.12.2026 14:41:15
// Design Name: 
// Module Name: manchester_tb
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

module manchester_tb;

    // Clock e reset
    logic clk;
    logic reset;

    // Entradas do codificador
    logic [15:0] bits;
    logic sync_t;
    logic gatilho;

    // Barramento Manchester
    logic TX;
    logic TX_n;
    logic sync_tx;

    // Saidas do decodificador
    logic [15:0] dado;
    logic dado_valido;
    logic sync_rx;
    logic paridade_ok;

    // Contadores de testes
    integer testes = 0;
    integer erros  = 0;

    // Clock de 16 MHz
    initial clk = 0;
    always #31.25 clk = ~clk;
    
    // Sinais para injecao de erro
    logic RX;
    logic RX_n;
    logic injeta_erro = 0;
    
    // Inverte somente durante o bit de paridade
    assign RX = (injeta_erro &&
             (COD.estado == 2'd3)) ? TX_n : TX;

    assign RX_n = (injeta_erro &&
               (COD.estado == 2'd3)) ? TX : TX_n;

    // ======================================
    // CODIFICADOR
    // ======================================

    codificador_manchester COD (
        .clk(clk),
        .reset(reset),
        .bits(bits),
        .sync_t(sync_t),
        .gatilho(gatilho),
        .TX(TX),
        .TX_n(TX_n),
        .sync(sync_tx)
    );

    // ======================================
    // DECODIFICADOR
    // ======================================

    decodificador_manchester DEC (
        .clk(clk),
        .reset(reset),

        // Conexao direta com o codificador
        //.RX(TX),
        //.RX_n(TX_n),
        
        .RX(RX),
        .RX_n(RX_n),

        .dado_valido(dado_valido),
        .dado(dado),
        .sync(sync_rx),
        .paridade_ok(paridade_ok)
    );

    // ======================================
    // TASK PARA TESTAR UMA PALAVRA
    // ======================================

    /*task automatic testar_palavra(
        input logic [15:0] palavra,
        input logic tipo_sync
    );*/
    
    task automatic testar_palavra(
    input logic [15:0] palavra,
    input logic tipo_sync,
    input logic erro_paridade = 1'b0
    );

        integer espera;
        injeta_erro = erro_paridade;

        testes = testes + 1;

        // Configura a transmissao
        @(negedge clk);

        bits    = palavra;
        sync_t  = tipo_sync;
        gatilho = 1;

        // Gatilho durante um ciclo
        @(negedge clk);
        gatilho = 0;

        // Aguarda o recebimento da palavra
        // Limite de espera: 400 ciclos = 25 us
        espera = 0;

        while ((dado_valido !== 1'b1) &&
               (espera < 400)) begin

            @(negedge clk);
            espera = espera + 1;

        end

        // Verifica se houve recepcao
        if (dado_valido !== 1'b1) begin

            erros = erros + 1;

            $display("ERRO: tempo de espera excedido");
            $display("Palavra transmitida: %h", palavra);

        end

        // Verifica os dados recebidos
        else if ((dado !== palavra) ||
                 (sync_rx !== tipo_sync) ||
                 (paridade_ok !== ~erro_paridade)) begin
                 //(paridade_ok !== 1'b1)) begin

            erros = erros + 1;

            $display("ERRO: TX=%h RX=%h", palavra, dado);
            $display("SYNC esperado=%b recebido=%b",
                     tipo_sync, sync_rx);
            $display("Paridade OK=%b", paridade_ok);

        end

        else begin

            $display("OK: TX=%h RX=%h SYNC=%b PARIDADE=%b",
                     palavra, dado, sync_rx, paridade_ok);

        end

        // Verifica se dado_valido dura apenas um ciclo
        @(negedge clk);

        if (dado_valido !== 1'b0) begin

            erros = erros + 1;
            $display("ERRO: duracao de dado_valido");

        end

        // Intervalo antes da proxima transmissao
        repeat (16) @(negedge clk);

    endtask

    // ======================================
    // SEQUENCIA PRINCIPAL
    // ======================================

    initial begin

        reset   = 1;
        bits    = 0;
        sync_t  = 0;
        gatilho = 0;

        // Inicializacao dos circuitos
        repeat (4) @(negedge clk);
        reset = 0;

        // Executa os testes
        testar_palavra(16'hA5A5, 1'b1);
        testar_palavra(16'h0001, 1'b0);
        testar_palavra(16'h0000, 1'b0);
        testar_palavra(16'hFFFF, 1'b1);
        testar_palavra(16'h8000, 1'b1);
        testar_palavra(16'h1234, 1'b0);
        // Testes com erro proposital de paridade
        testar_palavra(16'hA5A5, 1'b1, 1'b1);
        testar_palavra(16'h0001, 1'b0, 1'b1);

        // Resultado final
        $display("====================================");
        $display("Testes realizados: %0d", testes);
        $display("Erros encontrados: %0d", erros);

        if (erros == 0)
            $display("SIMULACAO CONCLUIDA COM SUCESSO");
        else
            $display("SIMULACAO CONCLUIDA COM ERROS");

        $display("====================================");

        $finish;

    end

endmodule
