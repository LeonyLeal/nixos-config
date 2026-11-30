# Tela de carregamento Copland OS Enterprise

Splash Plymouth de boot e desligamento/reinício. O desenho vetorial próprio
recria o emblema do Navi: esfera luminosa, ondulações, emblema azul e movimento
circular, com scanlines discretas. A referência visual é a animação vinculada
em `home/themes/copland/PENDENCIAS.md`; não é um vídeo extraído do episódio.

O tema é incluído por `modules/boot.nix`. Não depende do Steam, do wallpaper
animado, da sessão gráfica ou de acesso à rede. SVGs são convertidos para PNG
durante o build, e a animação é executada pelo Plymouth. O loading de boot
permanece visível por pelo menos 16 segundos; se o carregamento real durar mais,
não há uma espera extra depois dele. A animação de desligamento e reinício
termina em 3 segundos, sem espera artificial além desse tempo. O GRUB e seu menu
de gerações continuam disponíveis.

O GRUB mostra uma arte estática Copland durante a seleção da geração; nesse
estágio o kernel e o Plymouth ainda não estão carregados para executar uma
animação. O emblema faz parte do fundo centralizado, sem uma segunda imagem
posicionada por cima. O menu permanece ativo, incluindo a geração atual,
gerações anteriores e opções de recuperação.

O journal desta máquina mediu `simpledrm` em 1,05 s, Plymouth em 1,12 s,
carregamento NVIDIA em 4,60 s e framebuffer NVIDIA entre 6,47–6,57 s. Essa
troca coincidia com a tela preta vista antes do splash; por isso o initrd agora
carrega `nvidia`, `nvidia_modeset` e `nvidia_drm` quando o driver NVIDIA está
habilitado, antecipando o KMS sem pedir esses módulos à VM de teste. A
próxima inicialização real ainda precisa confirmar que a passagem fica contínua;
a VM não representa esta GPU.

## Status e diagnóstico

Uma única linha abaixo da animação recebe cada novo status, substituindo a
anterior. No sistema principal, `copland-boot-status.service` acompanha o
journal: mostra os eventos do gerenciador systemd e avisos/erros dos demais
componentes, omitindo mensagens informativas comuns de aplicativos. O texto
é limitado a uma linha de 160 caracteres; erros recebem `[ERRO]` em vermelho
e avisos recebem `[AVISO]` em âmbar. Nenhum resultado de sucesso é inventado.

No initrd, antes desse serviço existir, o tema aceita as mensagens nativas
encaminhadas pelo Plymouth. Nem todo evento do kernel/initrd vira status no
splash. Serviços iniciam em paralelo; mudanças rápidas são agrupadas e a linha
visível só é atualizada a cada 1,2 segundo. Isso não bloqueia o boot nem atrasa
os logs. Prompts de senha ou perguntas têm prioridade sobre o status. O texto
mostrado é normalizado para ASCII para evitar caracteres corrompidos no
renderer do Plymouth. **Esc** alterna para a saída detalhada do Plymouth.

`copland-shutdown-status.service` acompanha as mensagens enquanto o journal
estiver disponível durante o desligamento. O journal persistente em
`/var/log/journal` continua sendo o histórico completo dos eventos recebidos,
sem o corte de texto aplicado à tela. Os limites existentes são 1 GiB e um mês;
o limite de espaço pode remover registros antes disso. Uma falha anterior à
gravação em disco ou uma perda abrupta de energia pode impedir a persistência
dos últimos eventos.

Os parâmetros `rd.systemd.show_status=false` e `systemd.show_status=false`
escondem as linhas cruas de status do systemd nos consoles do initrd e do sistema
principal. O serviço de status do Copland, o journal e os prompts do Plymouth
continuam ativos; **Esc** continua alternando para a saída detalhada do Plymouth.

```sh
journalctl -b                           # boot atual
journalctl -b -1                        # boot anterior
journalctl -b -1 -p err                 # erros do boot anterior
journalctl -b -1 --no-pager > ~/boot-anterior.log
```

## Aplicar

Prepare a próxima inicialização sem iniciar o Plymouth sobre a sessão atual:

```sh
sudo nixos-rebuild boot --flake path:/etc/nixos#nixos
```

Reinicie quando for conveniente. O rebuild inclui as outras mudanças já
presentes nesta configuração. O carregamento gráfico na placa NVIDIA real
precisa ser conferido após reiniciar; a VM valida o tema e os serviços, mas
não reproduz essa GPU ou a distribuição física dos dois monitores.

Para desativar o splash em uma inicialização, edite a entrada no GRUB e
acrescente `plymouth.enable=0`, removendo `quiet` se quiser ver mais mensagens.
Para remover a funcionalidade da configuração, retire `./boot/copland` dos
imports de `modules/boot.nix` e faça o rebuild. As gerações anteriores também
permanecem disponíveis pelo GRUB.

## Verificação

```sh
python3 -B -m unittest discover -s tests -v
nix flake check path:/etc/nixos --no-update-lock-file
```

O check `plymouth-script` usa o parser do Plymouth instalado. O check
`copland-boot` inicia uma VM com o tema, verifica o serviço de status, captura
as telas e confirma que o observador termina quando o splash é encerrado.
O atraso para capturar as telas existe somente nessa VM de teste.

Login/logout, Dock, minimização e regras de áreas de trabalho não fazem parte
desta implementação.
