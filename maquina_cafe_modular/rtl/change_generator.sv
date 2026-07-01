// change_generator.sv
// Gerador de troco (combinacional).
//
// Calcula quanto deve ser devolvido ao usuario:
//   - cobrar = 1 (venda):       troco = credito - preco
//   - cobrar = 0 (cancelamento): troco = credito  (devolve tudo)
//
// A FSM so ativa a venda quando credito >= preco, mas o modulo tambem
// protege contra credito insuficiente devolvendo 0 nesse caso.
import cafe_pkg::*;

module change_generator (
    input  logic                    cobrar,   // 1=venda, 0=cancelamento
    input  logic [LARG_CREDITO-1:0] credito,
    input  logic [LARG_PRECO-1:0]   preco,
    output logic [LARG_CREDITO-1:0] troco
);

    logic [LARG_CREDITO-1:0] debito;
    assign debito = cobrar ? {{(LARG_CREDITO-LARG_PRECO){1'b0}}, preco}
                           : '0;

    always_comb begin
        if (credito >= debito)
            troco = credito - debito;
        else
            troco = '0;  // protecao: nunca devolve valor negativo
    end

endmodule : change_generator
