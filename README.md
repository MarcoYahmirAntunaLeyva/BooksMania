# BooksMania — Biblioteca digital

BooksMania es un sistema de biblioteca digital que permite consultar un catálogo de libros, solicitar préstamos y administrar usuarios, libros y solicitudes desde una aplicación Flutter. El sistema está dividido en un cliente multiplataforma y una API REST protegida con autenticación por tokens.

## Resumen

BooksMania integra una aplicación cliente desarrollada en Flutter, una API backend y una base de datos MySQL. El proyecto incluye configuración de desarrollo, cuentas demo y pruebas para validar ambos componentes.

## Diagrama de arquitectura

```mermaid
flowchart LR
    U[Usuario] --> F[Aplicación Flutter]
    F -->|HTTP · puerto 3333| A[API backend]
    A -->|consultas| D[(MySQL<br/>digital_library)]
```

## Objetivos

- Centralizar el catálogo de libros en una aplicación accesible.
- Permitir que los estudiantes consulten libros, soliciten préstamos y revisen su historial.
- Proporcionar a los administradores herramientas para gestionar usuarios, libros, préstamos y solicitudes.
- Integrar la búsqueda de Open Library para importar títulos al catálogo.
- Separar la interfaz, la lógica de negocio y la persistencia de datos.

## Integrantes y contribuciones

Los nombres se obtuvieron del historial de contribuciones del repositorio:

| Integrante | Responsabilidades y contribuciones |
|---|---|
| Marco Yahmir Antuna Leyva | Desarrollo principal de la API con AdonisJS y TypeScript; rutas, controladores, modelos, migraciones, autenticación, autorización por roles, préstamos e integración con Open Library; desarrollo e integración de la interfaz Flutter; pruebas y configuración. Rol adicional: tester. |
| Mario Alberto Lira Zamora | Contribuciones al desarrollo del sistema, revisión y apoyo en la implementación de funcionalidades. |
| Sebastian Di Luca  | Tester y analista de calidad; ejecución de pruebas, validación del funcionamiento general y reporte de incidencias y Documentador general del proyecto. |
| David Jeshua Ramirez Jimenez | Tester y analista de calidad; revisión de funcionalidades, comprobación de flujos de usuario y apoyo en la validación del sistema. |
| Fernando Jose Chavez Medina | Tester y analista de calidad; ejecución de pruebas, revisión de funcionalidades, validación de flujos de usuario y reporte de incidencias. |

> Si el equipo académico utiliza nombres oficiales distintos a los registrados en Git, actualiza esta tabla antes de entregar.

## Tecnologías utilizadas

- **Frontend:** Flutter, Dart, Material 3 y `http`.
- **Backend:** Node.js, TypeScript y AdonisJS 6.
- **Persistencia:** AdonisJS Lucid, MySQL y `mysql2`.
- **Autenticación:** AdonisJS Auth con tokens de acceso.
- **Integración externa:** Open Library API.
- **Pruebas y calidad:** Japa, Flutter Test, TypeScript, ESLint y Prettier.
- **Versionamiento:** Git.

## Arquitectura y estructura

El proyecto usa una arquitectura cliente-servidor: Flutter consume la API HTTP; la API valida peticiones, aplica autenticación y roles, ejecuta la lógica de negocio y persiste la información en MySQL.

```text
BooksMania/
├── digital_library/                 # Aplicación Flutter
│   ├── lib/main.dart                 # Punto de entrada
│   ├── lib/core/api.dart              # Cliente HTTP y sesión
│   ├── lib/features/library_page.dart# Pantallas y flujo principal
│   └── test/                          # Pruebas del frontend
├── digital_library_api/              # API REST AdonisJS
│   ├── app/controllers/              # Controladores HTTP
│   ├── app/models/                   # Modelos Lucid
│   ├── app/services/                 # Préstamos y Open Library
│   ├── app/middleware/               # Auth, JSON y bindings
│   ├── app/validators/               # Validación de entradas
│   ├── database/migrations/          # Esquema MySQL
│   ├── database/seeders/             # Datos demo
│   ├── start/routes.ts                # Rutas /api
│   └── tests/                         # Pruebas de API
└── README.md
```

## Funcionalidades principales

### Estudiantes

- Registro, inicio y cierre de sesión.
- Consulta y búsqueda del catálogo local y de Open Library.
- Solicitud de alta de libros, préstamos y devoluciones.
- Historial de préstamos y estados de solicitudes.
- Actualización y eliminación del perfil.

### Administradores

- Alta, edición e importación de libros.
- Aprobación y rechazo de solicitudes de libros.
- Aprobación, rechazo y seguimiento de préstamos.
- Administración de usuarios y roles.
- Panel general de la biblioteca.

## Requisitos

- Node.js y npm.
- MySQL 8 o compatible.
- Flutter con Dart `^3.13.0`.
- Navegador compatible, emulador o dispositivo Android.

## Instalación y configuración

### 1. Base de datos

```sql
CREATE DATABASE IF NOT EXISTS digital_library
  CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

CREATE USER IF NOT EXISTS 'library_user'@'localhost' IDENTIFIED BY 'Books1';
CREATE USER IF NOT EXISTS 'library_user'@'%' IDENTIFIED BY 'Books1';
GRANT ALL PRIVILEGES ON digital_library.* TO 'library_user'@'localhost';
GRANT ALL PRIVILEGES ON digital_library.* TO 'library_user'@'%';
FLUSH PRIVILEGES;
```

