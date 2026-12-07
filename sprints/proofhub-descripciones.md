# Descripciones y evidencias para ProofHub

Texto listo para pegar en cada tarea de ProofHub (descripción o comentario), con la evidencia que conviene adjuntar. La evidencia está en el repositorio (`docs/`) o se puede sacar con una captura.

Forma de hacerlo en cada tarea: abrir la tarea, pegar la descripción, adjuntar la captura y marcarla como completada.

## Sprint 1: red base, router y firewall

| # | Tarea | Descripción para pegar | Evidencia |
|---|---|---|---|
| 1 | Crear proyecto en ProofHub y planificar sprints | Proyecto `P0.0-ASIXc2gC-G05` con el backlog y 3 sprints quincenales de 10 h. | Captura del tablero |
| 2 | Crear repositorio en GitHub | Repositorio `P0.0-ASIXc2gC-G05` con README y la estructura `docs/`, `sprints/`, `diagramas/`. | Captura de la página del repositorio |
| 3 | Definir rangos IP y hostnames | DMZ `192.168.10.0/24`, Intranet `192.168.20.0/24`. Hostnames `R-05`, `W-05`, `F-05` y `B-05`. | `docs/01-red` |
| 4 | Diagrama de arquitectura | Router con NAT, DMZ e Intranet, servicios en Docker y clientes por DHCP. | `diagramas/diagrama.png` |
| 5 | Documento de justificación | Justificación de la arquitectura de 3 máquinas más 2 clientes. | `docs/00-analisis` |
| 6 | Crear las redes DMZ e Intranet en Isard | Redes `ASIXc2-ITB5` (DMZ) y `ASIXc2-ITB5a` (Intranet) junto a `default` (internet). | Captura de las redes en Isard |
| 7 | Crear la VM `R-05` con 3 interfaces | Ubuntu Server 24.04 con `enp1s0` (NAT), `enp2s0` (DMZ) y `enp3s0` (Intranet). | Captura de `ip -br a` |
| 8 | IPs fijas y reenvío de paquetes | Netplan con `192.168.10.1/24` y `192.168.20.1/24`; `ip_forward=1` en `/etc/sysctl.d/99-forward.conf`. | Captura de `ip -br a` y de `cat /proc/sys/net/ipv4/ip_forward` |
| 9 | NAT y salida a internet | `masquerade` por `enp1s0` con nftables; un cliente de la Intranet llega a `8.8.8.8` y `google.com`. | Captura de `ping` en el cliente |
| 10 | Usuario `bchecker` | Usuario `bchecker` creado con `sudo`. | Captura de `id bchecker` |
| 11 | Firewall: política por defecto | Política denegar en `input` y `forward`; solo se permite lo necesario. | Captura de `sudo nft list ruleset` |
| 12 | Firewall: web hacia BBDD por el 3306 | Solo `192.168.10.10` hacia `192.168.20.10` por el 3306. | Captura de `nc -zv 192.168.20.10 3306` en `W-05` |
| 13 | Firewall: clientes hacia la DMZ | La Intranet llega a la DMZ por 80, 21, 22, el rango pasivo del FTP y ping. | Captura de `curl -I http://W-05` y del FTP |
| 14 | Firewall: probar las reglas | Permitido y bloqueado comprobados el 2026-11-10; bloqueos registrados en el log. | Captura del `journalctl` con `DPT=3306` y del `nc` al 22 |
| 15 | Documentar red y router | Documentación en `docs/01-red`, `docs/02-router-firewall` y `docs/configuracion-R-05.md`. | Enlace a las carpetas |

## Sprint 2: DHCP, DNS, BBDD y web

