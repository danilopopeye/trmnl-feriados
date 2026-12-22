# trmnl-feriados

Plugin privado do [TRMNL](https://trmnl.com) que mostra o próximo feriado brasileiro com uma contagem regressiva e a lista dos que vêm depois. Feito com [trmnlp](https://github.com/usetrmnl/trmnlp).

## Dados

Os feriados vêm da API pública [feriados.niceatc.api.br](https://feriados.niceatc.api.br) (sem chave). O plugin faz um único poll por atualização, do ano corrente, e toda a lógica roda em Liquid puro nos templates: sem `transform.*`, sem código no servidor, então funciona no [BYOS](https://docs.trmnl.com/go/diy/byos).

O que o Liquid cuida para você:

- ordena a lista (a API não ordena) e mostra cada data uma única vez, como o tipo mais forte (nacional > estadual > facultativo), porque a API repete datas (ex.: o RJ lista o Carnaval como feriado estadual e como ponto facultativo);
- calcula "hoje" no fuso do dono do dispositivo e exibe a contagem em dias;
- depois do último feriado do ano (Natal), mostra o Ano Novo (01/01) como próximo e, se houver espaço, como item da lista, cobrindo a virada de ano enquanto o poll ainda traz o ano antigo;
- se a API falhar, exibe um aviso em vez de quebrar.

## Campos do plugin

| Campo | Tipo | Padrão | Descrição |
|---|---|---|---|
| `estado` | select (27 UFs) | Somente nacionais | Acrescenta os feriados estaduais da UF escolhida |
| `incluir_facultativos` | boolean | desligado | Inclui pontos facultativos (Carnaval, Corpus Christi, Dia do Servidor Público...) |
| `quantidade` | number (1 a 6) | 3 | Quantos feriados listar depois do próximo |

## Views

- **full** (800x480): tile de calendário (mês, dia, dia da semana) + próximo feriado com contagem + lista dos seguintes.
- **half_horizontal** e **quadrant**: tile + próximo feriado com contagem.
- **half_vertical**: tile + próximo feriado + lista dos seguintes.

## Desenvolvimento

```sh
trmnlp serve   # preview em http://localhost:4567 (valores locais em .trmnlp.yml)
trmnlp lint    # regras do design system
trmnlp test    # specs em tests/ (precisa de Firefox + libfaketime, ou a imagem Docker)
```

Os testes e os snapshots rodam na imagem `trmnl/trmnlp`, que já tem tudo:

```sh
docker run --rm -v "$PWD":/plugin trmnl/trmnlp test --report report
```

`trmnlp push` publica no TRMNL (o primeiro push grava o `id` em `src/settings.yml`); o workflow em `.github/workflows/trmnl.yml` faz lint, teste e push a cada commit na `main`, com `TRMNL_API_KEY` nos secrets do repositório.

## Estrutura

```
src/settings.yml      configuração do plugin, polling_url e campos
src/shared.liquid     lógica compartilhada (ordena, deduplica, calcula dias); não emite output
src/*.liquid          as quatro views
tests/                specs (trmnl.render) e fixtures reais da API
```
