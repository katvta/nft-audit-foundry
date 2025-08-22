# Puppy Raffle – Protocolo de Rifa Segura para NFTs de Cachorros

## Visão Geral do Projeto

O Puppy Raffle é um protocolo de rifa descentralizado que permite aos usuários participarem de sorteios para ganhar NFTs de cachorros colecionáveis. Diferente de rifas tradicionais, este projeto implementa mecanismos de segurança robustos para garantir transparência, justiça e proteção contra fraudes, enquanto mantém uma experiência de usuário simples e intuitiva.

O protocolo é projetado para:
- Permitir que múltiplos usuários entrem na rifa com uma única transação
- Garantir que endereços duplicados não possam participar
- Oferecer opção de reembolso para participantes
- Realizar sorteios periódicos com resultados verificáveis
- Distribuir prêmios e taxas de forma transparente

Este projeto demonstra como construir um protocolo de rifa seguro e justo em blockchain, adequado para distribuição de NFTs colecionáveis, promoções de marketing ou qualquer cenário que exija sorteios descentralizados.

---

## Fluxo Operacional Detalhado

### Participação na Rifa
1. Um usuário chama `enterRaffle()` com uma lista de endereços participantes
2. O protocolo verifica:
   - Se não há endereços duplicados
   - Se o valor enviado é suficiente para todos os participantes
   - Se o período de entrada ainda está aberto
3. Os endereços são adicionados à lista de participantes
4. O valor é dividido entre taxa do protocolo e pool de prêmios
5. O usuário recebe um recibo de participação

### Solicitação de Reembolso
1. Um participante chama `refund()` antes do sorteio
2. O protocolo verifica se:
   - O participante está na lista
   - O período de entrada ainda está aberto
3. O valor pago (menos taxa) é devolvido ao participante
4. O endereço é removido da lista de participantes

### Realização do Sorteio
1. Após o tempo configurado (X segundos), qualquer pessoa pode chamar `drawWinner()`
2. O protocolo verifica se:
   - O período de entrada terminou
   - Há participantes suficientes
3. Um vencedor é selecionado usando um mecanismo de aleatoriedade verificável
4. O NFT do cachorro é cunhado e enviado ao vencedor
5. Os fundos são distribuídos:
   - Taxa para o endereço configurado pelo owner
   - Restante para o vencedor

---

## Mecanismos de Segurança Implementados

### Proteção contra Endereços Duplicados
- Validação rigorosa de participantes únicos
- Verificação de lista completa antes da adição
- Prevenção de manipulação da lista de participantes
- Proteção contra ataques de spam

### Reembolso Seguro
- Restrição de reembolsos apenas durante o período de entrada
- Validação de participante antes do reembolso
- Proteção contra reembolsos duplicados
- Garantia de que o estado do contrato é atualizado corretamente

### Aleatoriedade Verificável
- Mecanismo de seleção de vencedor resistente a manipulação
- Uso de fontes de entropia on-chain verificáveis
- Proteção contra ataques de mineradores
- Transparência na seleção do vencedor

### Proteção contra Reentrância
- Uso de `ReentrancyGuard` do OpenZeppelin
- Padrão Checks-Effects-Interactions em todas as funções críticas
- Validações de estado antes de transferências
- Limites de gas configuráveis para evitar ataques

### Controle de Taxas
- Configuração segura do endereço de taxas
- Validação de taxas dentro de limites razoáveis
- Proteção contra configuração maliciosa de taxas
- Transparência na distribuição de fundos

---

## Detalhes Técnicos da Implementação

### Contrato Principal
- **PuppyRaffle.sol**: Contrato central do protocolo
  - Gerencia lista de participantes
  - Processa entradas e reembolsos
  - Executa sorteios com aleatoriedade verificável
  - Distribui prêmios e taxas
  - Implementa NFTs de cachorros (Pug, Shiba Inu, St. Bernard)

