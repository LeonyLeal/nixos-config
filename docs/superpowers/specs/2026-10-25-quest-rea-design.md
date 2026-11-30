# Ambiente REA para pesquisa do Quest 2

## Intenção e escopo autorizado

O usuário escolheu preparar REA, Ghidra e JADX para pesquisar compatibilidade
entre o Quest 2 e componentes do Steam Frame. O ambiente deve funcionar no
NixOS, sem tentar root, desbloquear o bootloader ou escrever no headset.

## Abordagem

Usar uma ferramenta Nix independente em `tools/rea`, aproveitando as revisões
já fixadas em `flake.lock`. Empacotar REA 6.7.0 do npm com lockfile e engines
fixados, Ghidra 12.1.4 oficial, JDK 21, JADX e o JAR headless 0.7.1 exigido
pelo REA. Verificar os downloads com hashes. O executável REA deve definir
Java e os caminhos dos engines somente no próprio processo.

O usuário escolheu disponibilizar a ferramenta declarativamente no NixOS, em
`modules/development.nix`, e preparar o rebuild sem ativá-lo. Manter o Java 17
e o Node usados por outros projetos. Integrar o servidor MCP ao Codex
preservando suas configurações e backup.

Alternativas consideradas: instalar no perfil de usuário foi recusado; usar
somente `nix shell` foi oferecido, e o usuário preferiu a configuração do sistema.
Usar apenas `npx` dependeria do PATH e de downloads em lançamentos futuros.
O pacote Nix permite um comando estável e dependências explícitas.

## Validação

Executar o diagnóstico do REA, uma análise estática de APK de teste, uma
consulta nativa com Ghidra e o handshake/listagem de ferramentas MCP. Registrar
versões e resultados. Não executar o APK nem qualquer binário do Quest.

## Limites

Preparar as ferramentas não comprova viabilidade do port nem remove as
restrições de boot do Quest 2. Funcionalidades opcionais de análise dinâmica
ficam fora deste ambiente inicial.
