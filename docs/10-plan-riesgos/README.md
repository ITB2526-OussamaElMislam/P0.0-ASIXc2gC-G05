# Plan de Prevención de Riesgos Técnicos y Laborales — Proyecto G05

Este documento identifica los riesgos técnicos asociados al despliegue y operación de la infraestructura en **W-05 (DMZ)**, así como los riesgos laborales derivados de la ejecución del proyecto, estableciendo medidas preventivas concretas, recursos y responsables.

---

## 1. Matriz de Riesgos Técnicos (Infraestructura y Servicios)

| Riesgo Identificado | Causa Principal | Probabilidad | Impacto | Medida Preventiva y Mitigación | Recursos / Herramientas | Responsable |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **Exposición de servicios no autorizados en DMZ** | Apertura excesiva de puertos en el servidor W-05. | Media | Alto | Filtrado estricto mediante cortafuegos permitiendo únicamente puertos `21`, `22`, `80` y rango pasivo `21100-21110/tcp`. | Cortafuegos `UFW` y segmentación de subredes (`192.168.10.0/24`). | Administrador de Red / Seguridad |
| **Inyección SQL en el formulario web** | Entrada de datos no sanitizada en las peticiones HTTP POST/GET. | Media | Crítico | Uso exclusivo de sentencias preparadas (*Prepared Statements*) y validación de tipos (`intval`) en PHP. | Extensión `mysqli` (`$conn->prepare`). | Desarrollador Web / Backend |
| **Pérdida de datos web por fallo del contenedor** | Eliminación o caída inesperada de `web-container` o `ftp-container`. | Baja | Alto | Desacoplamiento del almacenamiento mediante *Bind Mounts* en `/var/www/html` y copias de seguridad periódicas comprimidas. | Docker Bind Mounts y script de backup `tar`. | Administrador de Sistemas |
| **Indisponibilidad del servicio tras reinicio** | Reinicio del sistema operativo anfitrión `W-05` o caída de un proceso. | Media | Alto | Configuración de política de reinicio automático en todos los contenedores desplegados. | Parámetro Docker `--restart always`. | Administrador de Sistemas |
| **Acceso no autorizado al host vía FTP** | Compromiso de credenciales del servicio de transferencia de ficheros. | Baja | Alto | Aislamiento del servicio FTP en contenedor independiente con usuario enjaulado (*chroot*) sin acceso a shell del host. | Contenedor `fauria/vsftpd`. | Administrador de Seguridad |

---

## 2. Matriz de Riesgos Laborales (PRL — Puestos con Pantallas de Visualización)

| Riesgo Laboral | Factor de Riesgo | Probabilidad | Impacto | Medida Preventiva | Medios Necesarios | Responsable |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **Fatiga visual y ocular** | Exposición prolongada a monitores durante la configuración y depuración de código. | Alta | Medio | Aplicar la regla 20-20-20 (descansar la vista 20 segundos cada 20 minutos mirando a 6 metros) y ajustar brillo/contraste. | Monitores antirreflejos e iluminación ambiental adecuada. | Todo el equipo (Oussama, Piero, Raúl) |
| **Trastornos musculoesqueléticos** | Posturas estáticas prolongadas frente al ordenador. | Media | Medio | Mantener la espalda recta apoyada en el respaldo, pantalla a la altura de los ojos y realizar pausas activas cada 60 minutos. | Sillas ergonómicas regulables y mesas a altura estándar. | Todo el equipo (Oussama, Piero, Raúl) |
| **Riesgo eléctrico en el laboratorio** | Sobrecarga de regletas o manipulación inadecuada de cableado de red/alimentación. | Baja | Alto | Verificar el estado de cables y conexiones antes de encender equipos y evitar conectar múltiples regletas en cascada. | Instalaciones eléctricas con toma de tierra y protección magnetotérmica. | Coordinador de Infraestructura |
| **Estrés y carga mental por plazos** | Acumulación de tareas técnicas en fases finales de entrega. | Media | Medio | Planificación por Sprints, reparto equilibrado de cargas y seguimiento continuo mediante tablero Kanban. | Tablero Kanban y repositorio Git compartido. | Jefe de Proyecto / Equipo |
