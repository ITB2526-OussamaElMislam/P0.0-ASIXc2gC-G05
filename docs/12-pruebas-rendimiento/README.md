# Plan de Pruebas, Rendimiento, Contingencia y Seguridad — Servidor W-05

Este documento define los criterios objetivos de rendimiento y disponibilidad de la infraestructura **W-05**, junto con las evidencias de ejecución del juego de pruebas (automatización, contingencia, monitorización y seguridad).

---

## 1. Criterios de Rendimiento y Disponibilidad Definidos (SLA Interno)

| Métrica / Criterio | Objetivo Definido | Mecanismo de Implementación | Método de Verificación |
| :--- | :--- | :--- | :--- |
| **Tiempo de respuesta HTTP** | `< 200 ms` por petición bajo carga concurrente. | Servidor Apache + PHP 8.2 contenerizado (`php:8.2-apache`). | Test de estrés con Apache Benchmark (`ab`). |
| **Consumo de memoria RAM** | `< 250 MB` combinados entre ambos contenedores. | Aislamiento ligero sin sobrecarga de sistema operativo invitado. | Inspección de métricas con `docker stats`. |
| **Tiempo de recuperación (RTO)** | `< 10 segundos` ante caída abrupta de contenedor. | Política de reinicio automático `--restart always`. | Simulación de caída forzada (`docker kill`). |
| **Persistencia de datos (RPO)** | `0 bytes` perdidos ante recreación de contenedores. | Almacenamiento desacoplado mediante *Bind Mount* (`/var/www/html`). | Verificación de integridad tras destruir contenedores. |

---

## 2. Juego de Pruebas Ejecutado

### 2.1. Pruebas de Automatización e Idempotencia
* **Objetivo:** Verificar que los scripts de despliegue (`deploy_web.sh` y `deploy_ftp.sh`) aprovisionan el entorno desde cero sin intervención manual y limpian instancias previas sin errores.
* **Comando ejecutado:**

      ./deploy_web.sh && ./deploy_ftp.sh

* **Resultado esperado:** Ambos contenedores (`web-container` y `ftp-container`) quedan en estado `Up` en menos de 5 segundos.
* **Evidencia:** *(Añadir aquí captura de la ejecución de ambos scripts y `docker ps`)*

---

### 2.2. Pruebas de Rendimiento y Carga (Apache Benchmark)
* **Objetivo:** Medir la capacidad de respuesta de `index.php` (incluyendo consulta SQL a la base de datos interna `192.168.20.10`) ante 200 peticiones con 20 usuarios simultáneos.
* **Comandos ejecutados:**

      ab -n 200 -c 20 http://192.168.10.10/index.php
      docker stats --no-stream

* **Resultado esperado:** `0 failed requests`, latencia media inferior a `200 ms` y consumo estable de CPU/RAM en los contenedores.
* **Evidencia:** *(Añadir aquí captura de salida de `ab` y `docker stats`)*

---

### 2.3. Pruebas de Contingencia y Recuperación ante Fallos
* **Objetivo:** Comprobar la autorrecuperación de servicios y el respaldo de datos web.
* **Comandos ejecutados:**

      # 1. Simulación de caída crítica del servicio web
      docker kill web-container && sleep 3 && docker ps

      # 2. Generación de copia de seguridad de los ficheros web
      tar -czf /home/bchecker/backup_web_$(date +%F).tar.gz /var/www/html

* **Resultado esperado:** Docker reinicia automáticamente `web-container` en menos de 3 segundos sin pérdida de los archivos alojados en `/var/www/html`.
* **Evidencia:** *(Añadir aquí captura del reinicio automático y del archivo `.tar.gz` generado)*

---

### 2.4. Pruebas de Seguridad y Auditoría Perimetral
* **Objetivo:** Validar el aislamiento de la DMZ mediante cortafuegos `UFW` y la protección frente a inyecciones SQL.
* **Pruebas realizadas:**
  1. **Escaneo de puertos externos (`nmap`):**

         nmap -p 1-25000 192.168.10.10

     *Resultado:* Únicamente figuran abiertos los puertos `21/tcp` (FTP), `22/tcp` (SSH), `80/tcp` (HTTP) y el rango pasivo `21100-21110/tcp`.
  2. **Prueba de Inyección SQL (SQLi):** Introducción de la cadena `' OR '1'='1` en el campo *Nombre del Centro* del formulario web.
     *Resultado:* Gracias al uso de *Prepared Statements* (`$conn->prepare`), la aplicación trata la entrada como texto literal sin alterar ni comprometer la consulta SQL.
* **Evidencia:** *(Añadir aquí captura del resultado de `nmap` y del registro neutralizado en la tabla web)*

---

### 2.5. Monitorización de Logs y Puertos Activos
* **Comandos ejecutados:**

      docker logs --tail 15 web-container
      docker logs --tail 15 ftp-container
      sudo ss -tulpn | grep -E '21|22|80'

* **Evidencia:** *(Añadir aquí captura de los logs limpios sin errores críticos)*# Plan de Pruebas, Rendimiento, Contingencia y Seguridad — Servidor W-05

Este documento define los criterios objetivos de rendimiento y disponibilidad de la infraestructura **W-05**, junto con las evidencias de ejecución del juego de pruebas (automatización, contingencia, monitorización y seguridad).

---

## 1. Criterios de Rendimiento y Disponibilidad Definidos (SLA Interno)

| Métrica / Criterio | Objetivo Definido | Mecanismo de Implementación | Método de Verificación |
| :--- | :--- | :--- | :--- |
| **Tiempo de respuesta HTTP** | `< 200 ms` por petición bajo carga concurrente. | Servidor Apache + PHP 8.2 contenerizado (`php:8.2-apache`). | Test de estrés con Apache Benchmark (`ab`). |
| **Consumo de memoria RAM** | `< 250 MB` combinados entre ambos contenedores. | Aislamiento ligero sin sobrecarga de sistema operativo invitado. | Inspección de métricas con `docker stats`. |
| **Tiempo de recuperación (RTO)** | `< 10 segundos` ante caída abrupta de contenedor. | Política de reinicio automático `--restart always`. | Simulación de caída forzada (`docker kill`). |
| **Persistencia de datos (RPO)** | `0 bytes` perdidos ante recreación de contenedores. | Almacenamiento desacoplado mediante *Bind Mount* (`/var/www/html`). | Verificación de integridad tras destruir contenedores. |

---

## 2. Juego de Pruebas Ejecutado

### 2.1. Pruebas de Automatización e Idempotencia
* **Objetivo:** Verificar que los scripts de despliegue (`deploy_web.sh` y `deploy_ftp.sh`) aprovisionan el entorno desde cero sin intervención manual y limpian instancias previas sin errores.
* **Comando ejecutado:**
  ```bash
  ./deploy_web.sh && ./deploy_ftp.sh
