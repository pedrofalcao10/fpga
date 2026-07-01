// coffee_fsm.sv
// FSM principal da Maquina de Cafe Inteligente (modelo classico de 3 blocos).
//
// Fluxo:
//   S_IDLE     -> ao inserir a 1a moeda vai para S_SELECAO
//   S_SELECAO  -> aceita mais moedas; ao selecionar uma bebida valida
//                 (credito suficiente E em estoque) vai para S_DISPENSA;
//                 ao cancelar vai direto para S_TROCO (devolve tudo)
//   S_DISPENSA -> entrega a bebida por 1 ciclo e decrementa o estoque
//   S_TROCO    -> devolve o troco e limpa o credito, voltando a S_IDLE
//
// A comparacao de preco e o dado de estoque vem de fora (em_estoque),
// mantendo a FSM independente das tabelas.
import cafe_pkg::*;

module coffee_fsm (
    input  logic clk,
    input  logic rst,

    // Eventos vindos da interface de usuario (pulsos de 1 ciclo)
    input  logic       pulso_moeda,
    input  logic       pulso_selecionar,
    input  logic       pulso_cancelar,
    input  logic [1:0] bebida_sel,        // bebida escolhida na chave

    // Estado do datapath
    input  logic [LARG_CREDITO-1:0] credito,     // do credit_control
    input  logic                    em_estoque,  // do stock_control (bebida_sel)

    // Controle do datapath
    output logic       limpar_credito,   // zera o credito ao fim da transacao
    output logic       vender,           // decrementa o estoque (1 ciclo)
    output logic [1:0] bebida_venda,     // qual bebida decrementar/entregar
    output logic       cobrar,           // 1=venda (debita preco), 0=cancelamento

    // Saidas de usuario
    output logic       entregar,         // entrega ativa
    output logic [3:0] motor,            // motor one-hot por bebida
    output logic       troco_valido,     // troco disponivel (1 ciclo)
    output logic       erro_credito,     // tentativa com credito insuficiente
    output logic       erro_estoque,     // tentativa de bebida sem estoque
    output logic [2:0] estado_debug
);

    estado_t estado, prox_estado;

    // Registradores capturados no momento da selecao/cancelamento.
    logic [1:0] bebida_reg;   // bebida escolhida (congelada)
    logic       cobrar_reg;   // 1=venda, 0=cancelamento

    // Preco da bebida atualmente apontada pela chave.
    logic [LARG_PRECO-1:0] preco_sel;
    assign preco_sel = preco_bebida(bebida_sel);

    // Venda liberada? credito suficiente E bebida disponivel.
    logic venda_ok;
    assign venda_ok = em_estoque &&
                      (credito >= {{(LARG_CREDITO-LARG_PRECO){1'b0}}, preco_sel});

    // -----------------------------------------------------------------
    // BLOCO 1 - registrador de estado e dados capturados
    // -----------------------------------------------------------------
    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            estado     <= S_IDLE;
            bebida_reg <= 2'b00;
            cobrar_reg <= 1'b0;
        end else begin
            estado <= prox_estado;
            if (estado == S_SELECAO) begin
                if (pulso_selecionar && venda_ok) begin
                    bebida_reg <= bebida_sel;  // congela a escolha
                    cobrar_reg <= 1'b1;        // e' uma venda
                end else if (pulso_cancelar) begin
                    cobrar_reg <= 1'b0;        // e' um cancelamento
                end
            end
        end
    end

    // -----------------------------------------------------------------
    // BLOCO 2 - logica de proximo estado
    // -----------------------------------------------------------------
    always_comb begin
        prox_estado = estado;
        unique case (estado)
            S_IDLE:    if (pulso_moeda) prox_estado = S_SELECAO;
            S_SELECAO: begin
                if (pulso_cancelar)
                    prox_estado = S_TROCO;
                else if (pulso_selecionar && venda_ok)
                    prox_estado = S_DISPENSA;
                // caso contrario permanece acumulando credito
            end
            S_DISPENSA: prox_estado = S_TROCO;
            S_TROCO:    prox_estado = S_IDLE;
            default:    prox_estado = S_IDLE;
        endcase
    end

    // -----------------------------------------------------------------
    // BLOCO 3 - logica das saidas (Moore, com flags de erro em S_SELECAO)
    // -----------------------------------------------------------------
    always_comb begin
        // valores padrao
        limpar_credito = 1'b0;
        vender         = 1'b0;
        entregar       = 1'b0;
        motor          = 4'b0000;
        troco_valido   = 1'b0;
        erro_credito   = 1'b0;
        erro_estoque   = 1'b0;

        unique case (estado)
            S_IDLE: ;
            S_SELECAO: begin
                // Sinaliza a razao de uma selecao rejeitada (LED de erro).
                if (pulso_selecionar && !venda_ok) begin
                    erro_estoque = !em_estoque;
                    erro_credito = em_estoque &&
                        (credito < {{(LARG_CREDITO-LARG_PRECO){1'b0}}, preco_sel});
                end
            end
            S_DISPENSA: begin
                entregar          = 1'b1;
                vender            = 1'b1;      // decrementa o estoque
                motor[bebida_reg] = 1'b1;      // aciona o motor da bebida
            end
            S_TROCO: begin
                troco_valido   = 1'b1;         // troco valido neste ciclo
                limpar_credito = 1'b1;         // credito zera na proxima borda
            end
            default: ;
        endcase
    end

    assign bebida_venda = bebida_reg;
    assign cobrar       = cobrar_reg;
    assign estado_debug = estado;

endmodule : coffee_fsm