### 2. Backend

```bash
cd digital_library_api
npm install
cp .env.example .env
```

Configura `.env`:

```env
TZ=UTC
PORT=3333
HOST=0.0.0.0
LOG_LEVEL=info
NODE_ENV=development
APP_KEY=
DB_HOST=127.0.0.1
DB_PORT=3306
DB_USER=library_user
DB_PASSWORD=Books1
DB_DATABASE=digital_library
```

Después genera la clave, migra la base y levanta la API:

```bash
node ace generate:key
node ace migration:fresh --seed
npm run dev
```

La API queda en `http://localhost:3333`. `migration:fresh` borra y recrea las tablas; úsalo solo en desarrollo. Para conservar datos usa `node ace migration:run`.

### 3. Frontend

```bash
cd digital_library
flutter pub get
flutter run -d chrome --web-port=8080
```

La aplicación web queda en `http://localhost:8080`. En el emulador Android:

```bash
flutter run --dart-define=API_URL=http://10.0.2.2:3333/api
```

## Cuentas demo

| Rol | Correo | Contraseña |
|---|---|---|
| Administrador | `admin@library.test` | `DemoAdmin123!` |
| Estudiante | `student@library.test` | `DemoStudent123!` |

## Configuración de la base de datos

El esquema incluye `users`, `auth_access_tokens`, `books`, `loans` y `book_requests`. Un usuario puede tener varios préstamos y solicitudes; un libro puede aparecer en varios préstamos. Los préstamos usan `pending`, `approved`, `rejected` y `returned`; las solicitudes usan `pending`, `approved` y `rejected`.

Las migraciones están en `digital_library_api/database/migrations` y los datos iniciales en `digital_library_api/database/seeders/demo_seeder.ts`.

## API REST

URL base: `http://localhost:3333/api`. Las rutas protegidas requieren el token de inicio de sesión.

| Método | Endpoint | Descripción |
|---|---|---|
| POST | `/auth/register` | Registrar estudiante |
| POST | `/auth/login` | Iniciar sesión |
| POST | `/auth/logout` | Cerrar sesión |
| GET/PATCH/DELETE | `/users/me` | Consultar, editar o eliminar perfil |
| GET | `/books` | Listar libros |
| GET | `/books/:id` | Consultar un libro |
| POST/PATCH | `/books`, `/books/:id` | Crear o editar libro (admin) |
| GET | `/external-books/search?q=...` | Buscar en Open Library |
| POST | `/books/import` | Importar libro externo (admin) |
| POST | `/book-requests` | Solicitar libro |
| GET | `/book-requests/me` | Solicitudes propias |
| GET | `/book-requests` | Solicitudes (admin) |
| PATCH | `/book-requests/:id/approve` | Aprobar solicitud |
| PATCH | `/book-requests/:id/reject` | Rechazar solicitud |
| POST | `/loans` | Solicitar préstamo |
| GET | `/loans/me` | Historial propio |
| GET | `/loans` | Préstamos (admin) |
| PATCH | `/loans/:id/approve` | Aprobar préstamo |
| PATCH | `/loans/:id/reject` | Rechazar préstamo |
| POST | `/loans/:id/return` | Registrar devolución |
| GET | `/users` | Listar usuarios (admin) |
| PATCH/DELETE | `/users/:id` | Editar o eliminar usuario (admin) |
| GET | `/dashboard` | Indicadores del sistema |

## Capturas de la aplicación funcionando

Para cumplir la evidencia visual, toma capturas con ambos servicios ejecutándose y guárdalas en `docs/screenshots/`:

```text
docs/screenshots/login.png
docs/screenshots/catalog.png
docs/screenshots/loans.png
docs/screenshots/admin-dashboard.png
docs/screenshots/open-library-search.png
```

Inclúyelas aquí con Markdown:

```markdown
![Inicio de sesión](docs/screenshots/login.png)
![Catálogo](docs/screenshots/catalog.png)
![Préstamos](docs/screenshots/loans.png)
![Panel de administración](docs/screenshots/admin-dashboard.png)
![Búsqueda en Open Library](docs/screenshots/open-library-search.png)
```

Actualmente el repositorio solo contiene el favicon; no se agregan imágenes ficticias como evidencia de ejecución.

## Pruebas y verificación

Las pruebas deben ejecutarse con MySQL encendido, las migraciones aplicadas y la API disponible cuando corresponda.

```bash
# Backend
cd digital_library_api
npm run typecheck
npm test

# Frontend
cd ../digital_library
flutter analyze
flutter test
```

El backend contiene pruebas funcionales y unitarias en `digital_library_api/tests/`; el frontend contiene pruebas en `digital_library/test/`. `npm run typecheck` valida los tipos de TypeScript, `npm test` ejecuta la suite de AdonisJS, `flutter analyze` revisa el código Dart y `flutter test` ejecuta las pruebas de widgets y API.

## Conclusiones

BooksMania cumple el objetivo de ofrecer una biblioteca digital con separación entre frontend, backend y base de datos. La API REST centraliza autenticación, reglas de negocio y persistencia; Flutter ofrece una interfaz reutilizable para web y móvil; y Open Library amplía el catálogo. El control de roles diferencia las operaciones de estudiantes y administradores.

Como trabajo futuro se pueden añadir paginación, filtros avanzados, notificaciones de vencimiento, despliegue productivo y gestión segura de secretos.
