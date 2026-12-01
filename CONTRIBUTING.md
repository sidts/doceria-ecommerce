# Contribuindo

## Fluxo de trabalho

1. Toda mudança parte de uma **issue**. Se não existir, abra uma usando os templates (feature ou bug).
2. Crie uma branch a partir da `main` atualizada:

   ```bash
   git checkout main && git pull
   git checkout -b feat/7-catalogo-de-produtos
   ```

3. Faça commits pequenos, separados por assunto (ex.: migration, contexto, tela, testes).
4. Rode `mix precommit` e teste localmente.
5. Abra o PR para a `main` usando o template. O CI precisa passar e **o PR precisa ser aprovado antes do merge**.
6. Quem faz o merge é o mantenedor (`@sidts`), com **squash** ou **merge commit**, apagando a branch depois.

### Proteção da `main`

A `main` é protegida no GitHub:

- **Não aceita push direto.** Toda mudança entra por pull request.
- **Exige 1 aprovação do dono do código** (`.github/CODEOWNERS`, hoje `@sidts`). Uma aprovação perde a validade se chegarem commits novos depois dela.
- **Exige o CI verde** (job `Lint e testes`), com a branch atualizada em relação à `main`.
- **Exige todas as conversas de revisão resolvidas.**
- **Não aceita force push nem exclusão** da `main`.

O mantenedor, como administrador, pode mergear os próprios PRs sem aprovação, já que o GitHub não deixa ninguém aprovar o próprio PR.

**Contribuição externa:** sem acesso de escrita, faça um **fork**, crie a branch no fork e abra o PR para a `main` deste repositório. No primeiro PR, o CI só roda depois que o mantenedor autorizar.

### Nome das branches

`<tipo>/<número-da-issue>-<descrição-curta>`

| Tipo | Quando usar | Exemplo |
|---|---|---|
| `feat` | funcionalidade nova | `feat/16-carrinho` |
| `fix` | correção de bug | `fix/31-preco-arredondado` |
| `docs` | só documentação | `docs/21-documentacao-inicial` |
| `ci` | pipeline e automações | `ci/2-github-actions` |
| `chore` | setup, dependências, manutenção | `chore/40-atualiza-phoenix` |
| `refactor` | mudança sem alterar comportamento | `refactor/45-contexto-orders` |

### PRs empilhados

Quando uma tarefa depende de outra que ainda não foi mergeada, a branch nova parte da branch anterior e o PR aponta para ela (base = branch anterior). Ao mergear e apagar a branch de baixo, o GitHub muda a base do PR seguinte para a `main` automaticamente. **Mergeie na ordem da pilha.**

## Commits

Seguimos [Conventional Commits](https://www.conventionalcommits.org/pt-br/), com a mensagem em português:

```
<tipo>(<escopo opcional>): <descrição no imperativo, minúscula>
```

Exemplos:

```
feat(banco): cria categorias e produtos no contexto Catalog
fix(checkout): corrige cálculo do frete para retirada na loja
docs: explica como rodar o projeto localmente
```

Tipos: `feat`, `fix`, `docs`, `style`, `refactor`, `test`, `ci`, `chore`.
Escopos comuns: `banco`, `ui`, `home`, `auth`, `catalogo`, `carrinho`, `checkout`, `admin`.

## Pull requests

O template de PR pede três seções:

- **Briefing**: o que o PR entrega, em uma ou duas frases, e `Closes #N`.
- **Context**: por que, de qual sprint faz parte, dependências e decisões que o revisor precisa avaliar.
- **Changes**: lista objetiva do que mudou.

Inclua também **como testar** e o que foi testado. Mudanças visuais devem informar as larguras conferidas (desktop e mobile).

Coloque as labels de área e tipo e o milestone da sprint.

## Padrões de código

- `mix format` e `mix credo --strict` sem avisos (o CI bloqueia).
- Regras de negócio ficam nos contextos (`lib/doceria/`). A camada web não usa o `Repo` direto.
- Todo schema novo vem com migration gerada por `mix ecto.gen.migration`, validações no changeset e constraints no banco.
- Dinheiro sempre em centavos (inteiro).
- Toda funcionalidade nova vem com testes. Use as fixtures de `test/support/fixtures`.
- Textos da interface em português do Brasil.
