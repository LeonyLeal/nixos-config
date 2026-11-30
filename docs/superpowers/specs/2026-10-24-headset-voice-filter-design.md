# Filtro de voz do headset

## Objetivo

Melhorar o microfone frontal do Fuxi-H3 para jogos e chamadas, reduzindo
ventilador/chiado e o áudio do headset que volta à captura.

## Abordagens

- Filtro global no PipeWire: aproveita o WebRTC já instalado, atende vários
  aplicativos e usa a saída do headset como referência para cancelar eco.
  Foi a opção escolhida pelo usuário.
- Filtros de cada aplicativo: permitem ajustes locais, mas exigem repetir a
  configuração e não atendem igualmente todos os jogos.

## Configuração proposta

- Criar a entrada virtual `Voz filtrada` com cancelamento de eco WebRTC e
  redução de ruído RNNoise, ambos executados pelo PipeWire.
- Capturar apenas o microfone analógico frontal; acompanhar a saída analógica
  do headset como referência de eco, sem misturá-la à voz transmitida.
- Usar apenas o RNNoise para reduzir ruído e desativar seu gate de voz, após o
  usuário relatar cortes com o primeiro filtro. O WebRTC mantém cancelamento
  de eco e filtro de graves, com sua supressão de ruído e ganho automático
  desativados. Corrigir a saturação na entrada física antes de processá-la.
- Usar o modo de monitor da saída para preservar a reprodução atual do headset.
  Não criar conexão de retorno do microfone para os fones.
- Selecionar `Voz filtrada` como entrada padrão. Aplicativos que fixaram a entrada
  antiga podem precisar selecionar a nova entrada manualmente.
- Primeiro ativar e conferir na sessão atual; guardar a configuração no NixOS
  para persistência. Instalar apenas a unidade gerada pelo Home Manager evita
  reconstruir e aplicar outras mudanças já presentes no repositório.

## Limites e validação

Não há reconhecimento de identidade vocal. Outras vozes podem continuar
audíveis; vento forte diretamente na cápsula ou áudio saturado podem deixar
resíduos. Nenhuma gravação será criada para testar o filtro.

Validar que o módulo carrega, que a referência vem da saída correta, que a
entrada vem do microfone físico e que não há conexão de monitoramento da voz
para o headset. A qualidade será confirmada pelo usuário em uma chamada/teste
de microfone. É possível voltar à entrada física e encerrar o filtro.

## Evidência da sessão

O primeiro teste tinha aproximadamente 21% de amostras no limite na entrada
física. Depois de reduzir a captura analógica para +10 dB e o boost para 0 dB,
a medição seguinte não apresentou clipping. Não se pode inferir a qualidade
da fala apenas pelos níveis; ela continua dependendo do teste do usuário.
