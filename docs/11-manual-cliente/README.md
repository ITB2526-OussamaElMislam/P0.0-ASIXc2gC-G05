# Manual de Usuario — Gestión Web y Transferencia de Archivos (Proyecto G05)

Esta guía está dirigida al personal gestor encargado de administrar el catálogo de **Equipamientos Educativos** y actualizar los archivos del portal web sin necesidad de conocimientos avanzados de administración de sistemas.

---

## 1. Requisitos de Acceso

Para operar con la plataforma desde un equipo conectado a la red corporativa, necesitará:
* **Navegador Web:** Google Chrome, Mozilla Firefox o Microsoft Edge.
* **Cliente FTP (opcional, solo para subir archivos):** FileZilla Client.
* **Datos de acceso:**
  * **Dirección Web:** `http://192.168.10.10/index.php`
  * **Servidor FTP:** `192.168.10.10` (Puerto `21`)
  * **Usuario / Contraseña:** `bchecker` / `bchecker121`

---

## 2. Uso de la Aplicación Web (Gestión de Equipamientos)

Acceda desde su navegador a `http://192.168.10.10/index.php`. Visualizará el listado actualizado de los equipamientos educativos registrados en la base de datos.

### 2.1. Registrar un nuevo equipamiento
1. Desplácese hasta la parte inferior de la página o pulse el botón verde **➕ Añadir Equipamiento** en la barra superior.
2. Rellene los campos del formulario **Registrar Nuevo Equipamiento**:
   * **Código del Centro (`register_id`):** Identificador oficial del centro (obligatorio).
   * **Nombre del Centro:** Denominación completa del equipamiento (obligatorio).
   * **Dirección / Calle, Distrito y Código Postal:** Datos de ubicación.
3. Pulse **💾 Guardar Equipamiento**. Aparecerá un mensaje verde confirmando el alta y el centro se mostrará en la primera fila de la tabla.

### 2.2. Editar un equipamiento existente
1. Localice el centro en la tabla y pulse el icono del lápiz (**✏️**) en la columna *Acciones*.
2. El formulario inferior cargará automáticamente los datos actuales de ese centro.
3. Modifique los campos necesarios y pulse **💾 Guardar Cambios** (o **Cancelar** si desea descartar la edición).

### 2.3. Eliminar equipamientos
* **Eliminación individual:** Pulse el icono **❌** en la fila correspondiente y confirme el aviso del navegador.
* **Eliminación masiva:** Marque las casillas de verificación (checkbox) situadas a la izquierda de los centros que desea borrar (o marque la casilla superior para seleccionar todos) y pulse **🗑️ Eliminar Seleccionados**.

---

## 3. Subida y Actualización de Archivos vía FTP

Si necesita publicar nuevos documentos o actualizar páginas en el servidor web:

1. Abra **FileZilla Client** y configure una nueva conexión en el *Gestor de Sitios* con estos parámetros:
   * **Protocolo:** `FTP - Protocolo de Transferencia de Archivos` *(No seleccionar SFTP)*.
   * **Servidor:** `192.168.10.10` | **Puerto:** `21`.
   * **Cifrado:** `Usar FTP plano (inseguro)` (entorno de red interna).
   * **Modo de acceso:** `Normal` (Usuario: `bchecker`, Contraseña: `bchecker121`).
2. En la pestaña **Opciones de transferencia**, seleccione **Modo Pasivo**.
3. Pulse **Conectar**. En el panel derecho (*Sitio remoto*) verá directamente el contenido de la carpeta web (`/var/www/html`).
4. Arrastre sus archivos desde el panel izquierdo (*Sitio local*) hacia el panel derecho para publicarlos al instante.

---

## 4. Mantenimiento Básico y Resolución de Problemas

| Problema Detectado | Causa Probable | Solución Recomendada |
| :--- | :--- | :--- |
| **Mensaje rojo: *"Error de conexión con la base de datos"*** | El servidor interno de base de datos está reiniciándose o no responde. | Espere 10 segundos y recargue la página (`F5`). Si persiste, contacte con el administrador de sistemas. |
| **FileZilla conecta pero se queda bloqueado al listar carpetas** | El cliente FTP está intentando conectar en *Modo Activo* y el cortafuegos bloquea la conexión. | En FileZilla, vaya a *Edición > Opciones > Conexión > FTP* y active el **Modo Pasivo**. |
| **La página web no carga en el navegador** | Error en la URL escrita o pérdida puntual de conectividad de red. | Compruebe que la dirección es exactamente `http://192.168.10.10/index.php` (con `http://` y no `https://`). |
