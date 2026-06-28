# 🔵 Detector de Sequências em VHDL
### Laboratório 7 — Circuitos Digitais · UTFPR

Implementação de uma **Máquina de Estados Finita (FSM)** em VHDL que detecta a sequência síncrona `010010`, derivada dos Registros de Aluno da equipe. O projeto foi desenvolvido e testado em uma placa FPGA Altera/Intel com displays de 7 segmentos e tratamento de repique (*debounce*) em hardware.

---

## 🎯 Objetivo

Projetar um sistema síncrono capaz de detectar uma sequência programada de 6 bits. Ao completar a sequência, o sistema exibe o resultado `1` no display de saída e trava o circuito até que um *reset* assíncrono seja acionado.

---

## 🧮 Cálculo da Sequência

A sequência foi derivada concatenando o **último** e o **primeiro dígito não nulo** dos RAs da equipe:

| Membro | RA      | Último dígito | Primeiro dígito | Concatenação |
|--------|---------|---------------|-----------------|--------------|
| 1      | ...9    | 9 → `1001`    | 2 → `0010`      | `1001 0010`  |
| 2      | ...1    | 1 → `0001`    | 2 → `0010`      | `0001 0010`  |

> **Alvo (últimos 6 bits):** ambas as concatenações resultam em **`010010`**

---

## 🛠️ Arquitetura do Sistema

O projeto é composto por três blocos funcionais encadeados:

```
btn_0 / btn_1
      │
      ▼
┌─────────────┐     ┌──────────────────┐     ┌─────────────┐
│   Debounce  │────▶│  Edge Detector   │────▶│     FSM     │────▶ est_out [6:0]
│  (20ms/50MHz)│     │ (1 pulso/clique) │     │             │────▶ res_out [6:0]
└─────────────┘     └──────────────────┘     └─────────────┘
                                                      ▲
                                               clock (50 MHz)
                                               rst (assíncrono)
```

| Bloco | Função |
|-------|--------|
| **Filtro Debounce** | Aguarda 20 ms de estabilidade antes de validar o sinal do botão (baseado no clock de 50 MHz) |
| **Edge Detector** | Converte o nível estável do botão em um único pulso de 1 ciclo de clock, avançando a FSM exatamente uma vez por pressionamento |
| **FSM** | Controla a lógica de transição de estados e os decodificadores para os displays de cátodo comum |

---

## 📌 Mapeamento de Pinos

| Sinal | Direção | Descrição |
|-------|---------|-----------|
| `clock` | Entrada | Clock nativo de 50 MHz do kit |
| `rst` | Entrada | Reset assíncrono, ativo em nível baixo (`0`) |
| `btn_0` | Entrada | Botão para inserir o bit `0` |
| `btn_1` | Entrada | Botão para inserir o bit `1` |
| `sw_sel` | Entrada | Chave seletora de módulo (preparada para múltiplos RAs) |
| `est_out[6:0]` | Saída | Display de 7 segmentos — estado atual (S0 a S6) |
| `res_out[6:0]` | Saída | Display de 7 segmentos — resultado (`0` ou `1`) |

---

## 🚦 Operação

Ao ligar a placa ou pressionar `rst`, a FSM inicializa no **Estado S0**.

Para detectar a sequência com sucesso, pressione os botões na ordem exata:

```
S0 ──[btn_0]──▶ S1 ──[btn_1]──▶ S2 ──[btn_0]──▶ S3 ──[btn_0]──▶ S4 ──[btn_1]──▶ S5 ──[btn_0]──▶ S6 ✓
```

| Passo | Botão   | Estado resultante |
|-------|---------|-------------------|
| 1     | `btn_0` | S1                |
| 2     | `btn_1` | S2                |
| 3     | `btn_0` | S3                |
| 4     | `btn_0` | S4                |
| 5     | `btn_1` | S5                |
| 6     | `btn_0` | **S6 — Sucesso**  |

**Ao atingir S6:**
- `res_out` muda de `0` para `1`
- O circuito entra em **modo travado** — novos cliques são ignorados
- Para reiniciar, pressione `rst`

---

## ⚠️ Lógica de Sobreposição (*Overlap*)

Ao errar um bit, a FSM **não retorna cegamente ao S0**. Ela analisa se o final da sequência incorreta serve como início válido de uma nova tentativa — comportamento chamado de **detecção com sobreposição**.

### Exemplos

**Erro em S3** — você digitou `010`, o próximo correto seria `0`, mas você pressiona `1`:

```
Sequência lida:  0 1 0 1
                       ↑ erro
Sufixo válido:     0 1  →  início de "01..."
FSM retrocede para: S2
```

**Erro em S4** — você digitou `0100`, o próximo correto seria `1`, mas você pressiona `0`:

```
Sequência lida:  0 1 0 0 0
                         ↑ erro
Sufixo válido:         0  →  primeiro passo válido
FSM retrocede para: S1
```

**Erro crítico em S2** — você digitou `01`, o próximo correto seria `0`, mas você pressiona `1`:

```
Sequência lida:  0 1 1
                     ↑ erro
Nenhum sufixo de "011" é prefixo de "010010"
FSM retorna para: S0  ← sem sobreposição aproveitável
```

---

## 📊 Tabela de Transições

| Estado Atual | Entrada | Próximo Estado | Saída (`res_out`) |
|:------------:|:-------:|:--------------:|:-----------------:|
| S0 | 0 | S1 | 0 |
| S0 | 1 | S0 | 0 |
| S1 | 0 | S1 | 0 |
| S1 | 1 | S2 | 0 |
| S2 | 0 | S3 | 0 |
| S2 | 1 | S0 | 0 |
| S3 | 0 | S4 | 0 |
| S3 | 1 | S2 | 0 |
| S4 | 0 | S1 | 0 |
| S4 | 1 | S5 | 0 |
| S5 | 0 | S6 | 0 |
| S5 | 1 | S0 | 0 |
| S6 | 0 | S6 | **1** |
| S6 | 1 | S6 | **1** |

---

## 🗂️ Estrutura do Projeto

```
lab7-fsm/
├── src/
│   ├── debounce.vhd        # Filtro anti-repique (20 ms @ 50 MHz)
│   ├── edge_detector.vhd   # Gerador de pulso único por clique
│   └── fsm_detector.vhd    # Máquina de estados principal
├── sim/
│   └── tb_fsm.vhd          # Testbench de simulação
├── constraints/
│   └── pinos.qsf           # Mapeamento de pinos (Quartus)
└── README.md
```

---

*Disciplina: Circuitos Digitais — UTFPR*
