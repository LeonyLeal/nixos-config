# Quest 2 e SteamOS do Steam Frame: investigação de 25/10/2026

> Histórico: o Quest foi atualizado desde esta coleta. Consulte a
> [revalidação de 30/10/2026](QUEST2-2026-10-30.md) para o firmware atual,
> as imagens originais verificadas e a análise da correção GhostLock.

## Resultado

As ferramentas diretas do MCP REA passaram a funcionar nesta sessão e foram
usadas para copiar e analisar componentes do Quest 2. Não encontrei um caminho
documentado e validado para inicializar o port nativo no firmware deste aparelho.
Isso é uma conclusão sobre os projetos e arquivos examinados, não uma prova
de impossibilidade de um port futuro ou de inexistência de outra técnica de root.

Além da restrição de boot/root, identifiquei suposições dos scripts do port que
precisam ser revistas para este firmware: seleção de slot, montagem do APEX
Meta XR e localização do serviço de rastreamento.

## Perguntas e evidências

| Pergunta | Estado | Evidência |
|---|---|---|
| REA consegue analisar o runtime real? | Respondida: sim | APK obtido por MCP, JADX e funções decompiladas |
| O bootloader está desbloqueado? | Respondida: não | Propriedades de boot consultadas pelo ADB |
| A técnica Fugu documenta suporte a este build? | Respondida dentro do repositório: não | 43 definições Quest 2, nenhuma para o build atual; README informa correção no nível de patch declarado pelo aparelho |
| `kexec` elimina a necessidade de root? | Respondida: não nesta implementação | Roadmap do port e README do módulo |
| Os scripts reutilizam corretamente o firmware atual? | Parcial: há diferenças concretas | Slot `_b`, APEX empacotado em `/odm` e ausência do caminho antigo de rastreamento |
| O port inicia e os periféricos funcionam neste Quest? | Não testada | Nenhum boot, módulo de kernel ou exploit foi executado |

## Identidade observada do aparelho

- Modelo: Quest 2, codinome `hollywood`, ABI `arm64-v8a`.
- Firmware incremental: `52242990035800150`; Android 14, API 34.
- Patch de segurança declarado: `2026-06-04`.
- Kernel: `4.19.325-cip128-st12-g143e84087e21`.
- Slot ativo declarado: `_b`.
- Verified Boot: `green`; `flash.locked=1`; `vbmeta.device_state=locked`.
- Sessão ADB: `uid=2000(shell)`; SELinux `Enforcing`.

O valor de `/proc/sys/kernel/modules_disabled` não pôde ser lido. A listagem
de alguns diretórios também sofreu restrições. Esses resultados não foram
interpretados como ausência dos recursos. Nomes e permissões de nós gráficos
não comprovam acesso autorizado por SELinux nem funcionamento da GPU fora do
Android.

## Barreiras de inicialização

