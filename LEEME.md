# Digital Library — versión corregida

Descomprime ENCIMA de tus carpetas `digital_library` y `digital_library_api`
(reemplaza archivos; tus `node_modules` y `.dart_tool` no se tocan).

## 1) Base de datos (una sola vez, si aún no existe)
```sql
CREATE DATABASE IF NOT EXISTS digital_library;
CREATE USER IF NOT EXISTS 'library_user'@'localhost' IDENTIFIED BY 'Books1';
GRANT ALL PRIVILEGES ON digital_library.* TO 'library_user'@'localhost';
FLUSH PRIVILEGES;
```

## 2) Backend  (carpeta digital_library_api)
```bash
npm install
node ace migration:fresh --seed     # recrea tablas y carga datos demo
node ace serve --hmr                # http://localhost:3333
```
(`migration:fresh` BORRA las tablas y las recrea; úsalo solo con tu BD de práctica.)

## 3) Flutter  (carpeta digital_library)
```bash
flutter pub get
flutter run -d chrome --web-port=8080
# Emulador Android (ahora detecta 10.0.2.2 solo; o forzar):
flutter run --dart-define=API_URL=http://10.0.2.2:3333/api
```

## Cuentas demo
- Admin:      admin@library.test   / DemoAdmin123!
- Estudiante: student@library.test / DemoStudent123!

## Verificación
```bash
node ace test        # backend
flutter analyze
flutter test
```
