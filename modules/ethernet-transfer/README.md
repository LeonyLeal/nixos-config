# Transferir Games para o Windows 11

O compartilhamento `transferencia` dá acesso de leitura a `/home/z30n/Games` pelo usuário Samba `z30n`. A origem tem 224,8 GB (209,3 GiB) em 6.616 arquivos. Use um destino com mais de 225 GB livres e que aceite arquivos acima de 4 GiB, como NTFS.

## Primeira configuração

Após a aplicação da configuração do NixOS, crie a senha Samba no terminal do NixOS. O comando pede a senha interativamente.

```sh
sudo smbpasswd -a z30n
~/ethernet-transfer/status.sh
smbclient //127.0.0.1/transferencia -U z30n -c 'ls'
```

## Pelo roteador

Ligue os dois computadores à mesma rede do roteador. No Explorador de Arquivos do Windows, abra `\\192.168.3.77\transferencia` e informe o usuário `z30n` e a senha Samba. Se o DHCP atribuir outro endereço ao NixOS, consulte `~/ethernet-transfer/status.sh` e use o IPv4 atual da `eno1`.

## Por cabo direto

1. Conecte o cabo Ethernet entre os computadores. No NixOS, execute `~/ethernet-transfer/start-direct.sh` e confirme. A troca de perfil interrompe o acesso ao roteador pela `eno1`.
2. Nas propriedades IPv4 do adaptador Ethernet do Windows, configure `192.168.77.2` com máscara `255.255.255.0` (prefixo `24`). Deixe gateway e DNS em branco.
3. No Explorador de Arquivos, abra `\\192.168.77.1\transferencia` com a mesma credencial Samba.
4. Ao terminar, execute `~/ethernet-transfer/restore-network.sh` e siga a orientação para reconectar o cabo ao roteador. O script recupera o perfil `Conexão cabeada 1` pelo UUID `741b6451-d8f6-3b2f-b493-f5d965dfb323`. Se o Windows usava DHCP, volte o adaptador para IPv4 e DNS automáticos.

## Cópia com retomada

Depois de autenticar pelo Explorador, use o Prompt de Comando do Windows para copiar para o destino. Troque o caminho de destino e use `192.168.3.77` no lugar de `192.168.77.1` quando estiver no roteador.

```bat
robocopy "\\192.168.77.1\transferencia" "D:\Games" /E /Z /MT:8 /R:2 /W:3
```

Repita o comando para retomar uma cópia interrompida. Para conferir pendências, rode o mesmo comando com `/L` e verifique o resumo de arquivos a copiar ou com falha. [Documentação do Robocopy](https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/robocopy)

## Encerrar o compartilhamento

Depois da restauração, `~/ethernet-transfer/cleanup.sh` para o Samba e remove o perfil direto da sessão atual. O Samba e o perfil voltam no próximo boot enquanto o módulo `modules/ethernet-transfer` estiver importado em `configuration.nix`. Para encerrar de forma persistente, retire essa importação e aplique a configuração revisada do NixOS.
