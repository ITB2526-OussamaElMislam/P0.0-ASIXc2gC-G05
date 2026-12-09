#!/bin/bash
# =============================================================================
# deploy_R-05.sh - Reconstruye por completo el router R-05 (Proyecto P0.0 G05)
#
# Uso (en la VM del router, Ubuntu Server 24.04, con internet por enp1s0):
#     sudo bash deploy_R-05.sh              # limpia y reconstruye todo
#     sudo bash deploy_R-05.sh --no-purge   # reconstruye sin desinstalar paquetes
#
# Es idempotente: se puede ejecutar las veces que haga falta.
# Deja configurado: hostname, bchecker, netplan, ip_forward, NAT + firewall
# (nftables), DHCP (Kea), DNS (bind9, zona g05.itb) y SSH. Al final verifica.
# Las copias de lo que había antes se guardan en /root/backup-R-05-<fecha>.
# Si las interfaces se llaman distinto: sudo IF_NAT=ens3 IF_DMZ=ens4 IF_INT=ens5 bash deploy_R-05.sh
# =============================================================================
set -uo pipefail

# ----------------------------- Variables -------------------------------------
HOSTNAME_R="R-05"
DOMAIN="g05.itb"
IF_NAT="${IF_NAT:-enp1s0}"; IF_DMZ="${IF_DMZ:-enp2s0}"; IF_INT="${IF_INT:-enp3s0}"   # se pueden cambiar al lanzar el script
IP_DMZ="192.168.10.1/24"; IP_INT="192.168.20.1/24"
IP_ROUTER_INT="192.168.20.1"; IP_ROUTER_DMZ="192.168.10.1"
IP_WEB="192.168.10.10"; IP_BBDD="192.168.20.10"
DHCP_FROM="192.168.20.100"; DHCP_TO="192.168.20.200"
BCHECKER_USER="bchecker"; BCHECKER_PASS="bchecker121"   # la fija el enunciado
PURGE=1; [ "${1:-}" = "--no-purge" ] && PURGE=0
STAMP="$(date +%Y%m%d-%H%M%S)"
BACKUP="/root/backup-R-05-${STAMP}"
LOG="/var/log/deploy_R-05.log"
ERRORS=0

# ----------------------------- Utilidades ------------------------------------
[ "$EUID" -eq 0 ] || { echo "Ejecuta con sudo: sudo bash $0"; exit 1; }
mkdir -p "$BACKUP"
exec > >(tee -a "$LOG") 2>&1
step() { echo; echo "=== $* ==="; }
ok()   { echo "  [OK]    $*"; }
fail() { echo "  [FALLO] $*"; ERRORS=$((ERRORS+1)); }
check() { if eval "$2" >/dev/null 2>&1; then ok "$1"; else fail "$1"; fi; }
backup() { [ -e "$1" ] && cp -a "$1" "$BACKUP/$(echo "$1" | tr / _)" 2>/dev/null; return 0; }
export DEBIAN_FRONTEND=noninteractive
APT="apt-get -y -o DPkg::Lock::Timeout=600 -o Dpkg::Options::=--force-confnew"

echo "Inicio: $(date)  -  copias en $BACKUP  -  log en $LOG"

# ----------------------------- 0. Comprobaciones previas ---------------------
step "0. Comprobaciones previas"
for i in "$IF_NAT" "$IF_DMZ" "$IF_INT"; do
  ip link show "$i" >/dev/null 2>&1 || { echo "No existe la interfaz $i. Interfaces: $(ls /sys/class/net | tr '\n' ' ')"; echo "Ajusta las variables IF_* del script y vuelve a ejecutarlo."; exit 1; }
done
ok "Existen $IF_NAT, $IF_DMZ y $IF_INT"

