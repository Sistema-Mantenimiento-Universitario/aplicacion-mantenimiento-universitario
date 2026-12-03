# Backend — Despliegue

El backend y la base de datos están desplegados en [Railway](https://railway.com), en un mismo proyecto.

**URL de la API:** https://aplicacion-mantenimiento-universitario-production.up.railway.app/api

Para comprobar que funciona: `GET /api/prueba/db` responde `"ok": true` con el nombre de la base.

## Servicios del proyecto

| Servicio | Configuración |
|---|---|
| Backend | Desde este repositorio, con Root Directory `/backend`. Railway ejecuta `npm install` y `npm start`. Dominio público generado en el puerto 8080 (HTTPS automático) |
| MySQL | Base de datos de Railway (MySQL 8.4). El backend se conecta por la red privada del proyecto |
| Volumen | Montado en el backend en `/app/uploads`, para que las imágenes de evidencias no se pierdan al reiniciar o volver a desplegar |

## Variables de entorno del backend

Se configuran en la pestaña Variables del servicio del backend (nunca en el repositorio):

```
DB_HOST=${{MySQL.MYSQLHOST}}
DB_PORT=${{MySQL.MYSQLPORT}}
DB_USER=${{MySQL.MYSQLUSER}}
DB_PASSWORD=${{MySQL.MYSQLPASSWORD}}
DB_NAME=mantenimiento_universitario
JWT_SECRET=<cadena larga y aleatoria>
JWT_EXPIRES_IN=24h
```

Las `DB_*` son referencias a las variables del servicio de MySQL. `PORT` la define Railway.

## Cargar la base de datos

Desde la pestaña Console del servicio de MySQL:

```bash
mysql -u root -p"$MYSQL_ROOT_PASSWORD"
```

Y pegar, en este orden, el contenido de `database/schema.sql` y `database/datos_prueba.sql`. Las tablas quedan en la base `mantenimiento_universitario`; el visor Data de Railway solo muestra la base `railway`, así que las consultas se hacen desde la consola.

**`database/datos_categorias.sql` no se pega en la consola:** la consola de Railway borra los acentos al pegar ("Plomería" queda como "Plomera") y tampoco los muestra en los resultados. Las categorías se cargan con `POST /api/categorias` usando la cuenta de operador, o con MySQL Workbench conectado con los datos de `MYSQL_PUBLIC_URL`. Para revisar los acentos desde la consola:

```sql
SELECT id_categoria, HEX(nombre) FROM categorias;  -- "í" aparece como C3AD y "ó" como C3B3
```

## Cargar los datos de demostración

Son 50 incidencias inventadas con su historial y sus fotos. Se cargan en este orden:

| Paso | Qué se carga | Cómo |
|---|---|---|
| 1 | `database/datos_demo.sql` | 50 incidencias y 130 movimientos de historial, en una transacción |
| 2 | `backend/scripts/subir_fotos_demo.js` | Sube las 58 fotos por la API, contra el backend ya desplegado |
| 3 | `database/datos_demo_evidencias.sql` | Ajusta fecha y autor de cada foto para que cuadren con su incidencia |

Antes del paso 1 tienen que estar cargados `schema.sql`, `datos_prueba.sql` y `datos_categorias.sql`. Si falta alguno, el script se detiene con un mensaje que dice cuál.

**Los archivos SQL están en UTF-8 y los acentos tienen que llegar intactos**, porque las incidencias se identifican por su título. Hay dos formas seguras:

- **MySQL Workbench:** File > Open SQL Script y ejecutar. Es la recomendada, y la única práctica contra Railway.
- **Redirigiendo el archivo** a la entrada del cliente de MySQL. En Windows (PowerShell):

```powershell
cmd /c '"C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe" -u root -p --default-character-set=utf8mb4 mantenimiento_universitario < database\datos_demo.sql'
```

En Linux, macOS o Git Bash:

```bash
mysql -u root -p --default-character-set=utf8mb4 mantenimiento_universitario < database/datos_demo.sql
```

No usar el comando `source` del cliente (`mysql -e "source archivo.sql"`) en la consola de Windows: reinterpreta el archivo con la página de códigos de la consola y los acentos llegan dañados. Tampoco pegar el contenido en la consola de Railway. Los dos archivos SQL lo detectan y se detienen antes de insertar nada.

Para las fotos del paso 2, las imágenes van en `database/fotos_demo/` con los nombres que lista `database/fotos_demo.json`, y el backend tiene que estar corriendo:

```powershell
$env:API_URL = "http://localhost:3000/api"
$env:DEMO_CORREO = "operador@uaa.mx"
$env:DEMO_PASSWORD = "<contraseña del operador>"
node backend/scripts/subir_fotos_demo.js
```

El script se puede repetir: no vuelve a subir una foto que la incidencia ya tiene. Al final imprime un resumen con las fotos subidas, las que ya estaban y los archivos que falten.

Después del paso 3, para comprobar que todo quedó bien:

```sql
SELECT COUNT(*) FROM incidencias;                        -- 50
SELECT estado, COUNT(*) FROM incidencias GROUP BY estado;
SELECT COUNT(*) FROM evidencias;                         -- 58
SELECT titulo FROM incidencias WHERE titulo LIKE '%Lámpara%' LIMIT 3;  -- los acentos deben verse bien
```

`datos_demo.sql` se ejecuta **una sola vez**: los correos de los usuarios de demostración son únicos, así que al repetirlo falla en el primer INSERT y no carga nada. `datos_demo_evidencias.sql` sí se puede repetir.

## Fechas

La API maneja todas las fechas en UTC (`db.js` fija la zona horaria de la conexión) y la app las convierte a la hora local del dispositivo.

## Conectar la app

```bash
flutter build web --dart-define=API_REAL=true --dart-define=API_URL=https://aplicacion-mantenimiento-universitario-production.up.railway.app/api
```

Lo mismo para `flutter build apk` y `flutter build windows` (ver `frontend/README.md`).