# REA para pesquisa do Quest 2 no NixOS

Ambiente declarado em `modules/development.nix`. O pacote inclui REA 6.7.0,
Ghidra 12.1.4, JADX 1.5.6 e o engine `jadx-headless-mcp` 0.7.1. REA usa
Node 24.21.0 e JDK 21 próprios, sem substituir o Java 17 dos outros projetos.

## Usar antes de ativar o sistema

O build das ferramentas está disponível neste checkout:

```sh
/etc/nixos/result-rea-tools/bin/rea --version
/etc/nixos/result-rea-tools/bin/rea doctor --client codex --provider ghidra --skill --json
```

Para reconstruir o pacote usando os inputs existentes de `flake.lock`:

```sh
nix build --impure --file /etc/nixos/tools/rea --out-link /etc/nixos/result-rea-tools
```

O `package-lock.json` fixa o pacote npm e suas dependências. Os arquivos
oficiais de Ghidra e do engine JADX têm hashes verificados pelo Nix.
Scripts de instalação npm não são executados. Dependências opcionais, como
Frida, são omitidas neste ambiente de análise estática.

## Build do NixOS

O sistema foi construído com sucesso, sem ativação:

```sh
nix build path:/etc/nixos#nixosConfigurations.nixos.config.system.build.toplevel \
  --out-link /etc/nixos/result-rea-system
```

O build inclui a configuração atual inteira, inclusive alterações anteriores a
este trabalho. Quando decidir ativá-la:

```sh
sudo nixos-rebuild switch --flake path:/etc/nixos#nixos
```

Depois da ativação, `rea`, `ghidra`, `ghidra-analyzeHeadless`, `jadx` e
`jadx-gui` ficam no PATH do sistema. Os arquivos novos ainda precisam ser
incluídos no Git para usar uma referência Git do flake; `path:/etc/nixos`
também considera os arquivos locais ainda não rastreados.

## Integração com Codex

O setup oficial registrou `rea` em `/home/z30n/.codex/config.toml`, preservando
as demais opções. O backup é
`/home/z30n/.codex/config.toml.rea.backup`. O workflow oficial correspondente
foi instalado em `/home/z30n/.agents/skills/reverse-engineer-anything`.

O comando MCP aponta para o entrypoint imutável no Nix store, cujo shebang
foi ajustado para o Node do pacote. O registro contém os paths de Ghidra,
JDK e do JAR JADX, startup de 30 segundos e timeout por ferramenta de 450
segundos. Os links `result-rea-tools` e `result-rea-system` mantêm essas
dependências disponíveis antes da ativação.

As ferramentas diretas MCP passaram a ficar disponíveis na sessão durante
a investigação seguinte e foram utilizadas na análise do runtime do Quest.
Em novas sessões, reinicie a extensão Codex se o servidor ainda não aparecer.
Ao atualizar o pacote, execute novamente o setup oficial para atualizar os
paths e o workflow.

Os resultados da pesquisa estão em [QUEST2-STEAMOS.md](QUEST2-STEAMOS.md).
O estado do aparelho e a pesquisa atualizados estão na
[revalidação de 30/10/2026](QUEST2-2026-10-30.md).

## Validação em 25/10/2026

| Verificação | Resultado observado |
|---|---|
| Build das ferramentas | Sucesso |
| Build completo do NixOS | Sucesso, sem ativação |
| Diagnóstico REA para Codex, Ghidra e skill | `healthy: true`, sem falhas no escopo |
| Protocolo MCP do registro real | Servidor `rea` 6.7.0, 207 ferramentas |
| Análise de APK pelo MCP | Sucesso |
| `Shell.apk` copiado do Quest | `com.android.shell`, Android 14/API 34, 113 classes e 119 recursos |
| Ghidra com biblioteca ARM64 do Quest | Pseudocódigo de `eglGetDisplay` recuperado |
| Configuração anterior do Codex | Igual ao backup, exceto pela nova seção MCP |

O diagnóstico geral informa que NixOS não pertence às famílias de instalação
automática reconhecidas pelo REA e lista engines opcionais ausentes. Isso é
distinto do diagnóstico do escopo usado acima: os caminhos locais Ghidra/JADX
foram aceitos e ambos os engines executaram os testes. Não foi instalado Hopper.

O Ghidra usa um socket Unix local para sua ponte com REA. O sandbox desta sessão
bloqueou esse socket; a decompilação foi validada após aprovação para executar
a análise fora dele. Não foi necessário desabilitar proteções no headset.

## Artefatos e evidências locais

As cópias e os resultados completos ficam fora do repositório:

```text
/home/z30n/.local/share/rea/quest2/2026-10-25/
  artifacts/Shell.apk
  artifacts/libEGL.so
  evidence/android-package.json
  evidence/native-eglGetDisplay.json
  evidence/mcp-verification.json
  evidence/mcp-android-package.json
  evidence/doctor-final.json
```

As evidências preservam os paths temporários originais da coleta em
`/tmp/rea-validation/artifacts`; as cópias persistentes mantêm os mesmos hashes:

- `Shell.apk`: `a9a90f8d5b8bc2dc23a774ae6ab81efd15dd6d2f0e61323f03d230b494c8055f`.
- `libEGL.so`: `a82ff26b73cf02c58098145ef8c148b45e3b3b29bf67c9d82e7f4ef5dd13eefd`.

Evidência Android:
`ev_8f5c2c0fe159dba916087ac14ffbea6a8e480166c7cb4c66318891c2b22ba1ff`.
Evidência Ghidra:
`ev_b950f01737344a8868b16af33db2024a6cb8ff22fd1766688b0744350a248373`.

Exemplo de análise local sem executar os arquivos:

```sh
/etc/nixos/result-rea-tools/bin/rea inspect-android-package \
  /home/z30n/.local/share/rea/quest2/2026-10-25/artifacts/Shell.apk --json

/etc/nixos/result-rea-tools/bin/rea decompile \
  /home/z30n/.local/share/rea/quest2/2026-10-25/artifacts/libEGL.so \
  eglGetDisplay --provider ghidra --json
```

Os testes comprovam funcionamento dos analisadores neste computador. Não
comprovam viabilidade de substituir o Horizon OS, compatibilidade dos drivers
com SteamOS, obtenção de root ou desbloqueio do bootloader. Nenhum APK foi
executado, e nenhuma partição ou configuração do Quest foi alterada.

Fontes: [REA oficial](https://github.com/morluto/rea),
[Ghidra 12.1.4](https://github.com/NationalSecurityAgency/ghidra/releases/tag/Ghidra_12.1.4_build),
[engine JADX](https://github.com/1013503897/jadx-headless-mcp/releases/tag/v0.7.1),
[MCP no Codex](https://learn.chatgpt.com/docs/extend/mcp).
