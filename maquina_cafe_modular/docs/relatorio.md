# Relatório Técnico — Máquina de Café Inteligente

**Disciplina:** TI0158 - SISTEMAS ELETRÔNICOS DIGITAIS RECONFIGURÁVEIS (2026.1 - T01)

**Projeto Final — Projeto 1:** Máquina de Café Inteligente

**Ferramenta:** Cadence Xcelium (`xrun`) — verificação funcional RTL

> **Escopo:** este relatório cobre apenas a trilha **Xcelium** (RTL +
> verificação funcional). Os itens de síntese lógica e análise física do
> enunciado geral — scripts TCL do Genus, netlist Verilog sintetizado,
> testbench pós-síntese, área, potência, caminho crítico, Fmax e comparação
> RTL × pós-síntese — **não** fazem parte da entrega e foram omitidos
> intencionalmente.

---

## 1. Objetivo

Desenvolver, em SystemVerilog, uma máquina de café que:

1. selecione entre **4 bebidas**;
2. faça **controle de créditos** a partir de moedas de R$1, R$2 e R$5;
3. calcule e devolva **troco**;
4. permita **cancelamento** com devolução total do crédito;
5. mantenha **controle de estoque** por bebida.

E verificar tudo por um **testbench autochecking** cobrindo cenários normais,
de erro e de borda, com validação automática e estatísticas.

## 2. Arquitetura modular

O sistema é dividido em cinco módulos funcionais (mais um pacote de
definições e o top-level), exatamente como sugerido no enunciado:

| Módulo sugerido        | Arquivo               | Descrição |
|------------------------|-----------------------|-----------|
| Interface de usuário   | `user_interface.sv`   | Detecta borda de subida dos botões (gera pulsos de 1 ciclo) e decodifica o valor da moeda. Moeda inválida não gera pulso. |
| Controle de créditos   | `credit_control.sv`   | Acumulador de crédito com saturação; zera ao fim da transação. |
| Controle de estoque    | `stock_control.sv`    | Um contador por bebida; sinaliza `em_estoque` e decrementa na venda. |
| Gerador de troco       | `change_generator.sv` | Combinacional: `troco = crédito − preço` (venda) ou `crédito` (cancelamento). |
| FSM principal          | `coffee_fsm.sv`       | Máquina de estados de 3 blocos que coordena tudo. |
| (definições)           | `cafe_pkg.sv`         | `enum`s e funções de preço/valor de moeda compartilhados. |
| (top-level)            | `coffee_machine_top.sv` | Interconexão dos cinco módulos. |

O uso de um **pacote** (`cafe_pkg`) centraliza as constantes (códigos de
bebida, tabela de preços, valores de moeda, estoque inicial e codificação de
estados), evitando "números mágicos" espalhados pelo RTL.

## 3. Máquina de estados

FSM de **3 blocos** (registro de estado em `always_ff`; próximo estado e
saídas em `always_comb`), no mesmo estilo do trabalho anterior da máquina de
refrigerante.

| Estado       | Significado                                   | Saídas ativas |
|--------------|-----------------------------------------------|---------------|
| `S_IDLE`     | Repouso, sem crédito                           | —             |
| `S_SELECAO`  | Crédito acumulado; aceita moedas/seleção/cancelamento | `erro_credito`/`erro_estoque` (se seleção inválida) |
| `S_DISPENSA` | Entrega da bebida (1 ciclo)                    | `entregar`, `motor[bebida]`, `vender` |
| `S_TROCO`    | Devolve troco e limpa crédito (1 ciclo)        | `troco_valido`, `limpar_credito` |

Transições principais:

- `S_IDLE → S_SELECAO`: primeira moeda válida inserida.
- `S_SELECAO → S_DISPENSA`: `botao_selecionar` **e** `crédito ≥ preço` **e** `em_estoque`.
- `S_SELECAO → S_TROCO`: `botao_cancelar` (devolve o crédito total).
- `S_DISPENSA → S_TROCO → S_IDLE`: fluxo automático de finalização.

Seleção inválida (crédito insuficiente ou bebida esgotada) **mantém** o
estado `S_SELECAO` e pulsa o LED de erro correspondente, preservando o
crédito já inserido.

## 4. Estratégia de verificação (testbench autochecking)

Arquivo: `tb/tb_coffee_machine_top.sv`.

