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
  ```bash
  ./deploy_web.sh && ./deploy_ftp.sh
