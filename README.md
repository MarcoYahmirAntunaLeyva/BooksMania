# BooksMania (Digital Library)

## Resumen
BooksMania es una biblioteca digital con una aplicación cliente desarrollada en Flutter, una API backend y una base de datos MySQL. El proyecto incluye instrucciones para configurar la base de datos, iniciar ambos componentes y ejecutar las verificaciones, además de cuentas de demostración para explorar la aplicación.

## Diagrama de arquitectura
```mermaid
flowchart LR
    U[Usuario] --> F[Aplicación Flutter]
    F -->|HTTP · puerto 3333| A[API backend]
    A -->|consultas| D[(MySQL<br/>digital_library)]
```

## 1) Base de datos (MySQL, una sola vez si aún no existe)
Ejecuta estas sentencias en tu servidor MySQL local o dentro de tu contenedor Docker:
```sql
CREATE DATABASE IF NOT EXISTS digital_library
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

CREATE USER IF NOT EXISTS 'library_user'@'localhost' IDENTIFIED BY 'Books1';
CREATE USER IF NOT EXISTS 'library_user'@'%' IDENTIFIED BY 'Books1';

GRANT ALL PRIVILEGES ON digital_library.* TO 'library_user'@'localhost';
GRANT ALL PRIVILEGES ON digital_library.* TO 'library_user'@'%';
FLUSH PRIVILEGES;
```
> Se crea el usuario para `localhost` y `%` para evitar rechazos de conexión cuando MySQL corre en Docker.

## 2) Backend (carpeta `digital_library_api`)
```bash
cd digital_library_api
npm install
cp .env.example .env
```

Abre `digital_library_api/.env` y actualiza la conexión a MySQL para que coincida con el paso 1:
```env
DB_HOST=127.0.0.1
DB_PORT=3306
DB_USER=library_user
DB_PASSWORD=Books1
DB_DATABASE=digital_library
```

Después genera la clave de aplicación, crea las tablas con datos demo y levanta el servidor:
```bash
node ace generate:key
node ace migration:fresh --seed     # recrea tablas y carga datos demo
node ace serve --hmr                # http://localhost:3333
```
> `migration:fresh` **BORRA** todas las tablas y las recrea; úsalo solo en tu BD de práctica o en la primera instalación. Si ya tienes datos y solo agregaste migraciones nuevas, usa `node ace migration:run`.

## 3) Frontend Flutter (carpeta `digital_library`)
Requiere Flutter con Dart `^3.13.0`:
```bash
cd digital_library
flutter pub get
flutter run -d chrome --web-port=8080
```
Para emulador Android (detecta `http://10.0.2.2:3333/api` automáticamente, o puedes forzar la URL):
```bash
flutter run
# o indicando manualmente la URL de la API:
flutter run --dart-define=API_URL=http://10.0.2.2:3333/api
```

## Cuentas demo
- **Admin:**      `admin@library.test`   / `DemoAdmin123!`
- **Estudiante:** `student@library.test` / `DemoStudent123!`

## Verificación
En `digital_library_api` (con MySQL encendido y migrado):
```bash
npm run typecheck
node ace test
```

En `digital_library`:
```bash
flutter analyze
flutter test
```
