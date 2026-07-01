// coffee_machine_top.sv
// Top-level da Maquina de Cafe Inteligente.
// Instancia e interconecta os 5 modulos:
//   user_interface  - condiciona botoes/moeda
//   credit_control  - acumula creditos
//   stock_control   - controla estoque das 4 bebidas
//   coffee_fsm      - FSM principal
//   change_generator- calcula o troco
import cafe_pkg::*;

module coffee_machine_top (
    input  logic       clk,
    input  logic       rst,

    // Entradas de usuario
    input  logic       botao_moeda,
    input  logic [1:0] tipo_moeda,        // MOEDA_1 / MOEDA_2 / MOEDA_5
    input  logic       botao_selecionar,
    input  logic       botao_cancelar,
    input  logic [1:0] bebida_sel,        // CAFE / CAPPUCCINO / CHOCOLATE / LATTE

    // Saidas de usuario
    output logic [3:0] motor,             // motor one-hot por bebida
    output logic       entregar,          // entrega em andamento
    output logic [LARG_CREDITO-1:0] display_credito,
    output logic [LARG_CREDITO-1:0] display_troco,
    output logic       troco_valido,
    output logic       erro_credito,
    output logic       erro_estoque,
    output logic [2:0] estado,

    // Estoque atual (display / verificacao)
    output logic [LARG_ESTOQUE-1:0] estoque_cafe,
    output logic [LARG_ESTOQUE-1:0] estoque_cappuccino,
    output logic [LARG_ESTOQUE-1:0] estoque_chocolate,
    output logic [LARG_ESTOQUE-1:0] estoque_latte
);

    // ------------------- sinais internos de interconexao -------------------
    logic                    pulso_moeda;
    logic [LARG_CREDITO-1:0] valor_moeda_i;
    logic                    pulso_selecionar;
    logic                    pulso_cancelar;

    logic [LARG_CREDITO-1:0] credito;
    logic                    em_estoque;

    logic                    limpar_credito;
    logic                    vender;
    logic [1:0]              bebida_venda;
    logic                    cobrar;

    // ------------------- 1. Interface de usuario -------------------
    user_interface u_ui (
        .clk              (clk),
        .rst              (rst),
        .botao_moeda      (botao_moeda),
        .tipo_moeda       (tipo_moeda),
        .botao_selecionar (botao_selecionar),
        .botao_cancelar   (botao_cancelar),
        .pulso_moeda      (pulso_moeda),
        .valor_moeda_o    (valor_moeda_i),
        .pulso_selecionar (pulso_selecionar),
        .pulso_cancelar   (pulso_cancelar)
    );

    // ------------------- 2. Controle de creditos -------------------
    credit_control u_credito (
        .clk           (clk),
        .rst           (rst),
        .pulso_moeda   (pulso_moeda),
        .valor_moeda_i (valor_moeda_i),
        .limpar        (limpar_credito),
        .credito       (credito)
    );

    // ------------------- 3. Controle de estoque -------------------
    stock_control u_estoque (
        .clk                (clk),
        .rst                (rst),
        .bebida_consulta    (bebida_sel),    // consulta a bebida apontada
        .em_estoque         (em_estoque),
        .vender             (vender),
        .bebida_venda       (bebida_venda),
        .estoque_cafe       (estoque_cafe),
        .estoque_cappuccino (estoque_cappuccino),
        .estoque_chocolate  (estoque_chocolate),
        .estoque_latte      (estoque_latte)
    );

    // ------------------- 4. FSM principal -------------------
    coffee_fsm u_fsm (
        .clk              (clk),
        .rst              (rst),
        .pulso_moeda      (pulso_moeda),
        .pulso_selecionar (pulso_selecionar),
        .pulso_cancelar   (pulso_cancelar),
        .bebida_sel       (bebida_sel),
        .credito          (credito),
        .em_estoque       (em_estoque),
        .limpar_credito   (limpar_credito),
        .vender           (vender),
        .bebida_venda     (bebida_venda),
        .cobrar           (cobrar),
        .entregar         (entregar),
        .motor            (motor),
        .troco_valido     (troco_valido),
        .erro_credito     (erro_credito),
        .erro_estoque     (erro_estoque),
        .estado_debug     (estado)
    );

    // ------------------- 5. Gerador de troco -------------------
    change_generator u_troco (
        .cobrar  (cobrar),
        .credito (credito),
        .preco   (preco_bebida(bebida_venda)),
        .troco   (display_troco)
    );

    // Credito acumulado tambem vai direto para o display.
    assign display_credito = credito;

endmodule : coffee_machine_top
