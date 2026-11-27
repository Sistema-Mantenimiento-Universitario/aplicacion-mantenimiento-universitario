# Sistema de Mantenimiento Universitario

Aplicación multiplataforma para reportar y dar seguimiento a fallas en las instalaciones de una universidad. Los usuarios registran una incidencia con su categoría, ubicación y fotografías; los operadores la atienden, cambian su estado y registran la solución aplicada. Cada cambio queda guardado en un historial.

Proyecto final de **Programación de Dispositivos Móviles**, Ingeniería en Sistemas Computacionales, Universidad Autónoma de Aguascalientes (séptimo semestre, agosto–diciembre 2026). Docente: Ing. Irving Cardona Camacho.

## Integrantes

| Nombre | GitHub |
|---|---|
| Ana Lorena Rosales Delgado| Lorena-Rosales |
| Alexander Vladimir Rangel Gudiño | Alexa646 |
| Joel Narvaez Martinez | JoelNarvaez |
| Fatima Mariel Villalpando Mota | vmmariel |

## Funcionalidades

- **Dos roles:** usuario general (reporta y consulta sus incidencias) y operador (atiende todas las incidencias).
- **Incidencias** con título, descripción, categoría, ubicación (texto o coordenadas) y evidencias fotográficas.
- **Búsqueda y filtros** por texto, estado y categoría.
- **Flujo de estados** validado en el backend:

  ```
  pendiente → asignada → en_proceso → finalizada
  pendiente → cancelada
  ```

- **Regla del sistema:** una incidencia no puede finalizarse sin registrar la descripción de la solución aplicada.
- **Historial** de cada incidencia con responsable, fecha, estado anterior, estado nuevo y comentario.
- **Autenticación** con contraseñas cifradas (bcrypt) y tokens JWT; los permisos se comprueban en el backend.

## Tecnologías

| Componente | Tecnología |
|---|---|
| Aplicación cliente (Android, web y Windows) | Flutter y Dart |
| Servidor backend (API REST) | Node.js y Express 5 |
| Base de datos | MySQL 8 |
| Autenticación | JWT y bcrypt |
| Subida de imágenes | multer |
| Control de versiones y gestión | GitHub (Issues, Projects, ramas y Pull Requests) |

## Arquitectura

```mermaid
flowchart LR
    A["App Flutter<br/>Android · Web · Windows"] -->|"HTTP + JSON"| B["API REST<br/>Node.js + Express"]
    B -->|"mysql2"| C[("MySQL")]
    B -->|"archivos"| D["uploads/<br/>imágenes"]
```

La aplicación Flutter nunca se conecta directamente a la base de datos: todas las operaciones pasan por la API.

## Estructura del repositorio

```
aplicacion-mantenimiento-universitario/
├── frontend/              Aplicación Flutter
├── backend/
│   ├── src/
│   │   ├── config/        Conexión a MySQL (pool)
│   │   ├── controllers/   Lógica de cada endpoint
│   │   ├── middlewares/   Autenticación, roles, subida de archivos y errores
│   │   ├── models/        Consultas a la base de datos
│   │   ├── routes/        Definición de rutas
│   │   ├── services/      Reglas de negocio (transiciones de estado)
│   │   ├── validaciones/  Validación de datos de entrada
│   │   └── server.js
│   ├── uploads/           Imágenes subidas (se crea sola, no se sube a Git)
│   └── .env.example       Plantilla de variables de entorno
├── database/
│   ├── schema.sql         Creación de la base de datos y las tablas
│   ├── datos_prueba.sql   Usuario y operador de prueba
│   └── datos_categorias.sql  Categorías de ejemplo
└── docs/
    ├── api.md             Contrato de la API REST
    └── modelo-datos.md    Modelo entidad-relación y diccionario de datos
```

## Requisitos previos

| Herramienta | Versión |
|---|---|
| Git | Cualquier versión reciente |
| Node.js | 22 (probado con v22.14.0) |
| npm | 11 (probado con 11.11.0) |
| MySQL | 8.0.16 o superior (probado con 8.0.46); las restricciones `CHECK` solo se aplican desde la 8.0.16 |
| Flutter | **Pendiente:** indicar la versión |

## Instalación y ejecución

### 1. Clonar el repositorio

```bash
git clone https://github.com/Sistema-Mantenimiento-Universitario/aplicacion-mantenimiento-universitario.git
cd aplicacion-mantenimiento-universitario
```

### 2. Crear la base de datos

Desde la raíz del repositorio, ejecuta los scripts **en este orden**:

```bash
mysql -u root -p -e "source database/schema.sql"
mysql -u root -p -e "source database/datos_prueba.sql"
mysql -u root -p -e "source database/datos_categorias.sql"
```

Cada comando pide la contraseña de MySQL. Ejecuta cada script **una sola vez**: repetirlos duplica los datos de prueba.