| # | Tarea | Descripción para pegar | Evidencia |
|---|---|---|---|
| 1 | DHCP en `R-05` | Kea en `enp3s0`, rango `192.168.20.100-200`, con puerta de enlace, DNS y dominio `g05.itb`. | Captura del cliente con su IP |
| 2 | DNS en `R-05` | bind9 con la zona `g05.itb` y reenvío a `8.8.8.8` y `1.1.1.1`. | Captura de `named-checkzone` y `systemctl status named` |
| 3 | DNS resuelve `R-05` y `R` | Registros `R-05` y `R` hacia `192.168.20.1`. | Captura de `nslookup R-05` |
| 4 | VM `B-05` | VM de la Intranet con IP `192.168.20.10`. | `docs/04-bbdd` |
| 5 | `B-05`: Docker | Docker y Docker Compose instalados; `hello-world` correcto. | `docs/04-bbdd` |
| 6 | `B-05`: MySQL y `bchecker` | Contenedor `mysql-b05` (MySQL 8.0) con usuario `bchecker`. | `docs/04-bbdd` |
| 7 | Descargar el CSV | CSV de equipamientos de educación de Barcelona; revisado y limpiado (UTF-16 a UTF-8, sin BOM, 34 columnas). | `docs/04-bbdd` |
| 8 | Diseñar la tabla | Tabla `equipamientos_educacion` con id autoincremental y las 34 columnas. | `docs/04-bbdd` |
| 9 | Cargar el CSV | 2709 filas cargadas, 1981 centros distintos. | `docs/04-bbdd` |
| 10 | Comprobar con SELECT | Consultas de total, muestra y centros por distrito; datos persisten tras reiniciar. | `docs/04-bbdd` |
| 11 | VM `W-05` | VM de la DMZ con IP `192.168.10.10`. | `docs/05-web` |
| 12 | `W-05`: Docker y web | Contenedor `php:8.2-apache` con la aplicación PHP conectada a `B-05`. | `docs/05-web` |
| 13 | SSH en las VM | OpenSSH en `R-05`, `W-05` y `B-05`. | Captura de `systemctl status ssh` |

## Sprint 3: FTP, clientes, app y cierre

| # | Tarea | Descripción para pegar | Evidencia |
|---|---|---|---|
| 1 | `W-05`: contenedor FTP | Contenedor `fauria/vsftpd` en modo pasivo (puertos 21100-21110). | `docs/06-ftp` |
| 2 | FTP: `bchecker` y prueba | Subida y bajada de un fichero con `bchecker`, desde Linux y Windows. | Captura del FTP |
| 3 | DNS: `F-05` apunta a `W-05` | Registros `W-05`, `F-05`, `B-05` y alias `www`. | Captura de `nslookup www` |
| 4 | Cliente Linux | Ubuntu en la Intranet con IP por DHCP. | `docs/07-clientes` |
| 5 | Cliente Windows | Windows en la Intranet con IP por DHCP (`192.168.20.103`). | Captura de `ipconfig /all` |
| 6 | Probar DHCP, DNS y `bchecker` en los clientes | DHCP y DNS probados en ambos. | `docs/07-clientes` |
| 7 | App de prueba | Aplicación PHP (CRUD) sobre la tabla `equipamientos_educacion`. | `docs/08-app-prueba` |
| 8 | Desplegar la app | Desplegada en `W-05` y conectada a `B-05`. | `docs/05-web` |
| 9 | Probar la app desde un cliente | La web muestra los registros desde un cliente de la Intranet. | Captura del navegador |
| 10 | Revisar `bchecker` en todo | `sudo` comprobado en `R-05`, `W-05` y `B-05`. | Captura de `id bchecker` en las VM |
| 11 | GitHub: clave pública/privada | Pendiente: clave SSH para validar el servidor con GitHub. | Captura de `ssh -T git@github.com` |
| 12 | Documentar el control de versiones | Git add, commit, push, pull y clone, con plan B. | `docs/09-control-versiones` |
| 13 | Árbol de documentación en Markdown | Una carpeta de `docs/` por servicio y manuales. | Captura del árbol del repositorio |
| 14 | Diagrama final | Diagrama vigente; eliminado el antiguo. | `diagramas/diagrama.png` |
| 15 | Revisión final y entrega | Repaso de la documentación y del repositorio. | Enlace al repositorio |
