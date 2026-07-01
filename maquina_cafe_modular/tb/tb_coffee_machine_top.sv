// tb_coffee_machine_top.sv
// Testbench RTL autochecking da Maquina de Cafe Inteligente.
//
// Cobre: cenarios normais (compra de cada bebida, exata e com troco),
// casos de erro (credito insuficiente, bebida sem estoque),
// condicoes de borda (moeda invalida, cancelamento, cancelar em repouso)
// e possui mecanismo automatico de validacao (contadores PASS/FAIL) e
// estatisticas de funcionamento ao final.
`timescale 1ns/1ps
import cafe_pkg::*;

module tb_coffee_machine_top;

    // ------------------------- sinais do DUT -------------------------
    logic       clk;
    logic       rst;
    logic       botao_moeda;
    logic [1:0] tipo_moeda;
    logic       botao_selecionar;
    logic       botao_cancelar;
    logic [1:0] bebida_sel;

    logic [3:0] motor;
    logic       entregar;
    logic [LARG_CREDITO-1:0] display_credito;
    logic [LARG_CREDITO-1:0] display_troco;
    logic       troco_valido;
    logic       erro_credito;
    logic       erro_estoque;
    logic [2:0] estado;
    logic [LARG_ESTOQUE-1:0] estoque_cafe, estoque_cappuccino;
    logic [LARG_ESTOQUE-1:0] estoque_chocolate, estoque_latte;

    coffee_machine_top dut (
        .clk               (clk),
        .rst               (rst),
        .botao_moeda       (botao_moeda),
        .tipo_moeda        (tipo_moeda),
        .botao_selecionar  (botao_selecionar),
        .botao_cancelar    (botao_cancelar),
        .bebida_sel        (bebida_sel),
        .motor             (motor),
        .entregar          (entregar),
        .display_credito   (display_credito),
        .display_troco     (display_troco),
        .troco_valido      (troco_valido),
        .erro_credito      (erro_credito),
        .erro_estoque      (erro_estoque),
        .estado            (estado),
        .estoque_cafe      (estoque_cafe),
        .estoque_cappuccino(estoque_cappuccino),
        .estoque_chocolate (estoque_chocolate),
        .estoque_latte     (estoque_latte)
    );

    // --------------------------- clock -------------------------------
    initial clk = 1'b0;
    always #5 clk = ~clk;   // periodo de 10 ns

    // ------------------ contadores de verificacao --------------------
    int testes_total = 0;
    int testes_ok    = 0;
    int testes_falha = 0;

    // ------------------ estatisticas de funcionamento ----------------
    int total_vendas   = 0;
    int vendas [4]     = '{default:0};   // por bebida
    int cancelamentos  = 0;
    int receita        = 0;              // R$ arrecadados (soma dos precos)
    int troco_total    = 0;              // R$ devolvidos como troco

    // ------------- latches por cenario (eventos de 1 ciclo) ----------
    logic       clear_flags = 1'b0;
    logic       entregou_visto;
    logic [3:0] motor_visto;
    logic       troco_visto;
    logic [LARG_CREDITO-1:0] troco_capturado;
    logic       erro_credito_visto;
    logic       erro_estoque_visto;

    // Latch dos eventos combinacionais de 1 ciclo dentro de um cenario.
    always @(posedge clk) begin
        if (clear_flags) begin
            entregou_visto     <= 1'b0;
            motor_visto        <= 4'b0000;
            troco_visto        <= 1'b0;
            troco_capturado    <= '0;
            erro_credito_visto <= 1'b0;
            erro_estoque_visto <= 1'b0;
        end else begin
            if (entregar)     begin entregou_visto <= 1'b1; motor_visto <= motor; end
            if (troco_valido) begin troco_visto <= 1'b1; troco_capturado <= display_troco; end
            if (erro_credito) erro_credito_visto <= 1'b1;
            if (erro_estoque) erro_estoque_visto <= 1'b1;
        end
    end

    // Estatisticas cumulativas (nunca zeradas).
    always @(posedge clk) begin
        if (entregar) begin
            total_vendas = total_vendas + 1;
            for (int i = 0; i < 4; i++)
                if (motor[i]) begin
                    vendas[i] = vendas[i] + 1;
                    receita   = receita + int'(preco_bebida(2'(i)));
                end
        end
        if (troco_valido)
            troco_total = troco_total + int'(display_troco);
    end

    // ---------------------------- tasks ------------------------------
    task automatic reset_dut();
        begin
            rst              = 1'b1;
            botao_moeda      = 1'b0;
            tipo_moeda       = MOEDA_1;
            botao_selecionar = 1'b0;
            botao_cancelar   = 1'b0;
            bebida_sel       = CAFE;
            repeat (2) @(negedge clk);
            rst = 1'b0;
            @(negedge clk);
        end
    endtask

    // Zera as flags de evento antes de iniciar um cenario.
    task automatic limpa_flags();
        begin
            @(negedge clk); clear_flags = 1'b1;
            @(negedge clk); clear_flags = 1'b0;
        end
    endtask

    // Insere uma moeda de determinado tipo (gera 1 pulso).
    task automatic inserir_moeda(input logic [1:0] tipo);
        begin
            @(negedge clk);
            tipo_moeda  = tipo;
            botao_moeda = 1'b1;
            @(negedge clk);
            botao_moeda = 1'b0;
            @(negedge clk);
        end
    endtask

    // Seleciona/confirma a compra de uma bebida.
    task automatic selecionar(input logic [1:0] bebida);
        begin
            @(negedge clk);
            bebida_sel       = bebida;
            botao_selecionar = 1'b1;
            @(negedge clk);
            botao_selecionar = 1'b0;
            // aguarda percorrer DISPENSA -> TROCO -> IDLE
            repeat (4) @(negedge clk);
        end
    endtask

    // Cancela a transacao em andamento (pede troco total).
    task automatic cancelar();
        begin
            @(negedge clk);
            botao_cancelar = 1'b1;
            @(negedge clk);
            botao_cancelar = 1'b0;
            cancelamentos  = cancelamentos + 1;
            repeat (3) @(negedge clk);
        end
    endtask

    // Verificacao automatica: registra PASS/FAIL.
    task automatic check(input string nome, input logic cond);
        begin
            testes_total = testes_total + 1;
            if (cond) begin
                testes_ok = testes_ok + 1;
                $display("  [PASS] %-45s (t=%0t)", nome, $time);
            end else begin
                testes_falha = testes_falha + 1;
                $display("  [FALHA] %-44s (t=%0t)", nome, $time);
            end
        end
    endtask

    // ---------------------------- cenarios ---------------------------
    initial begin
        // ondas: SHM (SimVision/Xcelium) + VCD (portabilidade)
        $shm_open("waves.shm");
        $shm_probe("AS");   // sonda o escopo atual e todos abaixo (DUT completo)
        $dumpfile("coffee.vcd");
        $dumpvars(0, tb_coffee_machine_top);

        $display("==================================================================");
        $display(" TESTBENCH RTL - Maquina de Cafe Inteligente");
        $display("==================================================================");

        reset_dut();

        // ---------- Cenario 0: estado apos reset ----------
        $display("\n[C0] Reset");
        check("estado inicial = S_IDLE",        estado == S_IDLE);
        check("credito inicial = 0",            display_credito == 0);
        check("estoque cafe inicial = 5",       estoque_cafe == ESTOQUE_INICIAL);
        check("estoque cappuccino inicial = 5", estoque_cappuccino == ESTOQUE_INICIAL);
        check("estoque chocolate inicial = 5",  estoque_chocolate == ESTOQUE_INICIAL);
        check("estoque latte inicial = 5",      estoque_latte == ESTOQUE_INICIAL);

        // ---------- Cenario 1: compra exata de CAFE (R$4 = 2+2) ----------
        $display("\n[C1] Compra exata - Cafe (R$4 com 2 moedas de R$2)");
        limpa_flags();
        inserir_moeda(MOEDA_2);
        inserir_moeda(MOEDA_2);
        check("credito acumulado = 4", display_credito == 4);
        selecionar(CAFE);
        check("Cafe entregue (motor[0])",   entregou_visto && motor_visto[CAFE]);
        check("troco = 0 (pagamento exato)", troco_visto && troco_capturado == 0);
        check("credito zerado apos venda",   display_credito == 0);
        check("estoque cafe = 4",            estoque_cafe == 4);
        check("voltou para S_IDLE",          estado == S_IDLE);

        // ---------- Cenario 2: compra de CAPPUCCINO com troco (R$5+R$2=7, preco 6) ----------
        $display("\n[C2] Compra com troco - Cappuccino (paga R$7, preco R$6)");
        limpa_flags();
        inserir_moeda(MOEDA_5);
        inserir_moeda(MOEDA_2);
        check("credito acumulado = 7", display_credito == 7);
        selecionar(CAPPUCCINO);
        check("Cappuccino entregue (motor[1])", entregou_visto && motor_visto[CAPPUCCINO]);
        check("troco = 1",                       troco_visto && troco_capturado == 1);
        check("estoque cappuccino = 4",          estoque_cappuccino == 4);

        // ---------- Cenario 3: compra de CHOCOLATE com 1 moeda de R$5 (exata, preco 5) ----------
        $display("\n[C3] Compra exata - Chocolate (1 moeda de R$5)");
        limpa_flags();
        inserir_moeda(MOEDA_5);
        selecionar(CHOCOLATE);
        check("Chocolate entregue (motor[2])", entregou_visto && motor_visto[CHOCOLATE]);
        check("troco = 0",                      troco_visto && troco_capturado == 0);
        check("estoque chocolate = 4",          estoque_chocolate == 4);

        // ---------- Cenario 4: compra de LATTE com troco (2+2+2=6, preco 5) ----------
        $display("\n[C4] Compra com troco - Latte (paga R$6, preco R$5)");
        limpa_flags();
        inserir_moeda(MOEDA_2);
        inserir_moeda(MOEDA_2);
        inserir_moeda(MOEDA_2);
        selecionar(LATTE);
        check("Latte entregue (motor[3])", entregou_visto && motor_visto[LATTE]);
        check("troco = 1",                  troco_visto && troco_capturado == 1);
        check("estoque latte = 4",          estoque_latte == 4);

        // ---------- Cenario 5: erro de credito insuficiente ----------
        $display("\n[C5] Erro - credito insuficiente (R$2 para Cafe de R$4)");
        limpa_flags();
        inserir_moeda(MOEDA_2);
        selecionar(CAFE);               // tentativa invalida
        check("erro_credito sinalizado", erro_credito_visto);
        check("nada foi entregue",       !entregou_visto);
        check("credito preservado = 2",  display_credito == 2);
        check("permanece em S_SELECAO",  estado == S_SELECAO);
        check("estoque cafe inalterado = 4", estoque_cafe == 4);
        // completa a compra adicionando mais credito
        limpa_flags();
        inserir_moeda(MOEDA_2);          // agora credito = 4
        selecionar(CAFE);
        check("apos recarga, Cafe entregue", entregou_visto && motor_visto[CAFE]);
        check("estoque cafe = 3",            estoque_cafe == 3);

        // ---------- Cenario 6: cancelamento (devolve tudo) ----------
        $display("\n[C6] Cancelamento - devolve credito total (R$5+R$2=7)");
        limpa_flags();
        inserir_moeda(MOEDA_5);
        inserir_moeda(MOEDA_2);
        cancelar();
        check("troco de cancelamento = 7", troco_visto && troco_capturado == 7);
        check("nada foi entregue",         !entregou_visto);
        check("credito zerado",            display_credito == 0);
        check("voltou para S_IDLE",        estado == S_IDLE);

        // ---------- Cenario 7: controle de estoque (esgotar CHOCOLATE) ----------
        $display("\n[C7] Estoque - esgotar Chocolate e tentar comprar sem estoque");
        // Chocolate esta em 4 (cenario 3). Vende 4 vezes -> 0.
        while (estoque_chocolate != 0) begin
            limpa_flags();
            inserir_moeda(MOEDA_5);
            selecionar(CHOCOLATE);
        end
        check("estoque chocolate = 0", estoque_chocolate == 0);
        // tentativa com credito suficiente mas sem estoque
        limpa_flags();
        inserir_moeda(MOEDA_5);
        selecionar(CHOCOLATE);
        check("erro_estoque sinalizado",       erro_estoque_visto);
        check("nada foi entregue (sem estoque)", !entregou_visto);
        check("estoque chocolate continua 0",  estoque_chocolate == 0);
        cancelar();  // devolve o credito preso e volta a repouso
        check("credito devolvido no cancelamento", display_credito == 0);

        // ---------- Cenario 8: borda - moeda invalida e' ignorada ----------
        $display("\n[C8] Borda - moeda invalida (tipo 2'b11) e' ignorada");
        limpa_flags();
        inserir_moeda(2'b11);            // moeda invalida
        check("credito continua 0",  display_credito == 0);
        check("permanece em S_IDLE", estado == S_IDLE);

        // ---------- Cenario 9: borda - cancelar em repouso nao faz nada ----------
        $display("\n[C9] Borda - cancelar sem credito (em repouso)");
        limpa_flags();
        cancelar();
        check("nenhum troco emitido", !troco_visto);
        check("permanece em S_IDLE",  estado == S_IDLE);

        // ------------------------- relatorio -------------------------
        relatorio_final();

        repeat (4) @(negedge clk);
        $finish;
    end

    // --------------------- relatorio e estatisticas ------------------
    task automatic relatorio_final();
        begin
            $display("\n==================================================================");
            $display(" ESTATISTICAS DE FUNCIONAMENTO");
            $display("==================================================================");
            $display("  Vendas totais .............. %0d", total_vendas);
            $display("    - Cafe ................... %0d", vendas[CAFE]);
            $display("    - Cappuccino ............. %0d", vendas[CAPPUCCINO]);
            $display("    - Chocolate .............. %0d", vendas[CHOCOLATE]);
            $display("    - Latte .................. %0d", vendas[LATTE]);
            $display("  Cancelamentos .............. %0d", cancelamentos);
            $display("  Receita (R$) ............... %0d", receita);
            $display("  Troco devolvido (R$) ....... %0d", troco_total);
            $display("  ----------------------------------------------------------------");
            $display("  Estoque final: cafe=%0d cappuccino=%0d chocolate=%0d latte=%0d",
                     estoque_cafe, estoque_cappuccino, estoque_chocolate, estoque_latte);
            $display("==================================================================");
            $display(" RESULTADO DA VERIFICACAO");
            $display("==================================================================");
            $display("  Testes executados .......... %0d", testes_total);
            $display("  Aprovados (PASS) ........... %0d", testes_ok);
            $display("  Reprovados (FALHA) ......... %0d", testes_falha);
            if (testes_falha == 0)
                $display("\n  >>> SUCESSO: todos os testes passaram. <<<");
            else
                $error("  >>> FALHA: %0d teste(s) reprovado(s). <<<", testes_falha);
            $display("==================================================================");
        end
    endtask

endmodule : tb_coffee_machine_top