### Componentes do OpenZeppelin
- **Ownable.sol**: Controle de acesso baseado em owner
- **ReentrancyGuard.sol**: Proteção contra reentrância
- **ERC721.sol**: Implementação base dos NFTs de cachorros
- **SafeMath.sol**: Operações matemáticas seguras (implícito no Solidity 0.8+)

### Estrutura de Diretórios
- **src/**: Código-fonte do contrato principal
- **test/**: Testes unitários e de integração
- **script/**: Scripts de deploy
- **images/**: Assets visuais para os NFTs
- **lib/**: Dependências externas (forge-std, OpenZeppelin)

**Versão do Solidity:** 0.7.6  
**Framework:** Foundry  
**Padrão de NFT:** ERC721

---

# Configuração do Ambiente

## 1. Git

Necessário para clonar o repositório e gerenciar submódulos.

**Instalação (Linux - Debian/Ubuntu):**
```bash
sudo apt update && sudo apt install git -y
```

**Verificação:**
```bash
git --version
# Deve retornar algo como: git version 2.34.1
```

## 2. Foundry (Forge, Anvil, Cast)

Kit de desenvolvimento profissional para Solidity.

**Instalação:**
```bash
curl -L https://foundry.paradigm.xyz | bash
```

**Carregar no shell:**
```bash
source ~/.bashrc  # Para bash
# OU
source ~/.zshrc   # Para zsh
```

**Instalar Foundry:**
```bash
foundryup
```

**Verificação:**
```bash
forge --version
# Deve retornar algo como: forge 0.10.0 (a12bc3d 2023-09-15T12:30:45.123456Z)
```

---

# Inicialização do Projeto

```bash
git clone https://github.com/Cyfrin/4-puppy-raffle-audit
cd 4-puppy-raffle-audit
make
```

O comando `make` executa sequencialmente:
1. Remoção segura de submódulos existentes
2. Instalação de dependências (forge-std, OpenZeppelin v3.4.0, Base64)
3. Compilação do projeto
4. Execução de testes unitários
5. Análise estática com Slither
6. Análise estática com Aderyn

Este é o fluxo padrão recomendado para validação completa do projeto após o clone.

---

# Comandos Principais

## Testes
```bash
make test
```

Para testes específicos:
```bash
make test ARGS="--match-test testEnterRaffle"
```

## Cobertura de código
```bash
forge coverage
forge coverage --report debug
```

## Formatação de código
```bash
make format
```

## Estrutura do projeto
```bash
make scope
```

Exporta a estrutura para um arquivo:
```bash
make scopefile
```

## Nó local (Anvil)
```bash
make anvil
```

Inicia um nó local com:
- 10 contas pré-carregadas
- Tempo de bloco de 1s
- 1000 ETH em cada conta

---

# Análise de Segurança

### Configurar ambiente
```bash
make setup-security-tools
```

Este comando:
1. Cria um ambiente virtual isolado
2. Instala Slither e Aderyn
3. Configura dependências necessárias

### Executar Slither
```bash
make slither
```

Analisa o projeto com foco em:
- Vulnerabilidades críticas
- Problemas de lógica
- Padrões inseguros
- Precisão de cálculos matemáticos

### Executar Aderyn
```bash
make aderyn
```

Realiza análise mais profunda com foco em:
- Fluxo de controle
- Precisão de cálculos
- Vulnerabilidades específicas de rifas
- Verificação de invariantes

---

# Arquitetura Detalhada

## Contratos (`./src/`)

### Contrato Principal
- `PuppyRaffle.sol`: Protocolo completo de rifa
  - Gerenciamento de participantes
  - Processamento de entradas e reembolsos
  - Execução de sorteios
  - Distribuição de prêmios e taxas
  - Cunhagem de NFTs de cachorros

## Testes (`./test/`)

- `PuppyRaffleTest.t.sol`: Testes completos para:
  - Entrada na rifa com múltiplos participantes
  - Solicitação de reembolso
  - Sorteio de vencedor
  - Distribuição de prêmios e taxas
  - Casos extremos (endereços duplicados, períodos inválidos)

---

# Atores e Permissões

| Atores | Permissões | Responsabilidades |
|--------|------------|-------------------|
| **Owner** | - Alterar endereço de taxas<br>- Configurar parâmetros | - Garantir distribuição justa de taxas<br>- Monitorar integridade do protocolo |
| **Participante** | - Entrar na rifa<br>- Solicitar reembolso | - Verificar período de entrada<br>- Garantir endereços únicos |
| **Sorteador** | - Executar sorteio | - Aguardar término do período de entrada<br>- Garantir condições adequadas |
| **Vencedor** | - Receber NFT<br>- Receber prêmio em ETH | - Verificar autenticidade do NFT<br>- Confirmar recebimento do prêmio |

---

# Limitações Técnicas Conhecidas

### Aleatoriedade Limitada
- A aleatoriedade em blockchain é um desafio conhecido
- **Mitigação**: Uso de múltiplas fontes de entropia e mecanismos verificáveis

### Taxa de Gas Variável
- O custo de gas pode variar com o número de participantes
- **Mitigação**: Testes rigorosos para diferentes tamanhos de lista

### Período de Entrada Fixo
- O período de entrada é configurado no deploy e não pode ser alterado
- **Mitigação**: Configurar período adequado durante o deploy

### Dependência de Owner
- Centralização no owner para configuração de taxas
- **Mitigação**: Documentação clara de políticas de taxas

---

# Escopo Completo da Auditoria

| Categoria | Detalhes |
|-----------|----------|
| **Commit Hash** | 2a47715b30cf11ca82db148704e67652ad679cd8 |
| **Rede Alvo** | Ethereum (mainnet) |
| **NFTs Suportados** | <pre>Pug<br>Shiba Inu<br>St. Bernard</pre> |
| **Contratos em Escopo** | <pre>src/<br>  └── PuppyRaffle.sol</pre> |
| **Versão do Solidity** | 0.7.6 |
| **Testes Incluídos** | <pre>test/<br>  └── PuppyRaffleTest.t.sol</pre> |
| **Ferramentas de Verificação** | Slither, Aderyn, testes de integração |

---

# Fluxo de Auditoria Recomendado

Para uma auditoria completa, siga esta sequência:

1. **Análise Estática Inicial**
   ```bash
   make slither
   make aderyn
   ```

2. **Testes Unitários**
   ```bash
   make test
   ```

3. **Testes de Casos Extremos**
   ```bash
   make test ARGS="--match-test extreme-cases"
   ```

4. **Análise de Cobertura**
   ```bash
   forge coverage --report debug
   ```

5. **Verificação Manual de Casos Críticos**
   - Testar entradas com endereços duplicados
   - Testar reembolsos após o término do período
   - Simular manipulação da aleatoriedade
   - Testar distribuição de prêmios com múltiplos participantes
   - Testar cenários com grande número de participantes

---

# Considerações para Auditores

### Pontos Críticos para Verificação
1. **Aleatoriedade**: Confirme que o mecanismo de seleção de vencedor é resistente a manipulação.
2. **Reentrância**: Verifique que não há vulnerabilidades de reentrância em funções críticas.
3. **Distribuição de Prêmios**: Valide que os fundos são corretamente distribuídos.
4. **Controle de Acesso**: Confirme que apenas o owner pode alterar configurações críticas.

### Testes Específicos Recomendados
- Testar entradas com o máximo possível de endereços
- Testar sorteio imediatamente após o término do período
- Simular ataques de mineradores para manipular resultados
- Testar cenários onde o pool de prêmios é muito pequeno
- Testar interação com contratos que manipulam callbacks

### Relatório de Encontrados
Qualquer vulnerabilidade crítica deve ser documentada com:
1. Descrição clara do problema
2. Caminho de execução que leva à vulnerabilidade
3. Impacto potencial
4. Sugestão de correção
5. Código de teste que reproduz o problema

---

