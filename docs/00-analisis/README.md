# Estudio Previo de Tecnologías y Análisis de Mercado — Proyecto G05

## 1. Planteamiento del Problema, Objetivos y Público Objetivo

* **Problema identificado:** Las organizaciones que gestionan catálogos públicos de datos (como los equipamientos educativos de Barcelona) necesitan publicar información dinámica accesible desde el exterior sin comprometer la seguridad de su red interna ni de sus bases de datos corporativas.
* **Propuesta de solución:** Implementación de una arquitectura de red segmentada con Zona Desmilitarizada (**DMZ - `192.168.10.0/24`**) que aloja los servicios expuestos (Web y FTP en el servidor **W-05**) mediante contenedores aislados, comunicándose de forma controlada con la subred interna de datos (`192.168.20.0/24`).
* **Objetivos del proyecto:**
  1. Garantizar el aislamiento perimetral mediante cortafuegos (UFW) y enrutamiento segmentado.
  2. Asegurar la alta disponibilidad y rapidez de despliegue mediante contenerización reproducible con scripts Bash.
  3. Facilitar la actualización remota de contenidos web en tiempo real mediante almacenamiento compartido persistente (*Bind Mounts*).
* **Destinatarios:** Administradores de sistemas (gestión de infraestructura y despliegue) y gestores administrativos no técnicos (operación CRUD del catálogo de equipamientos y subida de ficheros vía FTP).

---

## 2. Estudio Comparativo de Tecnologías Disponibles

### A. Arquitectura de Despliegue: Contenedores vs. Virtualización Tradicional vs. Bare-Metal

| Criterio Técnico | Contenedores Docker (Elegida) | Máquinas Virtuales (KVM/VMware) | Instalación Nativa (Bare-Metal) |
| :--- | :--- | :--- | :--- |
| **Consumo de recursos** | Muy bajo (comparte kernel del host, ~50-150 MB RAM por servicio). | Alto (requiere un SO completo por cada servicio, >1 GB RAM). | Bajo, pero sin aislamiento entre servicios. |
| **Tiempo de despliegue** | Segundos (mediante scripts automatizados `docker run`). | Minutos (instalación y aprovisionamiento de SO). | Lento y propenso a conflictos de dependencias. |
| **Aislamiento y seguridad** | Aislamiento a nivel de procesos, red y sistema de archivos. | Aislamiento total a nivel de hardware virtualizado. | Nulo; un fallo en PHP/Apache compromete todo el servidor. |
| **Portabilidad y Rollback** | Inmediata mediante imágenes inmutables (`php:8.2-apache`, `fauria/vsftpd`). | Pesada (requiere mover discos virtuales de varios GB). | Muy compleja; requiere desinstalar paquetes manualmente. |

**Conclusión estratégica:** Se selecciona **Docker sobre la VM W-05** porque permite aislar el servicio Web del servicio FTP dentro de la DMZ, recuperarse ante caídas en menos de 3 segundos (`--restart always`) y automatizar el despliegue completo en segundos.

---

### B. Stack de Servidor Web y Procesamiento Dinámico

| Tecnología | Modelo de Procesamiento | Rendimiento Estático | Integración con PHP y MySQL | Complejidad de Mantenimiento |
| :--- | :--- | :--- | :--- | :--- |
| **Apache HTTP + PHP (`php:8.2-apache`)** | Basado en procesos/hilos (`mpm_prefork`) con módulo PHP integrado. | Bueno para cargas medias. | **Nativa y directa** (`docker-php-ext-install mysqli`). | **Baja:** Un único contenedor gestiona peticiones HTTP y ejecución PHP. |
| **Nginx + PHP-FPM** | Asíncrono basado en eventos (*event-driven*). | Excelente bajo altísima concurrencia. | Requiere dos contenedores/servicios separados comunicados por FastCGI. | **Media-Alta:** Requiere configurar bloques `fastcgi_pass` y sincronizar volúmenes entre ambos. |
| **Microsoft IIS** | Basado en hilos sobre Windows Server. | Bueno. | Requiere licencias de Windows Server y configuración adicional de PHP. | **Alta:** Mayor consumo de recursos y coste de licenciamiento. |

