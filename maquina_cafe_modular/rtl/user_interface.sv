// user_interface.sv
// Interface de usuario: condiciona as entradas fisicas da maquina.
//
// Converte os botoes (nivel) em pulsos de um ciclo (deteccao de borda
// de subida) e decodifica o valor da moeda inserida. Assim a FSM
// principal recebe eventos limpos, sem repeticao enquanto o botao
// permanece pressionado.
import cafe_pkg::*;

module user_interface (
    input  logic       clk,
    input  logic       rst,

    // Botoes fisicos (nivel) e chave de selecao de moeda
    input  logic       botao_moeda,       // pressionado ao inserir moeda
    input  logic [1:0] tipo_moeda,        // qual moeda (MOEDA_1/2/5)
    input  logic       botao_selecionar,  // confirma a compra
    input  logic       botao_cancelar,    // cancela e pede troco total

    // Eventos (pulsos de 1 ciclo) para a FSM
    output logic                      pulso_moeda,
    output logic [LARG_CREDITO-1:0]   valor_moeda_o,
    output logic                      pulso_selecionar,
    output logic                      pulso_cancelar
);

    // Registradores de atraso para deteccao de borda de subida.
    logic botao_moeda_d;
    logic botao_selecionar_d;
    logic botao_cancelar_d;

    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            botao_moeda_d      <= 1'b0;
            botao_selecionar_d <= 1'b0;
            botao_cancelar_d   <= 1'b0;
        end else begin
            botao_moeda_d      <= botao_moeda;
            botao_selecionar_d <= botao_selecionar;
            botao_cancelar_d   <= botao_cancelar;
        end
    end

    // Decodifica o valor em R$ da moeda escolhida (0 se invalida).
    assign valor_moeda_o = valor_moeda(tipo_moeda);

    // Pulso = 1 apenas no ciclo da borda de subida (nivel & ~nivel_ant).
    // A moeda so gera pulso se tiver valor valido (!= 0) -> moeda
    // invalida (tipo 2'b11) e' simplesmente ignorada.
    assign pulso_moeda      = botao_moeda & ~botao_moeda_d & (valor_moeda_o != '0);
    assign pulso_selecionar = botao_selecionar & ~botao_selecionar_d;
    assign pulso_cancelar   = botao_cancelar   & ~botao_cancelar_d;

endmodule : user_interface