> **Windows:** si `mysql` no se reconoce, usa la ruta completa del ejecutable (por ejemplo `& "C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe" -u root -p -e "source database/schema.sql"` en PowerShell) o agrega la carpeta `bin` de MySQL a la variable de entorno `PATH`.

### 3. Configurar y ejecutar el backend

```bash
cd backend
npm install
```

Copia la plantilla de variables de entorno y edítala con tus datos:

```bash
# Windows (PowerShell o CMD)
copy .env.example .env

# macOS, Linux o Git Bash
cp .env.example .env
```

| Variable | Descripción |
|---|---|
| `PORT` | Puerto del servidor (por defecto `3000`) |
| `DB_HOST` | Servidor de MySQL (por ejemplo `localhost`) |
| `DB_PORT` | Puerto de MySQL (por defecto `3306`) |
| `DB_USER` | Usuario de MySQL |
| `DB_PASSWORD` | Contraseña de MySQL |
| `DB_NAME` | Nombre de la base de datos (`mantenimiento_universitario`) |
| `JWT_SECRET` | Clave para firmar los tokens; usa una cadena larga y aleatoria |
| `JWT_EXPIRES_IN` | Duración de la sesión (`24h`) |

La lista actualizada de variables está siempre en `backend/.env.example`. El archivo `.env` **nunca se sube a GitHub**.

Inicia el servidor:

```bash
npm run dev     # desarrollo, con reinicio automático (nodemon)
npm start       # ejecución normal
```

En la consola debe aparecer `Servidor corriendo en http://localhost:3000` y `Conexión con MySQL exitosa`. Para comprobarlo, abre en el navegador:

- `http://localhost:3000/api/prueba`: confirma que el backend funciona.
- `http://localhost:3000/api/prueba/db`: confirma la conexión con la base de datos.

### 4. Usuarios de prueba

Solo para desarrollo:

| Rol | Correo | Contraseña |
|---|---|---|
| Usuario | `usuario@uaa.mx` | `Usuario123` |
| Operador | `operador@uaa.mx` | `Operador123` |

### 5. Ejecutar la aplicación Flutter

> **Pendiente:** completar los comandos para instalar dependencias y ejecutar la app en Android, web y Windows, y el archivo donde se configura la URL del backend.

## API REST

Todas las rutas llevan el prefijo `/api`, excepto las imágenes, que se sirven en `/uploads`. Los endpoints protegidos exigen el encabezado `Authorization: Bearer <token>`. El detalle de cada endpoint (cuerpo de la petición, ejemplos de respuesta y errores) está en [`docs/api.md`](docs/api.md).

| Método | Ruta | Rol requerido |
|---|---|---|
| POST | `/api/auth/login` | Público |
| GET | `/api/auth/perfil` | Usuario, operador |
| GET | `/api/categorias` | Usuario, operador |
| POST | `/api/categorias` | Operador |
| PUT | `/api/categorias/:id` | Operador |
| POST | `/api/incidencias` | Usuario, operador |
| GET | `/api/incidencias` | Usuario (las suyas), operador (todas) |
| GET | `/api/incidencias/resumen` | Usuario, operador |
| GET | `/api/incidencias/:id` | Usuario (creador), operador |
| PUT | `/api/incidencias/:id` | Usuario (creador, solo si está pendiente) |
| DELETE | `/api/incidencias/:id` | Usuario (creador), operador (cancela una pendiente) |
| PATCH | `/api/incidencias/:id/estado` | Operador |
| GET | `/api/incidencias/:id/historial` | Usuario (creador), operador |
| GET | `/api/incidencias/:id/evidencias` | Usuario (creador), operador |
| POST | `/api/incidencias/:id/evidencias` | Usuario (creador), operador |

## Modelo de datos

La base tiene cinco tablas relacionadas: `usuarios`, `categorias`, `incidencias`, `evidencias` e `historial`. El diagrama entidad-relación, el diccionario de datos y las reglas de integridad están en [`docs/modelo-datos.md`](docs/modelo-datos.md).

## Despliegue

> **Pendiente:** se completará al publicar el sistema.

| Componente | Enlace |
|---|---|
| Backend (API) | Pendiente |
| Versión web | Pendiente |
| APK de Android | Pendiente |

## Flujo de trabajo en GitHub

- Las actividades se registran como **Issues** y se organizan en un tablero de **GitHub Projects** (Pendiente, En proceso, En revisión, Terminado).
- No se trabaja directamente sobre `main`: cada Issue se desarrolla en una rama (`feature/...` o `fix/...`).
- Los cambios se integran mediante **Pull Requests**, que siempre revisa otro integrante del equipo.

## Documentación

- [Contrato de la API REST](docs/api.md)
- [Modelo de datos](docs/modelo-datos.md)