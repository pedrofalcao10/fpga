# Máquina de Café Inteligente — Projeto Final (trilha Xcelium)

Projeto digital completo em **SystemVerilog**, verificado por simulação
funcional no **Cadence Xcelium**. Escopo deliberadamente restrito à parte de
**RTL + verificação (Xcelium)**; a parte de síntese/análise física (Genus:
área, potência, caminho crítico, Fmax, pós-síntese) **não** faz parte deste
projeto.

## Requisitos funcionais atendidos

| Requisito                       | Onde é implementado                                  |
|---------------------------------|------------------------------------------------------|
| Seleção de ≥ 4 bebidas          | `cafe_pkg` (4 bebidas) + `coffee_fsm` + `stock_control` |
| Controle de créditos            | `credit_control.sv`                                  |
| Troco                           | `change_generator.sv`                                |
| Cancelamento                    | `coffee_fsm.sv` (estado `S_TROCO` com `cobrar=0`)    |
| Controle de estoque             | `stock_control.sv`                                   |

### Bebidas e preços

| Código (`bebida_sel`) | Bebida       | Preço |
|-----------------------|--------------|-------|
| `2'b00`               | Café         | R$ 4  |
| `2'b01`               | Cappuccino   | R$ 6  |
| `2'b10`               | Chocolate    | R$ 5  |
| `2'b11`               | Latte        | R$ 5  |

### Moedas aceitas

| Código (`tipo_moeda`) | Valor  |
|-----------------------|--------|
| `2'b00`               | R$ 1   |
| `2'b01`               | R$ 2   |
| `2'b10`               | R$ 5   |
| `2'b11`               | inválida (ignorada) |

Estoque inicial: **5 unidades** por bebida.

## Arquitetura (projeto modularizado)

```
                         coffee_machine_top
   botoes/moeda ─► user_interface ─┐
                                   │ pulsos + valor
                                   ▼
                             credit_control ──credito──┐
                                   │                    │
   bebida_sel ─────────────────────┼──────────┐         │
                                   ▼          ▼         ▼
                            stock_control   coffee_fsm (FSM 3 blocos)
                             em_estoque ─►    │  │  │
                             ◄── vender ──────┘  │  └── motor/entregar/erros
                                                 │
                                                 ▼
                                         change_generator ─► troco
```

Módulos (todos em `rtl/`):

| Arquivo                 | Papel                                            |
|-------------------------|--------------------------------------------------|
| `cafe_pkg.sv`           | Pacote: bebidas, preços, moedas, estoque, estados |
| `user_interface.sv`     | Interface de usuário (debounce/borda + decodifica moeda) |
| `credit_control.sv`     | Controle de créditos (acumula/limpa, com saturação) |
| `stock_control.sv`      | Controle de estoque das 4 bebidas                |
| `change_generator.sv`   | Gerador de troco (combinacional)                 |
| `coffee_fsm.sv`         | FSM principal (3 blocos: `always_ff` + 2×`always_comb`) |
| `coffee_machine_top.sv` | Top-level: interconexão dos módulos              |

## FSM principal

```
        insere 1ª moeda
 S_IDLE ───────────────► S_SELECAO ──seleção válida──► S_DISPENSA
   ▲                       │  ▲  │                          │
   │                       │  │  └─(mais moedas)            │ (1 ciclo:
   │                  cancelar │                            │  entrega +
   │                       ▼  │                             │  decrementa
   └───────── S_TROCO ◄─────┘ └── seleção inválida          │  estoque)
     (devolve troco,          (mantém estado + LED de erro)  │
      limpa crédito)  ◄──────────────────────────────────────┘
```

- **Seleção válida** = crédito ≥ preço **E** bebida em estoque.
- **Cancelamento** vai direto a `S_TROCO` e devolve todo o crédito.
- **Seleção inválida** mantém `S_SELECAO` e pulsa `erro_credito` ou `erro_estoque`.

## Como simular (Xcelium)

No servidor com o Xcelium disponível (`xrun` no PATH):

```bash
cd run
bash run_xcelium.sh          # simulação batch (relatório no terminal)
bash run_xcelium.sh gui      # abre o SimVision para ver as formas de onda
bash run_xcelium.sh clean    # limpa arquivos gerados
```

Formas de onda geradas:
- `waves.shm` — base nativa do SimVision (`$shm_open`/`$shm_probe`).
- `coffee.vcd` — VCD portátil (`$dumpfile`/`$dumpvars`).

## Testbench autochecking (`tb/tb_coffee_machine_top.sv`)

Verificação **automática** via `task check(...)` com contadores PASS/FALHA.
Cobre os quatro tipos exigidos:

- **Normais:** compra de cada uma das 4 bebidas (pagamento exato e com troco).
- **Erro:** seleção com crédito insuficiente; seleção de bebida sem estoque.
- **Borda:** moeda inválida ignorada; cancelamento; cancelar em repouso.
- **Validação automática:** ao final imprime estatísticas e o veredito
  (`SUCESSO` ou `$error` com o número de falhas).

Ao final o testbench também imprime **estatísticas de funcionamento**
(vendas por bebida, receita, troco devolvido, cancelamentos e estoque final),
atendendo ao item "Resultados Esperados / análise de desempenho".

Ver o detalhamento no relatório técnico em [`docs/relatorio.md`](docs/relatorio.md).
