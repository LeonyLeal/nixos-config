# Aplicativos por monitor

O DMS 1.6.2 recebe um patch local em `modules/desktop/dms-launch-monitor.patch`.
O menu, o launcher e os docks passam a tela de origem ao processo por
`DMS_LAUNCH_MONITOR`, preservando argumentos, prefixos de lançamento, ambiente,
ações de desktop e GPU dedicada. O callback em
`home/hyprland/monitor-routing.lua` posiciona a nova janela na área ativa dessa
tela. Mover o mouse durante o carregamento não altera a tela registrada.

Jogos identificados por `steam_app_<id>`, `SteamAppId` ou `SteamGameId` usam
o monitor atual da janela principal da Steam, inclusive depois de movê-la.
A lista de amigos não determina o destino. Sem a janela principal da Steam,
o compositor mantém a posição normal do jogo. O ajuste só atua na abertura;
depois disso, mover uma janela manualmente continua funcionando.

`desktop-shell` ativa `dockIsolateDisplays` antes de iniciar o DMS. Cada dock
mostra as janelas do próprio monitor; favoritos continuam como atalhos em ambos.
As demais preferências são preservadas e a primeira alteração salva
`settings.json.pre-desktop` como backup.

Aplicativos que reutilizam um processo já aberto podem receber o comando de
abertura por IPC, sem herdar o ambiente do novo lançamento. Esse caso depende
do aplicativo e do seu suporte à ativação Wayland; o patch não move uma janela
já existente de um monitor para outro. Jogos que recriam a janela ou impõem
seu próprio monitor precisam de conferência individual.

Para instalar a configuração, incluindo arquivos novos ainda não adicionados
ao Git:

```sh
sudo nixos-rebuild switch --flake path:/etc/nixos#nixos
systemctl --user restart dms.service
hyprctl reload
hyprctl configerrors
```

O rebuild aplica também quaisquer outras alterações pendentes na configuração.

Confira abrindo um aplicativo pelo menu de cada tela e movendo o mouse para
a outra tela antes de ele aparecer. Depois, abra um jogo com a Steam no DP-2,
feche o jogo, mova a Steam ao DP-3 e repita. Confira os indicadores do dock
com duas janelas em uma tela e outra na segunda; os favoritos permanecem
disponíveis nas duas.

Verificações automatizadas:

```sh
nix build --no-link path:/etc/nixos#checks.x86_64-linux.desktop \
  path:/etc/nixos#checks.x86_64-linux.dms-preset \
  path:/etc/nixos#checks.x86_64-linux.dms-launch
```

O patch deve ser revisado ao atualizar o DMS. Ele falha no build se os trechos
de origem deixarem de corresponder à versão fixada.
