// stock_control.sv
// Controle de estoque: mantem o numero de unidades de cada uma das
// 4 bebidas.
//
// - Apos o reset cada bebida tem ESTOQUE_INICIAL unidades.
// - em_estoque informa (combinacional) se a bebida CONSULTADA ainda
//   tem unidade disponivel (usado pela FSM para liberar a venda).
// - vender decrementa (1 ciclo) o estoque da bebida VENDIDA.
// - Os contadores sao expostos para o display e para o testbench.
import cafe_pkg::*;

module stock_control (
    input  logic       clk,
    input  logic       rst,

    // Consulta (combinacional) da bebida atualmente selecionada
    input  logic [1:0] bebida_consulta,
    output logic       em_estoque,

    // Venda: decrementa a bebida entregue
    input  logic       vender,          // pulso de 1 ciclo
    input  logic [1:0] bebida_venda,

    // Estoque atual de cada bebida (para display / verificacao)
    output logic [LARG_ESTOQUE-1:0] estoque_cafe,
    output logic [LARG_ESTOQUE-1:0] estoque_cappuccino,
    output logic [LARG_ESTOQUE-1:0] estoque_chocolate,
    output logic [LARG_ESTOQUE-1:0] estoque_latte
);

    // Um contador por bebida, indexado pelo codigo (0..3).
    logic [LARG_ESTOQUE-1:0] estoque [4];

    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            for (int i = 0; i < 4; i++)
                estoque[i] <= ESTOQUE_INICIAL;
        end else if (vender && (estoque[bebida_venda] != '0)) begin
            estoque[bebida_venda] <= estoque[bebida_venda] - 1'b1;
        end
    end

    // Ha estoque da bebida consultada?
    assign em_estoque = (estoque[bebida_consulta] != '0);

    // Espelha os contadores para as saidas nomeadas.
    assign estoque_cafe       = estoque[CAFE];
    assign estoque_cappuccino = estoque[CAPPUCCINO];
    assign estoque_chocolate  = estoque[CHOCOLATE];
    assign estoque_latte      = estoque[LATTE];

endmodule : stock_control