# ----------------------------- 1. Hostname -----------------------------------
step "1. Hostname"
hostnamectl set-hostname "$HOSTNAME_R"
backup /etc/hosts
grep -q "127.0.1.1 $HOSTNAME_R" /etc/hosts || { sed -i '/^127\.0\.1\.1/d' /etc/hosts; echo "127.0.1.1 $HOSTNAME_R" >> /etc/hosts; }
mkdir -p /etc/cloud/cloud.cfg.d
echo 'preserve_hostname: true' > /etc/cloud/cloud.cfg.d/99-hostname.cfg
ok "Hostname $HOSTNAME_R"

# ----------------------------- 2. Usuario bchecker ---------------------------
step "2. Usuario $BCHECKER_USER"
id "$BCHECKER_USER" >/dev/null 2>&1 || useradd -m -s /bin/bash "$BCHECKER_USER"
echo "${BCHECKER_USER}:${BCHECKER_PASS}" | chpasswd
usermod -aG sudo "$BCHECKER_USER"
ok "Usuario $BCHECKER_USER con sudo"

# ----------------------------- 3. Red (netplan) ------------------------------
step "3. Red (netplan)"
mkdir -p "$BACKUP/netplan"; cp -a /etc/netplan/. "$BACKUP/netplan/" 2>/dev/null
echo 'network: {config: disabled}' > /etc/cloud/cloud.cfg.d/99-disable-network-config.cfg
rm -f /etc/netplan/*.yaml
cat > /etc/netplan/01-R-05.yaml <<EOF
network:
  version: 2
  ethernets:
    ${IF_NAT}:
      dhcp4: true
    ${IF_DMZ}:
      dhcp4: false
      addresses: [${IP_DMZ}]
    ${IF_INT}:
      dhcp4: false
      addresses: [${IP_INT}]
EOF
chmod 600 /etc/netplan/01-R-05.yaml
if netplan generate; then netplan apply; ok "netplan aplicado"; else fail "netplan inválido; se restaura la copia"; cp -a "$BACKUP/netplan/." /etc/netplan/; netplan apply; exit 1; fi
sleep 5

# ----------------------------- 4. Reenvío de paquetes ------------------------
step "4. ip_forward"
backup /etc/sysctl.d/99-forward.conf
echo 'net.ipv4.ip_forward=1' > /etc/sysctl.d/99-forward.conf
sysctl --system >/dev/null
ok "ip_forward = $(cat /proc/sys/net/ipv4/ip_forward)"

# ----------------------------- 5. Internet y paquetes ------------------------
step "5. Internet y paquetes"
for n in $(seq 1 15); do ping -c1 -W2 8.8.8.8 >/dev/null 2>&1 && break; sleep 2; done
if ! ping -c1 -W2 8.8.8.8 >/dev/null 2>&1; then
  echo "Sin internet por $IF_NAT: no se desinstala ni se instala nada. Revisa la red de Isard 'default'."; exit 1
fi
ok "Hay salida a internet"
backup /etc/kea; backup /etc/bind; backup /etc/nftables.conf
systemctl stop kea-dhcp4-server named bind9 2>/dev/null
if [ "$PURGE" = "1" ]; then
  $APT purge kea-dhcp4-server bind9 bind9-utils nftables >/dev/null 2>&1
  rm -rf /etc/kea /etc/bind /var/lib/kea
  $APT autoremove >/dev/null 2>&1
  ok "Paquetes anteriores eliminados"
fi
$APT update >/dev/null 2>&1
$APT install nftables kea-dhcp4-server bind9 bind9-utils bind9-dnsutils openssh-server iputils-ping curl netcat-openbsd >/dev/null 2>&1 \
  && ok "Paquetes instalados" || fail "Error instalando paquetes (mira $LOG)"

# ----------------------------- 6. nftables (NAT + firewall) ------------------
step "6. NAT y firewall (nftables)"
cat > /etc/nftables.conf.new <<EOF
#!/usr/sbin/nft -f
flush ruleset

table inet filter {
	chain input {
		type filter hook input priority filter; policy drop;
		iifname "lo" accept
		ct state established,related accept
		ct state invalid drop
		ip protocol icmp accept
		iifname { "${IF_DMZ}", "${IF_INT}" } udp dport 53 accept
		iifname { "${IF_DMZ}", "${IF_INT}" } tcp dport 53 accept
		iifname "${IF_INT}" udp dport 67 accept
		iifname { "${IF_NAT}", "${IF_INT}" } tcp dport 22 accept
		counter limit rate 5/minute log prefix "R-05 input drop: "
	}
	chain forward {
		type filter hook forward priority filter; policy drop;
		ct state established,related accept
		ct state invalid drop
		iifname "${IF_INT}" oifname "${IF_NAT}" counter accept
		iifname "${IF_DMZ}" oifname "${IF_NAT}" counter accept
		iifname "${IF_INT}" oifname "${IF_DMZ}" tcp dport { 21, 22, 80 } counter accept
		iifname "${IF_INT}" oifname "${IF_DMZ}" tcp dport 21100-21110 counter accept
		iifname "${IF_INT}" oifname "${IF_DMZ}" icmp type echo-request counter accept
		iifname "${IF_DMZ}" oifname "${IF_INT}" ip saddr ${IP_WEB} ip daddr ${IP_BBDD} tcp dport 3306 counter accept
		counter limit rate 5/minute log prefix "R-05 forward drop: "
	}
	chain output {
		type filter hook output priority filter; policy accept;
	}
}

table ip nat {
	chain postrouting {
		type nat hook postrouting priority 100; policy accept;
		oifname "${IF_NAT}" masquerade
	}
}
EOF
if nft -c -f /etc/nftables.conf.new; then
  mv /etc/nftables.conf.new /etc/nftables.conf
  nft -f /etc/nftables.conf && systemctl enable --now nftables >/dev/null 2>&1 && ok "Firewall y NAT cargados" || fail "No se pudo cargar nftables"
else
  fail "Sintaxis de nftables incorrecta; se mantiene el fichero anterior"
fi

# ----------------------------- 7. DHCP (Kea) ---------------------------------
step "7. DHCP (Kea)"
cat > /etc/kea/kea-dhcp4.conf <<EOF
{
  "Dhcp4": {
    "interfaces-config": { "interfaces": [ "${IF_INT}" ] },
    "lease-database": { "type": "memfile", "lfc-interval": 3600 },
    "valid-lifetime": 3600,
    "subnet4": [
      {
        "id": 1,
        "subnet": "192.168.20.0/24",
        "pools": [ { "pool": "${DHCP_FROM} - ${DHCP_TO}" } ],
        "option-data": [
          { "name": "domain-name", "data": "${DOMAIN}" },
          { "name": "domain-search", "data": "${DOMAIN}" },
          { "name": "routers", "data": "${IP_ROUTER_INT}" },
          { "name": "domain-name-servers", "data": "${IP_ROUTER_INT}" }
        ]
      }
    ]
  }
}
EOF
if kea-dhcp4 -t /etc/kea/kea-dhcp4.conf >/dev/null 2>&1; then
  systemctl enable kea-dhcp4-server >/dev/null 2>&1; systemctl restart kea-dhcp4-server && ok "Kea configurado" || fail "Kea no arranca"
else fail "Configuración de Kea inválida"; fi

# ----------------------------- 8. DNS (bind9) --------------------------------
step "8. DNS (bind9)"
cat > /etc/bind/named.conf.options <<EOF
options {
    directory "/var/cache/bind";
    listen-on { 127.0.0.1; ${IP_ROUTER_INT}; ${IP_ROUTER_DMZ}; };
    listen-on-v6 { none; };
    allow-query { 127.0.0.1; 192.168.20.0/24; 192.168.10.0/24; };
    recursion yes;
    allow-recursion { 127.0.0.1; 192.168.20.0/24; 192.168.10.0/24; };
    forwarders { 8.8.8.8; 1.1.1.1; };
    dnssec-validation auto;
};
EOF
cat > /etc/bind/named.conf.local <<EOF
zone "${DOMAIN}" {
    type master;
    file "/etc/bind/db.${DOMAIN}";
};
EOF
cat > /etc/bind/db.${DOMAIN} <<EOF
\$TTL 604800
@       IN  SOA ns.${DOMAIN}. admin.${DOMAIN}. (
                $(date +%y%m%d%H%M)  ; serial
                604800  ; refresh
                86400   ; retry
                2419200 ; expire
                604800 ) ; negative cache
@       IN  NS  ns.${DOMAIN}.
ns      IN  A   ${IP_ROUTER_INT}
R-05    IN  A   ${IP_ROUTER_INT}
R       IN  A   ${IP_ROUTER_INT}
W-05    IN  A   ${IP_WEB}
F-05    IN  A   ${IP_WEB}
B-05    IN  A   ${IP_BBDD}
www     IN  CNAME W-05
EOF
if named-checkconf && named-checkzone "${DOMAIN}" "/etc/bind/db.${DOMAIN}" >/dev/null; then
  systemctl enable named >/dev/null 2>&1; systemctl restart named && ok "bind9 configurado" || fail "named no arranca"
else fail "Configuración de bind9 inválida"; fi

# ----------------------------- 9. SSH ----------------------------------------
step "9. SSH"
systemctl enable --now ssh >/dev/null 2>&1 && ok "SSH activo" || fail "SSH no arranca"

# ----------------------------- 10. Verificación ------------------------------
step "10. Verificación final"
sleep 3
check "Hostname = $HOSTNAME_R"                    "[ \"\$(hostname)\" = \"$HOSTNAME_R\" ]"
check "Usuario $BCHECKER_USER en el grupo sudo"   "id -nG $BCHECKER_USER | grep -qw sudo"
check "$IF_DMZ tiene $IP_DMZ"                     "ip -4 addr show $IF_DMZ | grep -q ${IP_DMZ%/*}"
check "$IF_INT tiene $IP_INT"                     "ip -4 addr show $IF_INT | grep -q ${IP_INT%/*}"
check "ip_forward activado"                       "[ \"\$(cat /proc/sys/net/ipv4/ip_forward)\" = 1 ]"
check "Salida a internet (ping 8.8.8.8)"          "ping -c1 -W3 8.8.8.8"
check "nftables: política drop en forward"        "nft list chain inet filter forward | grep -q 'policy drop'"
check "nftables: masquerade en $IF_NAT"           "nft list ruleset | grep -q masquerade"
check "nftables activo al arrancar"               "systemctl is-enabled nftables"
check "Kea activo"                                "systemctl is-active kea-dhcp4-server"
check "bind9 activo"                              "systemctl is-active named"
check "SSH activo"                                "systemctl is-active ssh"
check "DNS: R-05.$DOMAIN -> $IP_ROUTER_INT"       "[ \"\$(dig @127.0.0.1 R-05.$DOMAIN +short)\" = \"$IP_ROUTER_INT\" ]"
check "DNS: www.$DOMAIN -> $IP_WEB"               "dig @127.0.0.1 www.$DOMAIN +short | grep -q $IP_WEB"
check "DNS: resuelve google.com (reenvío)"        "[ -n \"\$(dig @127.0.0.1 google.com +short)\" ]"
check "Puerto 67/udp (DHCP) a la escucha"         "ss -ulnH | grep -q ':67 '"
check "Puerto 53 (DNS) a la escucha"              "ss -lnH | grep -q ':53 '"

echo
if [ "$ERRORS" -eq 0 ]; then echo ">>> R-05 LISTO: todas las comprobaciones correctas."; else echo ">>> TERMINADO CON $ERRORS FALLO(S). Revisa $LOG"; fi
echo "Copia de la configuración anterior: $BACKUP"
exit "$ERRORS"
