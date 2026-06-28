Laboratório 7 - Detector de Sequências em VHDL

Este projeto implementa uma Máquina de Estados Finita (FSM) em VHDL para detectar uma sequência síncrona específica de 6 bits (010010). O projeto foi desenvolvido para a disciplina de Circuitos Digitais (UTFPR) e testado em uma placa FPGA Altera/Intel, utilizando displays de 7 segmentos para interface visual e botões com tratamento de repique (debounce).
🎯 Objetivo

Projetar um sistema síncrono que detecte uma sequência programada derivada dos Registros de Aluno (RAs) da equipe. O sistema exibe o estado atual e aciona um display de resultado ("1") quando a sequência é concluída, travando o circuito até que um reset assíncrono seja acionado.
🧮 Cálculo da Sequência da Equipe

A sequência de 6 bits foi calculada concatenando o último e o primeiro dígito não nulos dos RAs da equipe:

    RA 1: Final 9 (1001) / Início 2 (0010) -> 1001 0010

    RA 2: Final 1 (0001) / Início 2 (0010) -> 0001 0010

    Alvo (Últimos 6 bits): Ambas as concatenações resultam em 010010.

🛠️ Arquitetura de Hardware e I/O

O projeto resolve problemas mecânicos físicos (bouncing) e sincronização, estruturando-se em três blocos principais:

    Filtro Debounce: Garante que os contatos metálicos dos botões estabilizem (delay de 20ms baseado em um clock de 50 MHz) antes de validar o sinal.

    Detector de Borda (Edge Detector): Converte o pressionar do botão em um único pulso de 1 ciclo de clock, permitindo que a FSM avance exatamente um estado por clique.

    FSM (Máquina de Estados): Controla a lógica de transição e os decodificadores para displays de Cátodo Comum.

Mapeamento de Pinos

    clock: Clock nativo de 50 MHz do kit.

    rst: Botão de Reset (Assíncrono, Ativo em 0).

    btn_0: Botão de pressão para inserir o bit 0.

    btn_1: Botão de pressão para inserir o bit 1.

    sw_sel: Chave seletora de módulo (preparada para múltiplos RAs).

    est_out [6:0]: Display de 7 segmentos mostrando o Estado Atual (0 a 6).

    res_out [6:0]: Display de 7 segmentos mostrando o Resultado (0 ou 1).

🚦 Como Operar o Sistema (Condição de Sucesso)

Ao ligar a placa ou pressionar rst, a FSM inicia no Estado 0 (S0).
Para encerrar a sequência com sucesso, você deve inserir os botões na ordem exata do alvo 010010. Cada acerto avança a FSM em um nível:

    Aperte btn_0 -> Avança para S1

    Aperte btn_1 -> Avança para S2

    Aperte btn_0 -> Avança para S3

    Aperte btn_0 -> Avança para S4

    Aperte btn_1 -> Avança para S5

    Aperte btn_0 -> Avança para S6 (Sucesso)

O que acontece ao finalizar:
Ao atingir o estado S6, o display de Resultado (res_out) muda de 0 para 1. A máquina entra em estado de travamento (Lock). Qualquer novo clique nos botões de entrada será ignorado. Para reiniciar o processo, é obrigatório pressionar o botão rst.
⚠️ O que Acontece se Eu Errar? (Lógica de Sobreposição)

O detector de sequência foi projetado com análise de sobreposição (overlap). Isso significa que, ao errar um bit, a máquina não zera cegamente para o S0. Ela avalia se o final da sequência errada que você digitou serve como o início de uma nova tentativa válida.

Exemplos de correção automática de rota:

    Erro no Estado 3 (S3): Você já digitou 010. O próximo bit correto seria 0. Se você apertar o botão errado (1), sua sequência lida se torna 0101. A sequência inteira está errada, mas os últimos dois bits (01) formam o início perfeito de uma nova tentativa. Portanto, a FSM não volta para zero, ela retrocede para o S2 (o estado que representa ter "01" acumulado).

    Erro no Estado 4 (S4):
    Você já digitou 0100. O próximo correto seria 1. Se apertar 0, a sequência lida vira 01000. O último bit (0) serve como o primeiro passo da nossa sequência alvo. Assim, a FSM retorna ao S1.

    Erros Críticos:
    Se você estiver no S2 (tem "01") e apertar 1, a string fica 011. Nenhuma parte do final de "011" se encaixa no início do nosso alvo 010010. Neste caso específico, sem sobreposição aproveitável, a FSM zera e retorna ao S0.