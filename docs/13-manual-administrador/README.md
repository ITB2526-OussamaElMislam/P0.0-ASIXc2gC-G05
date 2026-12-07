# Manual del administrador

Proyecto P0.0-ASIXc2gC-G05 · módulo 0379 · grupo 05 · última revisión: 2026-12-07

Guía para quien tenga que administrar, mantener o reconstruir la infraestructura. El detalle de cada servicio está en su carpeta de `docs/`; aquí se reúne lo que une las piezas.

## 1. Arquitectura

Tres redes de Isard y cuatro tipos de máquina. El router `R-05` es el único punto de paso entre ellas. Diagrama: `diagramas/diagrama.png`.

| Red | Isard | Rango | Puerta de enlace |
|---|---|---|---|
| NAT (internet) | `default` | La da Isard | La de Isard |
| DMZ | `ASIXc2-ITB5` | `192.168.10.0/24` | `192.168.10.1` |
| Intranet | `ASIXc2-ITB5a` | `192.168.20.0/24` | `192.168.20.1` |

## 2. Inventario

| Máquina | Rol | Red | IP | Servicios | Responsable | Documentación |
|---|---|---|---|---|---|---|
| `R-05` | Router y firewall | NAT, DMZ e Intranet | `.10.1`, `.20.1` y la de Isard | nftables, Kea (DHCP), bind9 (DNS), SSH | Oussama | `docs/01` a `03`, `docs/configuracion-R-05.md` |
| `W-05` / `F-05` | Web y FTP | DMZ | `192.168.10.10` | Apache y PHP (Docker), vsftpd (Docker), SSH, UFW | Raul | `docs/05`, `docs/06`, `docs/08` |
| `B-05` | Base de datos | Intranet | `192.168.20.10` | MySQL 8.0 (Docker), SSH | Piero | `docs/04` |
| Clientes Linux y Windows | Usuarios | Intranet | `192.168.20.100-200` (DHCP) | Cliente | Oussama | `docs/07` |

Todas las máquinas tienen el usuario `bchecker` (contraseña de la práctica) con `sudo`. Dominio interno: `g05.itb`. Nombres DNS: `R-05`, `R`, `W-05`, `F-05`, `B-05` y `www` (alias de `W-05`).

## 3. Dependencias entre servicios

| Servicio | Depende de |
|---|---|
| Todo el tráfico entre redes e internet | `R-05` encendido, con `ip_forward` y nftables activos |
| Los clientes obtienen IP | Kea en `R-05` |
| Resolución de nombres | bind9 en `R-05`; las VM de la DMZ y de la Intranet usan el router como DNS |
| La web muestra datos | `W-05` llega a `B-05` por el 3306 a través de `R-05`; MySQL en marcha |
| Instalar paquetes en cualquier VM | Salida a internet por `R-05` (NAT) |

Orden de arranque tras un apagado general: 1. `R-05`, 2. `B-05`, 3. `W-05`, 4. clientes. Los servicios arrancan solos, pero conviene comprobarlo.

## 4. Instalación y reconstrucción

| Máquina | Cómo se reconstruye |
|---|---|
| `R-05` | Ejecutar `sudo bash scripts/deploy_R-05.sh` (ver apartado 5) |
| `W-05` | Script `deploy_web.sh` de `docs/05-web` |
| `F-05` | Script `deploy_ftp.sh` de `docs/06-ftp` |
| `B-05` | En `~/proyectoG05/configs/bbdd`: `docker compose up -d`, luego `crear_tabla.sql` y `cargar_csv.sql` (ver `docs/04-bbdd`) |

## 5. Reconstruir el router con un solo comando

El script `scripts/deploy_R-05.sh` deja `R-05` configurado desde cero: hostname, `bchecker`, netplan, `ip_forward`, NAT y firewall, Kea, bind9 y SSH. Después verifica cada punto y muestra `[OK]` o `[FALLO]`.

```bash
sudo apt install -y git
git clone https://github.com/ITB2526-OussamaElMislam/P0.0-ASIXc2gC-G05.git
cd P0.0-ASIXc2gC-G05/scripts
sudo bash deploy_R-05.sh
```

- Requisitos: Ubuntu Server 24.04 con las tres redes de Isard conectadas en este orden: `default` (`enp1s0`), DMZ (`enp2s0`) e Intranet (`enp3s0`), y salida a internet por `enp1s0`.
- Por defecto desinstala y reinstala Kea, bind9 y nftables para eliminar configuraciones rotas. Con `--no-purge` solo reescribe las configuraciones.
- Lo que había antes se copia en `/root/backup-R-05-<fecha>`, y todo queda en `/var/log/deploy_R-05.log`.
- Se puede ejecutar varias veces. Si falta internet por `enp1s0`, se detiene sin tocar los paquetes.
- Conviene lanzarlo desde la consola de Isard y no por SSH: al reaplicar la red la sesión SSH puede cortarse.
- Si no existe alguna interfaz, avisa y se detiene; hay que ajustar las variables `IF_*` del principio del script.

