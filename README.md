# trmnl-feriados

Plugin privado do [TRMNL](https://trmnl.com) que mostra o próximo feriado brasileiro com uma contagem regressiva e a lista dos que vêm depois. Feito com [trmnlp](https://github.com/usetrmnl/trmnlp).

## Dados

Os feriados vêm da API pública [feriados.niceatc.api.br](https://feriados.niceatc.api.br) (sem chave). O plugin polla o ano corrente e o seguinte (uma URL por linha, que o TRMNL entrega como `IDX_0` e `IDX_1`) e toda a lógica roda em Liquid puro nos templates: sem `transform.*`, sem código no servidor, então funciona no [BYOS](https://docs.trmnl.com/go/diy/byos). Um servidor que só polla a primeira linha também funciona: a resposta chega como `data` e o markup aceita os dois formatos.

O que o Liquid cuida para você:

- ordena a lista (a API não ordena) e mostra cada data uma única vez, como o tipo mais forte (nacional > estadual > facultativo), porque a API repete datas (ex.: o RJ lista o Carnaval como feriado estadual e como ponto facultativo);
- calcula "hoje" no fuso do dono do dispositivo e exibe a contagem em dias;
- quando o ano seguinte ainda não foi polado (ou a API falhou pra ele), mostra o Ano Novo (01/01) como próximo e, se houver espaço, como item da lista;
- se a API falhar, exibe um aviso em vez de quebrar.

## Campos do plugin

| Campo | Tipo | Padrão | Descrição |
|---|---|---|---|
| `estado` | select (27 UFs) | Somente nacionais | Acrescenta os feriados estaduais da UF escolhida |
| `incluir_facultativos` | boolean | desligado | Inclui pontos facultativos (Carnaval, Corpus Christi, Dia do Servidor Público...) |
| `quantidade` | number (1 a 6) | 6 | Quantos feriados listar depois do próximo, em duas colunas (até 4 no half_vertical) |

## Views

- **full** (800x480): estilo próprio (classes `pf-*` num `<style>` do `shared.liquid`, com `no_style_restyling_framework` aceito no `.trmnlp.yml`): tile de calendário com moldura de 4px, próximo feriado com contagem, régua e até 4 feriados seguintes em duas colunas, em peso 900/700 e preto puro para o 1-bit. Calibrado para a tela OG; não escala sozinho para outros modelos.
- **half_horizontal** e **quadrant**: tile + próximo feriado com contagem.
- **half_vertical**: tile + próximo feriado + os seguintes em duas colunas (classes do framework).

## Desenvolvimento

```sh
trmnlp serve       # preview em http://localhost:4567 (valores locais em .trmnlp.yml)
bin/check          # tudo que não precisa de browser: trmnlp lint, theme-check, export do Terminus
bin/render         # renderiza uma view só em texto, com fixture e relógio congelados (veja --help)
bin/install-hooks  # ativa o pre-commit que roda bin/check (uma vez por clone)
bin/test           # a suíte completa na imagem Docker -- abre o Docker, então é pra você rodar
bin/package        # roda o bin/check e grava os dois zips abaixo
bin/terminus_check.rb  # render check com o renderer e o sanitizer do Terminus (o CI roda; precisa das gems superfluid, sanitize e timecop)
```

O `bin/check` exige o `theme-check` (`gem install theme-check`), o linter de Liquid da Shopify. Ele parseia em modo estrito, então barra o que o `trmnlp lint` aceita: filtro dentro de condição `if`/`unless`/`elsif` ou dentro de `[...]`, que o parser padrão descarta em silêncio.

`bin/package` grava na raiz:

- `trmnl-feriados.zip` — os arquivos de `src/` soltos na raiz, o formato que o `trmnlp push` sobe e o trmnl.com importa;
- `trmnl-feriados-terminus.zip` — `configuration.yml` + `template.html.liquid`, o formato que o [Terminus](https://github.com/usetrmnl/terminus) (o BYOS oficial em Ruby) importa. Lá o plugin é um template único, os campos vêm em `extension.values` e as respostas do poll em `source_1`, `source_2`...; o `shared.liquid` detecta `extension` e serve os dois mundos. O sanitizer do Terminus remove urls `data:`, então lá o ícone do calendário vira um `<svg>` inline.

Os testes rodam na imagem `trmnl/trmnlp` (o CI usa a `v0.35.3`), que já tem tudo; é o que `bin/test` faz:

```sh
docker run --rm -v "$PWD":/plugin trmnl/trmnlp:v0.35.3 test --report report
```

`trmnlp push` publicaria no TRMNL, mas este plugin não é publicado lá: não há conta. O workflow em `.github/workflows/ci.yml` roda o `bin/check` (lint e theme-check, via `bin/package`), os testes e o render check do Terminus (`bin/terminus_check.rb`) a cada commit na `main` e em cada PR; uma tag `vX.Y.Z` dispara o `release.yml`, que publica os dois zips como assets de uma release do GitHub, com as notas da seção correspondente do `CHANGELOG.md`.

## Estrutura

```
src/settings.yml      configuração do plugin, polling_url e campos
src/shared.liquid     lógica compartilhada (ordena, deduplica, calcula dias) e o `<style>` do full view
src/*.liquid          as quatro views
bin/package           lint e os dois zips: `trmnl-feriados.zip` (trmnl.com) e `trmnl-feriados-terminus.zip` (Terminus)
bin/terminus_export.rb  escreve o configuration.yml + template.html.liquid do zip do Terminus
bin/terminus_check.rb  renderiza esse export com o renderer e o sanitizador do Terminus
tests/                specs (trmnl.render) e fixtures reais da API
```
