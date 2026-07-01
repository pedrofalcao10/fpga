// credit_control.sv
// Controle de creditos: acumula o valor das moedas inseridas.
//
// - A cada pulso_moeda soma valor_moeda_i ao credito atual.
// - limpar zera o credito (usado ao final de uma venda ou cancelamento).
// - Satura no valor maximo para nao "dar a volta" (overflow).
import cafe_pkg::*;

module credit_control (
    input  logic                    clk,
    input  logic                    rst,
    input  logic                    pulso_moeda,     // moeda inserida (1 ciclo)
    input  logic [LARG_CREDITO-1:0] valor_moeda_i,   // valor em R$ da moeda
    input  logic                    limpar,          // zera o credito (1 ciclo)
    output logic [LARG_CREDITO-1:0] credito          // credito acumulado (R$)
);

    localparam logic [LARG_CREDITO-1:0] CREDITO_MAX = '1;  // saturacao

    // Soma com deteccao de saturacao (evita wrap-around do acumulador).
    logic [LARG_CREDITO:0] soma;  // 1 bit extra para detectar carry
    always_comb soma = {1'b0, credito} + {1'b0, valor_moeda_i};

    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            credito <= '0;
        end else if (limpar) begin
            credito <= '0;                       // prioridade: limpa
        end else if (pulso_moeda) begin
            credito <= soma[LARG_CREDITO] ? CREDITO_MAX
                                          : soma[LARG_CREDITO-1:0];
        end
    end

endmodule : credit_control
