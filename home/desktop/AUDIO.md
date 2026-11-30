# Microfone do Fuxi-H3

O processamento atual usa **EasyEffects 8.2.9**, declarado em `easyeffects.nix`.
O preset de entrada **Fuxi-H3** aplica cancelamento de eco, DeepFilterNet e
limitador em -3 dB. O preset não aplica gate nem ganho automático. A redução
de ruído começa em 40 dB para preservar a fala, com +3 dB de ganho digital
depois da limpeza e antes do limitador.

O serviço `easyeffects` inicia com a sessão gráfica. Ele acompanha o microfone
e a saída padrão do PipeWire. Com o dongle USB conectado, selecione o
Fuxi-H3 como entrada e saída na configuração de som. A saída é usada como
referência pelo cancelador de eco.
O processamento de saída, a mistura de áudio do desktop no microfone e o
monitoramento da própria voz ficam desligados.

No Discord e no Google Meet, selecione **Easy Effects Source**. O EasyEffects
também tenta redirecionar automaticamente as entradas dos aplicativos.
Mantenha o dispositivo físico como padrão do sistema; não selecione os
dispositivos virtuais do EasyEffects como padrão global.

Durante a comparação, desligue ganho automático e filtros de ruído extras no
aplicativo. O programa pode ser aberto pelo menu **Easy Effects** ou com:

```sh
easyeffects
```

O preset fica na aba de entrada. Os controles podem ser ajustados pela
interface; salve um preset com outro nome para manter uma variante pessoal.
O preset Fuxi-H3 declarado no Nix é a configuração inicial gerenciada.

O ganho físico da captura foi reduzido para +10 dB e o Mic Boost para 0 dB
durante o diagnóstico. Esses valores da placa são independentes do preset.
Evite compensar voz baixa colocando todos os ganhos no máximo. Vento direto
na cápsula e vazamento pelo cabo/conector podem exigir reposicionar o
microfone ou comparar a conexão USB original do headset.

Para inspecionar o processamento:

```sh
systemctl --user status easyeffects
journalctl --user -u easyeffects
easyeffects --last-loaded-presets
wpctl status
```

A ativação inicial instalou somente o aplicativo no perfil de usuário, o
preset e a unidade gerada pelo Home Manager; não aplicou outras mudanças do
NixOS. A raiz de GC em `~/.local/state/nix/gcroots/easyeffects` protege a
unidade instalada antes da próxima ativação completa do Home Manager.

O filtro experimental anterior `voice-filter` foi desativado e retirado dos
imports porque o usuário relatou cortes e distorção. Não o execute junto com
o EasyEffects.

Para interromper o processamento, primeiro selecione o microfone físico no
aplicativo e depois execute:

```sh
systemctl --user disable --now easyeffects
```
