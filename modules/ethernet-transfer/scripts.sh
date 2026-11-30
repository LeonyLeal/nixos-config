set -euo pipefail

confirm() {
    local answer
    if [[ ! -t 0 ]]; then
        printf 'Abra o script em um terminal para confirmar.\n' >&2
        return 1
    fi
    read -r -p "$1 Digite sim para continuar: " answer && [[ $answer == sim ]]
}

active_uuid() {
    nmcli -t -f UUID,DEVICE connection show --active |
        awk -F: -v device="$interface" '$2 == device { print $1 }'
}

connection_address() {
    ip -o -4 addr show dev "$interface" scope global | awk '{ print $4 }'
}

ethernet_speed() {
    local speed duplex
    if [[ $(cat "/sys/class/net/$interface/carrier" 2>/dev/null) != 1 ]]; then
        printf 'Link Ethernet sem sinal.\n'
    elif speed=$(cat "/sys/class/net/$interface/speed" 2>/dev/null) &&
        duplex=$(cat "/sys/class/net/$interface/duplex" 2>/dev/null); then
        printf 'Link Ethernet a %s Mb/s, duplex %s.\n' "$speed" "$duplex"
        if [[ $speed != 1000 || $duplex != full ]]; then
            printf 'Valor esperado para este link: 1000 Mb/s em full duplex.\n'
        fi
    else
        printf 'Link Ethernet detectado. Velocidade indisponível.\n'
    fi
}

case ${0##*/} in
    status.sh)
        printf 'Interface Ethernet: %s\n' "$interface"
        ip -br -4 addr show dev "$interface"
        ethernet_speed
        nmcli -f GENERAL.CONNECTION,GENERAL.CON-UUID device show "$interface"
        printf 'Samba: '
        systemctl is-active samba-smbd.service || true
        printf '\nEscuta TCP 445\n'
        ss -lnt '( sport = :445 )'
        printf '\nCompartilhamentos configurados\n'
        testparm -s 2>/dev/null | sed -n '/^\[global\]$/d; /^\[/p'
        ;;
    start-direct.sh)
        nmcli -g connection.id connection show uuid "$direct_uuid" >/dev/null
        if ! confirm 'Ativar o perfil direto pode interromper a conexão atual.'; then
            exit 0
        fi
        sudo nmcli --wait 30 connection up uuid "$direct_uuid" ifname "$interface"
        addresses=$(connection_address)
        if ! grep -Fxq "$direct_address" <<< "$addresses"; then
            printf 'IPv4 esperado %s ausente. Para voltar ao roteador, use restore-network.sh.\n' "$direct_address" >&2
            exit 1
        fi
        ethernet_speed
        printf 'Abra no Windows: \\\\%s\\%s\n' "${direct_address%/*}" "$share"
        ;;
    restore-network.sh)
        nmcli -g connection.id connection show uuid "$original_uuid" >/dev/null
        if ! confirm 'Reconecte o cabo ao roteador. A restauração pode interromper a conexão atual.'; then
            exit 0
        fi
        current_uuid=$(active_uuid)
        if [[ $current_uuid == "$direct_uuid" ]]; then
            sudo nmcli --wait 20 connection down uuid "$direct_uuid"
        fi
        if [[ $(active_uuid) != "$original_uuid" ]]; then
            sudo nmcli --wait 45 connection up uuid "$original_uuid" ifname "$interface"
        fi
        addresses=$(connection_address)
        route=$(ip -4 route show default dev "$interface")
        printf 'IPv4: %s\nRota padrão: %s\n' "${addresses:-ausente}" "${route:-ausente}"
        if [[ -z $addresses || -z $route ]]; then
            exit 1
        fi
        if curl -4 --noproxy '*' --interface "$interface" --max-time 12 --fail --silent --show-error \
            -o /dev/null https://example.com/; then
            printf 'Internet confirmada via HTTPS.\n'
        else
            printf 'O perfil está ativo, mas o teste HTTPS falhou.\n' >&2
            exit 1
        fi
        ;;
    cleanup.sh)
        current_uuid=$(active_uuid)
        if [[ $current_uuid == "$direct_uuid" ]]; then
            printf 'Execute restore-network.sh antes de remover o perfil direto.\n' >&2
            exit 1
        fi
        if ! confirm "Encerrar o Samba e remover o perfil $direct_profile desta sessão?"; then
            exit 0
        fi
        profiles=$(nmcli -g UUID connection show)
        sudo systemctl stop samba-smbd.service
        if grep -Fxq "$direct_uuid" <<< "$profiles"; then
            sudo nmcli connection delete uuid "$direct_uuid"
        fi
        printf 'Samba encerrado. O perfil declarativo volta no próximo boot.\n'
        ;;
    *)
        printf 'Execute um dos scripts em ~/ethernet-transfer/.\n' >&2
        exit 2
        ;;
esac