**Conclusión estratégica:** Aunque inicialmente se valoró Nginx por su ligereza, tras analizar las necesidades de la aplicación CRUD de equipamientos se optó por la imagen oficial **`php:8.2-apache`**. Esta decisión elimina la sobrecarga de mantener dos contenedores sincronizados (Nginx + PHP-FPM) y garantiza compatibilidad nativa inmediata con la extensión `mysqli` y `.htaccess`.

---

### C. Protocolos y Servidores de Transferencia de Archivos

| Solución | Protocolo | Seguridad | Facilidad de Integración en Docker | Compatibilidad con Clientes |
| :--- | :--- | :--- | :--- | :--- |
| **`vsftpd` (`fauria/vsftpd`)** | FTP (Modo Pasivo) | Alta (aislado en contenedor, usuario enjaulado *chroot* en `/home/vsftpd`). | **Muy alta:** Imagen estándar con variables de entorno para puertos pasivos (`21100-21110`). | Universal (FileZilla, CLI `ftp`, navegadores). |
| **ProFTPD** | FTP / FTPS | Media-Alta (configuración modular extensa). | Media (requiere ficheros `proftpd.conf` personalizados). | Universal. |
| **OpenSSH (SFTP)** | SFTP sobre SSH (Puerto 22) | Muy alta (cifrado extremo a extremo). | Baja para usuarios finales (expone acceso de consola si no se restringe el shell). | Requiere clientes compatibles con SFTP. |

**Conclusión estratégica:** Se implementa **`fauria/vsftpd` en modo pasivo** porque permite restringir estrictamente el rango de puertos en el firewall UFW (`21` y `21100-21110`), enjaular al usuario `bchecker` directamente sobre el *bind mount* `/var/www/html` sin darle acceso a la shell del sistema operativo anfitrión, y garantizar compatibilidad total con cualquier cliente gráfico como FileZilla.

---

## 3. Análisis de Empresas y Soluciones del Mercado

En el sector tecnológico actual, el patrón arquitectónico implementado en **W-05** (segmentación DMZ + contenerización + almacenamiento persistente compartido) es el estándar utilizado por empresas y proveedores de infraestructura:

* **Proveedores Cloud y Hosting Gestionado (OVHcloud, DigitalOcean, AWS Lightsail):** Ofrecen despliegues de aplicaciones PHP/MySQL contenerizadas donde los datos críticos residen en redes privadas aisladas (VPC) inaccesibles directamente desde Internet, exactamente igual que nuestra separación entre la DMZ (`192.168.10.0/24`) y la red de base de datos (`192.168.20.0/24`).
* **Administraciones Públicas y Portales Open Data (Ajuntament de Barcelona - Open Data BCN):** Utilizan arquitecturas desacopladas donde la capa de presentación web (DMZ) consulta bases de datos internas mediante consultas parametrizadas para publicar catálogos ciudadanos (como los equipamientos educativos empleados en nuestra base de datos `equipamientos`).
* **Empresas de Desarrollo Web y Agencias Digitales:** Emplean contenedores `vsftpd` vinculados mediante *bind mounts* a los directorios raíz de Apache/Nginx para permitir que los equipos de contenido suban actualizaciones sin otorgar privilegios `root` ni acceso SSH al servidor de producción.

---

## 4. Fuentes y Documentación Técnica Consultada

* **Docker Official Documentation:** *Manage data in containers (Bind mounts vs. Volumes)* y *Restart policies (`--restart always`)*.
* **PHP Manual (php.net):** *MySQLi Prepared Statements* para prevención de inyecciones SQL.
* **OWASP Foundation:** *SQL Injection Prevention Cheat Sheet* y *DMZ Network Segmentation Best Practices*.
* **Ubuntu Server Documentation:** *UFW (Uncomplicated Firewall)* y configuración de red estática mediante *Netplan*.
