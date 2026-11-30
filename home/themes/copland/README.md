# CoplandOS

Tema CoplandOS com paleta Kanagawa extraída de `allacritty.toml` e
`Waybar.style.css`, adaptada para os programas
já usados neste sistema: Kitty, DMS, GTK 3/4, Hyprland, Starship e Zsh.
Mantém os aplicativos, fontes e dependências existentes; usa o Quickshell que
já acompanha o DMS e `mpvpaper` já configurado para o wallpaper animado.

`palette.nix` centraliza as cores. A paleta ANSI, as cores indexadas 16/17,
a seleção azul e a opacidade de 85% vêm do TOML. O painel transparente,
os módulos com fundo escuro a 75% e os cantos de 12 px vêm do CSS.
A variável `@background`, ausente no CSS original, corresponde aqui à base
`#1F1F28`; os textos de uso geral permanecem creme para preservar a leitura.
As cores de destaque são azul e lilás, com vermelho reservado a erros.

As fontes Inter e JetBrainsMono Nerd Font, os ícones Papirus, o cursor Bibata
e o wallpaper Lain existente são preservados. O Kitty usa o efeito CRT do
preset anterior, com tint neutro: o fundo azul-escuro, os textos creme e os
destaques da paleta continuam definidos em `palette.nix`. O pipeline
`copland-crt` usa o shader já fornecido pelo Kitty, sem novos pacotes.
O Qt continua usando
o estilo Adwaita escuro já instalado: não recebe a paleta GTK completa.
Atalhos, histórico e comportamento de inicialização do Alacritty não são
importados, pois esta adaptação trata apenas da aparência.

O DMS aplica o preset ao iniciar, preservando os widgets e as preferências
que não fazem parte do tema. O DankGreeter mantém a tela de autenticação e o
wallpaper configurados. No evento `hyprland.start`, o overlay de login abre o
Quickshell sem esperar pela lista de monitores; cada tela recebe uma janela assim
que fica disponível. Login e logout usam uma transição de 2,4 segundos, com
entrada imediata e uma troca de status. A animação começa quando a primeira
janela aparece; se nenhuma tela aparecer em 7 segundos, o Quickshell registra o
erro e encerra. Login e logout usam configurações separadas. No logout, a sessão
termina ao fim da animação ou após 8 segundos caso o Quickshell trave. O loading
de boot continua com o mínimo de 16 segundos; desligamento/reinício usam uma
transição de 3 segundos em `modules/boot/copland`. HDR e GRUB continuam
independentes dessas animações.

Os registros de início/fim e falhas do overlay ficam nos logs por instância do
Quickshell em `$XDG_RUNTIME_DIR/quickshell/by-id/<id>/log.qslog`. Para localizar
uma falha:

```sh
grep -a "Copland transition" "$XDG_RUNTIME_DIR"/quickshell/by-id/*/log.qslog
journalctl -b -p err
```

## Aplicar

```sh
sudo nixos-rebuild switch --flake path:/etc/nixos#nixos
systemctl --user restart dms.service
hyprctl reload
```

Reabra Kitty e aplicativos GTK para carregar o visual novo. O prefixo `path:`
inclui os arquivos novos mesmo antes de adicioná-los ao Git. O rebuild também
aplica outras mudanças pendentes na configuração do sistema.

## Wallpaper animado

`copland-wallpaper.service` inicia com a sessão gráfica e reproduz, em todos
os monitores, o vídeo do item [Lain Navi Copland OS](https://steamcommunity.com/sharedfiles/filedetails/?id=2737408638).
O vídeo fica na biblioteca Steam padrão, em
`~/.local/share/Steam/steamapps/workshop/content/431960/2737408638/`.
O nome do arquivo está configurado em `wallpaper.nix`; o vídeo não é copiado
para o repositório nem baixado durante o build Nix.

A reprodução é contínua, sem áudio e limitada a 30 FPS. O cache do demuxer tem
limites de 64 MiB e 16 MiB para a leitura reversa; isso reduz o uso de RAM do
vídeo em alta resolução. O serviço encerra com a sessão, para quando mpvpaper
oculta o fundo e reinicia em caso de falha. Se o vídeo não estiver disponível
ao iniciar o serviço, o mesmo player mostra a imagem estática Lain. Após baixar
novamente o vídeo, reinicie o serviço para usá-lo.

Quando qualquer janela de qualquer monitor entra em fullscreen, o Hyprland
manda parar o único serviço do wallpaper; isso libera a memória usada pelo
player. Quando a última janela fullscreen fecha ou sai desse modo, o serviço
volta e o vídeo reinicia do começo.

O DMS deixa de desenhar o fundo do desktop, mantendo painel, notificações,
login e bloqueio. As preferências de outros componentes por monitor são
preservadas. O seletor de wallpaper do DMS continua servindo ao fundo estático;
ele não troca o vídeo configurado em `wallpaper.nix`.

```sh
systemctl --user status copland-wallpaper.service
systemctl --user restart copland-wallpaper.service
```

Ao voltar ao tema Lain e reiniciar o DMS, seu wallpaper integrado é restaurado
e o serviço animado é removido. Não habilite os serviços temporários de teste.

## Voltar ao tema anterior

Em `home.nix`, troque `./home/themes/copland` por `./home/themes/lain` e repita
os comandos acima. Importe apenas um dos temas por vez. Os arquivos do tema
Lain original permanecem intactos. Os backups de preferências mantêm o sufixo
histórico `.pre-lain`, usado pelo aplicador compartilhado.

## Verificar

```sh
python3 -B -m unittest discover -s tests -v
nix flake check path:/etc/nixos --no-update-lock-file
```