- **`task`s de estímulo**: `reset_dut`, `inserir_moeda`, `selecionar`,
  `cancelar` — geram os estímulos sincronizados ao clock.
- **`task check(nome, condição)`**: mecanismo automático de validação;
  incrementa contadores e imprime `[PASS]`/`[FALHA]` com o instante de tempo.
- **Latches de evento por cenário**: como as saídas Moore de `S_DISPENSA` e
  `S_TROCO` duram apenas 1 ciclo, um bloco `always @(posedge clk)` captura os
  eventos (`entregou_visto`, `motor_visto`, `troco_visto`, `troco_capturado`,
  flags de erro), zerados por `limpa_flags()` no início de cada cenário.
- **Estatísticas cumulativas**: bloco separado contabiliza vendas por bebida,
  receita, troco devolvido e cancelamentos.

### 4.1 Cenários

| # | Tipo   | Cenário |
|---|--------|---------|
| C0 | —     | Estado e estoques após reset |
| C1 | normal | Compra de **Café** com pagamento exato (R$2+R$2) |
| C2 | normal | Compra de **Cappuccino** com troco (paga R$7, preço R$6) |
| C3 | normal | Compra de **Chocolate** com uma moeda de R$5 (exato) |
| C4 | normal | Compra de **Latte** com troco (paga R$6, preço R$5) |
| C5 | erro   | Crédito insuficiente e depois recarga bem-sucedida |
| C6 | borda  | Cancelamento com devolução total (R$7) |
| C7 | erro   | Esgotar o estoque de Chocolate e tentar comprar sem estoque |
| C8 | borda  | Moeda inválida (`2'b11`) é ignorada |
| C9 | borda  | Cancelar em repouso não faz nada |

## 5. Resultados esperados

### 5.1 Relatório de verificação

Todos os `check` devem passar; o testbench encerra imprimindo:

```
  Testes executados .......... 42
  Aprovados (PASS) ........... 42
  Reprovados (FALHA) ......... 0

  >>> SUCESSO: todos os testes passaram. <<<
```

### 5.2 Estatísticas de funcionamento (exemplo gerado pela simulação)

| Métrica                | Valor |
|------------------------|-------|
| Vendas totais          | 9     |
| — Café                 | 2     |
| — Cappuccino           | 1     |
| — Chocolate            | 5     |
| — Latte                | 1     |
| Cancelamentos          | 3     |
| Receita (R$)           | 44    |
| Troco devolvido (R$)   | 14    |
| Estoque final          | café=3, cappuccino=4, chocolate=0, latte=4 |

### 5.3 Formas de onda

Abrir no SimVision (`bash run_xcelium.sh gui`) e observar, para uma compra:
`bebida_sel` → transição de `estado` (`S_SELECAO`→`S_DISPENSA`→`S_TROCO`) →
pulso em `motor`/`entregar` → `troco_valido` com `display_troco` → `credito`
voltando a zero.

## 6. Análise de desempenho (RTL)

Como a síntese física está fora do escopo, a análise de desempenho é feita em
termos de **ciclos de clock** (comportamento temporal do RTL):

- **Acúmulo de crédito:** 1 ciclo por moeda (um pulso → uma soma).
- **Latência da transação** (do instante da seleção válida até voltar ao
  repouso): **3 ciclos** — `S_SELECAO → S_DISPENSA → S_TROCO → S_IDLE`.
- **Entrega/estoque:** o decremento de estoque e o acionamento do motor
  ocorrem ambos no mesmo ciclo (`S_DISPENSA`), garantindo consistência.
- **Troco:** calculado de forma **combinacional** e amostrado no ciclo de
  `S_TROCO`, antes de o crédito ser zerado — sem ciclo adicional.
- **Caminho combinacional mais longo (qualitativo):** comparador
  `crédito ≥ preço` na FSM e a subtração no gerador de troco; ambos operam
  sobre 8 bits, compatíveis com clock elevado. A medida exata de Fmax
  dependeria da síntese (fora do escopo).

## 7. Conclusão

O projeto cumpre integralmente os requisitos funcionais do Projeto 1 na
trilha Xcelium: seleção de 4 bebidas, controle de créditos, troco,
cancelamento e controle de estoque, com projeto modularizado, FSM de 3
blocos e testbench autochecking com validação automática, estatísticas e
formas de onda.
