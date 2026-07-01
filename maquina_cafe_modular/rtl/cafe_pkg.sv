// cafe_pkg.sv
// Definicoes compartilhadas da Maquina de Cafe Inteligente.
// Centraliza codigos de bebidas, precos, valores de moedas e estoque
// inicial para que todos os modulos usem as mesmas constantes.
package cafe_pkg;

    // ---------------------------------------------------------------
    // Larguras dos barramentos
    // ---------------------------------------------------------------
    localparam int LARG_CREDITO = 8;  // credito/troco em R$ (0..255)
    localparam int LARG_PRECO   = 4;  // preco de uma bebida em R$
    localparam int LARG_ESTOQUE = 4;  // unidades por bebida (0..15)

    // ---------------------------------------------------------------
    // Codigo das 4 bebidas (requisito: pelo menos 4 bebidas)
    // ---------------------------------------------------------------
    typedef enum logic [1:0] {
        CAFE       = 2'b00,
        CAPPUCCINO = 2'b01,
        CHOCOLATE  = 2'b10,
        LATTE      = 2'b11
    } bebida_t;

    // Tabela de precos (em R$) indexada pelo codigo da bebida.
    // preco_bebida(CAFE)=4, CAPPUCCINO=6, CHOCOLATE=5, LATTE=5
    function automatic logic [LARG_PRECO-1:0] preco_bebida(input logic [1:0] b);
        unique case (b)
            CAFE:       preco_bebida = 4'd4;
            CAPPUCCINO: preco_bebida = 4'd6;
            CHOCOLATE:  preco_bebida = 4'd5;
            LATTE:      preco_bebida = 4'd5;
            default:    preco_bebida = 4'd0;
        endcase
    endfunction

    // ---------------------------------------------------------------
    // Moedas aceitas. Codigo 2'b11 e' invalido (valor 0 => ignorado).
    // ---------------------------------------------------------------
    typedef enum logic [1:0] {
        MOEDA_1  = 2'b00,  // R$1
        MOEDA_2  = 2'b01,  // R$2
        MOEDA_5  = 2'b10   // R$5
    } moeda_t;

    function automatic logic [LARG_CREDITO-1:0] valor_moeda(input logic [1:0] m);
        unique case (m)
            MOEDA_1: valor_moeda = 8'd1;
            MOEDA_2: valor_moeda = 8'd2;
            MOEDA_5: valor_moeda = 8'd5;
            default: valor_moeda = 8'd0;  // moeda invalida => nao credita
        endcase
    endfunction

    // Estoque inicial de cada bebida apos o reset.
    localparam logic [LARG_ESTOQUE-1:0] ESTOQUE_INICIAL = 4'd5;

    // ---------------------------------------------------------------
    // Estados da FSM principal (exportados para depuracao no display)
    // ---------------------------------------------------------------
    typedef enum logic [2:0] {
        S_IDLE     = 3'd0,  // ocioso, sem credito
        S_SELECAO  = 3'd1,  // credito acumulado, aguardando escolha/moeda/cancelar
        S_DISPENSA = 3'd2,  // entregando a bebida
        S_TROCO    = 3'd3   // devolvendo troco e limpando credito
    } estado_t;

endpackage : cafe_pkg
