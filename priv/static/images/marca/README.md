# Imagens da marca

Arquivos do design system **Sequilhos da Marília** (Assets › Logos, Personagens e Icones),
com os mesmos nomes do manual. Não edite nem recolora os logos e os personagens.

| Arquivo | Onde aparece no site |
|---|---|
| `logo-principal.png` (1600 × 560) | topo do site (tema claro) |
| `logo-perfil.png` (1080 × 1080) | original; o site usa a versão reduzida abaixo |
| `favicon-192.png` (192 × 192) | favicon, ícone do celular e topo no tema escuro; gerado a partir do `logo-perfil.png` |
| `logo-selo.png` (1080 × 1080) | seção "Sobre" |
| `logo-vertical.png` (1000 × 1000) | não usado por enquanto (espaços quadrados) |
| `logo-assinatura.png` (1040 × 440) | não usado: o rodapé desenha a assinatura em texto (`<.assinatura>`) |
| `personagens/rolinho.svg` | cartão do Tradicional |
| `personagens/goiabinha.svg` | cartão da Goiabinha |
| `personagens/chocolate-branco-avela.svg` | cartão do Chocolate Branco com Avelã |
| `icones/sequilho.svg` | passo "Escolha" e telas de conta |
| `icones/sacola.svg` | passo "Encomende" |
| `icones/entrega.svg` | passo "Retire ou receba" |
| `icones/carinho.svg` | telas de cadastro e senha |
| `icones/pote.svg` | não usado por enquanto |

Os personagens ficam em SVG (1 a 2 KB cada, nítidos em qualquer tela). Os PNGs dos
personagens, para gráfica e redes, ficam no design system.

Os ícones são aplicados como máscara CSS (`<.icone_marca>`, utilitário `icone-marca`) e
pintados com a cor do texto, por isso funcionam também no tema escuro.