## 6. Mantenimiento

### Reiniciar y comprobar

```bash
sudo systemctl status nftables kea-dhcp4-server named ssh
sudo nft list ruleset
dig @192.168.20.1 www.g05.itb +short
```

### Cambiar el firewall sin perder el acceso

```bash
sudo cp /etc/nftables.conf /etc/nftables.conf.bak
sudo nano /etc/nftables.conf
sudo nft -c -f /etc/nftables.conf
sudo bash -c 'nft -f /etc/nftables.conf; echo "Prueba y pulsa Ctrl+C si va bien"; sleep 90; nft -f /etc/nftables.conf.bak; echo REVERTIDO'
```

Si el acceso se pierde, a los 90 segundos vuelve la configuración anterior. Con Ctrl+C se mantiene la nueva.

### Añadir una máquina al DNS

Editar `/etc/bind/db.g05.itb`, añadir el registro y **subir el `serial`**. Luego:

```bash
sudo named-checkzone g05.itb /etc/bind/db.g05.itb
sudo systemctl restart named
```

### Ver lo que bloquea el firewall

```bash
sudo journalctl -k | grep "R-05 forward drop"
sudo journalctl -k | grep "R-05 input drop"
```

### Copias de seguridad

| Qué | Cómo |
|---|---|
| Configuración del router | `sudo tar czf r05-config.tgz /etc/nftables.conf /etc/kea /etc/bind /etc/netplan` |
| Base de datos | `docker exec mysql-b05 mysqldump -ubchecker -p equipamientos > equipamientos.sql` |
| Ficheros web y FTP | Directorio `/var/www/html` de `W-05` |
| Documentación | El repositorio de GitHub (`git pull`) y, como copia, Code → Download ZIP |

### Actualizaciones

`sudo apt update && sudo apt upgrade -y` en cada VM, una a una y empezando por las que no son críticas. Reiniciar `R-05` solo cuando nadie esté usando la red. Después de actualizar, repetir la comprobación del apartado de reiniciar.

## 7. Resolución de problemas

| Síntoma | Causa probable | Solución |
|---|---|---|
| Un cliente no recibe IP | Kea parado, o cliente en otra red de Isard | `systemctl status kea-dhcp4-server`; comprobar que el cliente está en `ASIXc2-ITB5a` |
| No resuelve nombres | bind9 parado, o el cliente no usa `192.168.20.1` | `systemctl status named`; `resolvectl status` |
| Sin internet en la Intranet o la DMZ | `ip_forward` a 0, NAT sin cargar o `enp1s0` sin IP | `cat /proc/sys/net/ipv4/ip_forward`; `sudo nft list ruleset`; `ip -br a` |
| `W-05` y `B-05` no se ven | Falta la ruta por el router en la VM | Añadir la ruta a la otra red por `192.168.10.1` (`W-05`) o `192.168.20.1` (`B-05`) |
| La web carga pero no muestra datos | MySQL parado o el 3306 bloqueado | En `B-05`: `docker compose ps`; en `W-05`: `nc -zv -w 3 192.168.20.10 3306` |
| El FTP conecta pero no lista ni transfiere | Puertos pasivos bloqueados | Abrir `21100-21110` en `R-05` (`forward`) y en UFW de `W-05` |
| Tras tocar el firewall se pierde el SSH | Regla del puerto 22 eliminada | Entrar por la consola de Isard y recargar la copia `/etc/nftables.conf.bak`, o ejecutar el script de reconstrucción |
| `named-checkzone` da error | Falta un punto final o un `;` | Revisar `ns.g05.itb.` y `admin.g05.itb.` |
| `kea-dhcp4 -t` da error | JSON con comas sobrantes | Revisar `/etc/kea/kea-dhcp4.conf` |

## 8. Seguridad

- Política por defecto del router: denegar. Solo `W-05` llega a `B-05`, y solo por el 3306.
- SSH al router solo desde la Intranet y desde la red de Isard, no desde la DMZ.
- `W-05` tiene además UFW con los puertos 22, 80, 21 y los pasivos del FTP.
- El fichero `.env` de MySQL contiene contraseñas y se queda solo en `B-05`. Al repositorio solo se sube `.env.example`.
- La contraseña de `bchecker` la fija el enunciado y no debe usarse fuera de este laboratorio.
