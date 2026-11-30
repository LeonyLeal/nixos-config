# Próximos ajustes CoplandOS

Ordem solicitada em 2026-10-05. O estado de cada etapa está indicado abaixo.

## 1. Telas de carregamento — correção pronta para testar

Somente o loading de boot tem duração mínima de 16 segundos. Login/logout usam
transições de 2,4 segundos e desligamento/reinício usam 3 segundos. Boot e
poweroff usam Plymouth; login e logout usam Quickshell. Início, fim e erro ficam
no log por instância do Quickshell. O login abre o overlay no evento
`hyprland.start`, sem esperar por uma lista de monitores. Login e logout usam caminhos Quickshell separados
para a animação de saída não ser suprimida como duplicata da de entrada. O
initrd antecipa o KMS NVIDIA porque o journal mediu a troca de framebuffer
alguns segundos depois do início do Plymouth. O fundo do GRUB contém o emblema
centralizado sem uma segunda imagem sobreposta.

- Referência escolhida: o Navi novo no episódio 02 de Serial Experiments Lain,
  com a identidade "Copland OS Enterprise". A animação própria usa essa ideia
  e os SVGs deste tema, sem extrair quadros do episódio.
- Referência visual:
  https://tenor.com/view/lain-serial-experiments-lain-navi-navios-lainos-gif-17321978577413245064
- O texto de status do Plymouth é ASCII para evitar caracteres quebrados. A
  linha permanece estável por pelo menos 1,2 segundo; eventos rápidos são
  agrupados, enquanto o journal mantém o histórico completo.
- Erros e avisos continuam destacados. Consulte `journalctl -b`,
  `journalctl -b -1` e `journalctl -b -1 -p err`; para exportar,
  `journalctl -b -1 --no-pager > ~/boot-anterior.log`.
- O status não inventa resultados de conclusão nem serializa serviços. O menu
  de recuperação do GRUB e a saída detalhada do Plymouth continuam disponíveis.
- O wallpaper agora é limitado a 30 FPS e a buffers menores. O Hyprland para o
  serviço global quando qualquer monitor tem uma janela fullscreen e o retoma
  quando nenhuma resta; ao retomar, o vídeo começa do início.
- A configuração está coberta por testes; falta instalar a próxima geração e
  conferir o boot, os dois monitores, login, logout e desligamento no computador
  real.

## 2. Janelas, Dock e áreas de trabalho — depois dos loadings

- Permitir minimizar e restaurar aplicativos; verificar o suporte da versão
  instalada do Hyprland e a integração com o Dock do DMS.
- Em cada monitor, mostrar no Dock somente os aplicativos com janelas nesse
  monitor. Definir posteriormente como tratar os favoritos fixados.
- Confirmar a intenção do clique em aplicativo de outra área: interpretação
  provisória é ir à área onde a janela já está e focá-la, sem movê-la.
- Reservar as áreas 1–5 ao primeiro monitor (TCL, atualmente DP-2) e 6–10 ao
  segundo (AOC, atualmente DP-3), usando identificação estável dos monitores.
- Definir o comportamento quando apenas um monitor estiver conectado.

Nenhuma mudança de janelas, Dock ou distribuição de áreas faz parte da etapa atual.

## Ideia futura

- Criar uma skill local sobre este NixOS, reunindo a estrutura dos módulos, os
  comandos e verificações usados aqui e os cuidados práticos para futuras
  alterações. Não faz parte da implementação atual.
