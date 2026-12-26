# OpenFreebuds no Linux: instalação pronta

Instala o [OpenFreebuds](https://github.com/melianmiko/OpenFreebuds), que controla fones HUAWEI FreeBuds e HONOR Earbuds (bateria, cancelamento de ruído, equalizador, gestos), e configura o início automático.

## Uso

```
git clone https://github.com/Salv4d/openfreebuds-setup
cd openfreebuds-setup
```

1. Conecte o dongle Bluetooth.
2. Rode `./install.sh`, sem sudo.
3. Coloque o fone em modo de pareamento e rode `./parear.sh`.

O pareamento é feito uma vez. Depois disso, o app abre na bandeja a cada login e detecta o fone quando ele se conecta.

Se o nome do fone foi alterado: `./parear.sh "parte do nome"`.

## Requisitos

- Dongle que o Linux reconheça (`bluetoothctl list` deve mostrar um adaptador).
- Fone da [lista de modelos suportados](https://github.com/melianmiko/OpenFreebuds#device-compatibility).
- PipeWire ou PulseAudio com suporte a Bluetooth, para o áudio. Já vem na maioria das distribuições.

Testado no Linux Mint 22.3 com o dongle UGREEN BT5.4 (33fa:0010) e o fone HUAWEI FreeBuds Pro 5. O script também tem instalação de dependências para Fedora e Arch, ainda não testada.

## Outras operações

- Atualizar: `flatpak update --user pw.mmk.OpenFreebuds`
- Remover, incluindo as configurações do app: `./remover.sh`