O [port quest2-steamos](https://github.com/URFAVF3MBOY/quest2-steamos/tree/e3b3b8b0289f9a5248084bcfc93e642eb334b93c)
exige bootloader desbloqueado. Sua alternativa via `kexec` permanece no
[roadmap](https://github.com/URFAVF3MBOY/quest2-steamos/blob/e3b3b8b0289f9a5248084bcfc93e642eb334b93c/docs/ROADMAP.md):
ela precisa de root e adaptação do módulo ao kernel do Quest 2. O
[fork citado de quest-kexec](https://github.com/machachu56/quest-kexec-q2/blob/e61edbd7fbdf6dc4976a979c61cc545e04738422/README.md)
ainda declara validação somente no Quest Pro.

O [FuguQuest examinado](https://github.com/Henry1887/fuguquest/tree/2324ce262e674504ad41ec82abcda3bf09dd01e6)
informa que sua falha foi corrigida no patch `2026-06-04`. O aparelho declara
esse nível. As 43 definições `targets/q2_*.json` da revisão examinada não
incluem `52242990035800150`; a última pelo nome é `52242990024200150`.
Não executei a técnica e não confirmei o código do patch no kernel: a
comparação é entre a identidade declarada e o suporte documentado.

## Diferenças concretas nos scripts do port

Os arquivos foram lidos, nunca executados. Referência:
[`q2islandmount.py`](https://github.com/URFAVF3MBOY/quest2-steamos/blob/e3b3b8b0289f9a5248084bcfc93e642eb334b93c/image/src/island/q2islandmount.py)
e [`q2island-inner.sh`](https://github.com/URFAVF3MBOY/quest2-steamos/blob/e3b3b8b0289f9a5248084bcfc93e642eb334b93c/image/src/island/q2island-inner.sh).

1. **Slot:** o montador seleciona `system_a`, `system_ext_a`, `vendor_a` e
   `product_a`; o script interno também usa esses nomes fixos. Nosso aparelho
   declara `_b`. É preciso identificar as partições e seus conteúdos corretos;
   o slot ativo sozinho não revela o conteúdo preservado no slot inativo.
2. **APEX:** o inventário do Quest informa `com.meta.xr` ativo e de fábrica,
   proveniente de `/odm/apex/com.meta.xr.apex`. O script inspecionado enumera
   APEX de `/system/apex` e `/vendor/apex`, monta somente diretórios e pula
   arquivos empacotados. Esse trecho não fornece a montagem do APEX observado.
3. **Rastreamento:** o script tenta iniciar `/system/bin/trackingservice`.
   A consulta desse caminho no aparelho retornou arquivo inexistente. Também
   não existem `/apex/com.meta.xr/bin` e seu caminho `trackingservice` testado.
   Isso não demonstra ausência de rastreamento no firmware: a implementação
   atual pode usar outros nomes, caminhos ou componentes.

São pontos de adaptação e validação, não um patch pronto nem um teste de que
o sistema inteiro falharia. Não auditei todos os caminhos alternativos do port.
Sua documentação também descreve integração de SyncBoss para firmware v59;
equivalência com o kernel e firmware atuais permanece sem demonstração.

## Runtime VR analisado com REA

Foi copiado, somente por leitura:
`/apex/com.meta.xr/priv-app/VrDriver/VrDriver.apk` (37.390.316 bytes).

JADX identificou `com.oculus.systemdriver`, versão `207.0.0.299.429`, código
`1076821669`, 723 classes e 133 recursos. O APK declara permissões específicas
da Meta para rastreamento, câmera e serviços XR; declarações não comprovam sua
concessão ou seu uso em execução. Sua assinatura não foi verificada.

Na classe `com.oculus.systemdriver.DriverLoader`, a sobrecarga sem argumentos
de `loadXrRuntime` encaminha a uma sobrecarga que usa `System.loadLibrary` e
APIs Android `StrictMode`. É um carregador integrado ao ambiente Android;
esse método não demonstra um runtime Linux independente. Os valores de todos
os campos constantes e a cadeia nativa completa não foram reconstruídos.

O inventário ZIP local encontrou 48 entradas de bibliotecas nativas, incluindo
versões ARM64 e ARM de `libvrapiimpl.so` e `libopenxr_forwardloader.so`, e uma
`libvrruntimeservice.so` ARM64. Esse inventário foi produzido com `zipfile`,
separadamente das evidências REA; as bibliotecas não foram executadas.

## Loader OpenXR analisado com Ghidra

Foi copiado `/system_ext/lib64/libopenxr_loader.so` (285.528 bytes), identificado
pelo REA como ELF ARM64. A decompilação de `xrCreateInstance` mostra delegação
para `RuntimeInterface::LoadRuntime` e `LoaderInstance::CreateInstance`.
Esse loader ainda precisa de um runtime; sua existência não fornece por si só
drivers, rastreamento ou compositor compatíveis com SteamOS.

Uma leitura local de `DT_NEEDED` com `readelf` identificou `libandroid.so`,
`libEGL.so`, `liblog.so`, `libnativewindow.so`, `libvulkan.so`, `libc++.so`,
`libc.so`, `libm.so` e `libdl.so`. Isso reforça a necessidade de tratar a ABI
Android e seus serviços, mesmo sendo código ARM64.

Ghidra concluiu a análise automática, mas emitiu diagnósticos sobre metadados
de exceção e referências externas. O pseudocódigo é uma observação estática,
não o código-fonte original. Uma consulta pelo nome `xrInitializeLoaderKHR`
não encontrou uma função; isso não estabelece ausência da extensão.

A análise anterior ampliada de `eglGetDisplay` em `libEGL.so` também mostrou
chamada para `android::egl_init_drivers` e uma chamada indireta não resolvida.
Não foi interpretada como validação dos drivers ou da renderização em SteamOS.

## Evidências e reprodução

Diretório persistente, fora do repositório de configuração:

```text
/home/z30n/.local/share/rea/quest2/2026-10-25/port-research/
  runtime-artifacts/VrDriver.apk
  runtime-artifacts/libopenxr_loader.so
  rea-evidence-bundle.json
  eglGetDisplay-dossier.json
  rea-device-identity.json
  source-manifest.json
  device-readonly.txt
  apex-info-list.xml
```

Os paths temporários originais aparecem nas evidências como
`/tmp/quest2-port-research/...`; as cópias persistentes mantêm os mesmos hashes.

| Arquivo | SHA-256 |
|---|---|
| `VrDriver.apk` | `1969c7f2581c32b420cc92b519b52b3910429c9ce35d87117f9aad1dd0764f7c` |
| `libopenxr_loader.so` | `eaa6ee8d9a1b27833d76df6b3acfe0305d74b3c293511172c37ee2737275e343` |

Referências principais do REA, preservadas no bundle:

- APK, observação completa: `ev_58f5b0021ab9575cbc2fcc39fcda78a105b2b781161f806e594acf3969a83124`.
- `DriverLoader.loadXrRuntime(String)`: `ev_b296fddd03bfd30a1c92fc38c1567b3229f6ef20e88c8bf0fdcb4c9e79609b2d`.
- `xrCreateInstance`: `ev_7b23e1787181aba95eb223d583e49b909e6b925a68721142b7ebf27443b66b49`.
- Dossiê EGL, coletado pela CLI: `ev_96389d17ebe63379d582c3e3b68992808209aecbf62be366852eaf974a7136d9`.

Referências fixadas: commit do port `e3b3b8b0289f9a5248084bcfc93e642eb334b93c`,
árvore Git do FuguQuest `2324ce262e674504ad41ec82abcda3bf09dd01e6` e árvore
Git do kexec `e61edbd7fbdf6dc4976a979c61cc545e04738422`. `source-manifest.json` registra os
hashes dos arquivos consultados. A referência `tracking-kit/README.txt` citada
na documentação do port não existia nessa revisão; foram lidos os scripts reais.

## Próximo bloqueio e trabalho necessário

Uma instalação nativa depende primeiro de um método de inicialização
compatível com este firmware: bootloader desbloqueado ou root mais um kexec
adaptado. Depois, seria necessário selecionar corretamente partições e APEX,
integrar o rastreamento atual e validar GPU, display, controles, áudio e retorno
ao Horizon OS. Nenhuma dessas etapas foi demonstrada por esta coleta estática.

A pesquisa produz insumos para adaptação; ainda não produz uma imagem
instalável para este aparelho. Nenhuma partição foi montada ou escrita,
nenhum APK/biblioteca copiado foi executado e nenhum exploit foi tentado.
