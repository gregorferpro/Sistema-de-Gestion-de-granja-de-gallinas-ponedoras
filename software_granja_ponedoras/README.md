# Frontend Flutter Web - Avicola Santiaguito

## 1) Requisitos

- Flutter estable
- Chrome
- Backend Django corriendo

## 2) Dependencias

```bash
flutter pub get
```

## 2.1) Backend obligatorio

Antes de correr Flutter, inicia el backend en `http://127.0.0.1:8000`:

```bash
cd ../Backend_granja_ponedoras
python -m venv .venv
.\.venv\Scripts\python -m pip install -r requirements.txt
.\.venv\Scripts\python manage.py migrate
.\.venv\Scripts\python manage.py seed_data
.\.venv\Scripts\python manage.py runserver 127.0.0.1:8000
```

## 3) Variables (dart-define)

El frontend usa `String.fromEnvironment` para:

- `API_BASE_URL`
- `GOOGLE_WEB_CLIENT_ID`
- `GOOGLE_MAPS_API_KEY` (opcional para pipelines; el mapa web usa `web/index.html`)

Ejemplo local:

```bash
flutter run -d chrome ^
  --web-port=55005 ^
  --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/ ^
  --dart-define=GOOGLE_WEB_CLIENT_ID=tu-google-web-client-id.apps.googleusercontent.com ^
  --dart-define=GOOGLE_MAPS_API_KEY=tu-google-maps-key
```

Si prefieres `web-server`:

```bash
flutter run -d web-server --web-port 55005 --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/
```

## 4) Google Login (web)

1. Configura OAuth Web Client en Google Cloud.
2. Usa el mismo valor en `GOOGLE_WEB_CLIENT_ID`.
3. Agrega origen autorizado (ej: `http://localhost:55005`).
4. Prueba boton `Continuar con Google`.

## 5) Google Maps

1. Habilita Maps JavaScript API en Google Cloud.
2. Configura restriccion de origen HTTP.
3. En `web/index.html`, reemplaza esta linea:

```html
<script src="https://maps.googleapis.com/maps/api/js?key=YOUR_GOOGLE_MAPS_API_KEY"></script>
```

por tu clave real:

```html
<script src="https://maps.googleapis.com/maps/api/js?key=TU_GOOGLE_MAPS_API_KEY_REAL"></script>
```

4. Pantalla cliente: `Pedidos -> Seleccionar en mapa`.
5. Si el mapa falla, aparece fallback y puedes continuar con direccion manual.

Mensaje de fallback esperado:
`No se pudo cargar el mapa. Ingresa la direccion manualmente`

## 6) Flujo de auth y sesion

- Login normal: `POST /api/auth/login/`
- Login Google: `POST /api/auth/google/`
- Sesion persistente con `access_token` y `refresh_token`
- Verificacion al recargar: `GET /api/auth/me/`
- Logout limpia sesion y bloquea rutas protegidas

Redireccion por rol:

- `SUPERUSER -> /admin`
- `OPERATOR -> /operator`
- `CLIENT -> /client`

## 7) Comandos utiles

```bash
flutter analyze
flutter run -d chrome --web-port=55005
flutter build web
```

Si usas VS Code, ejecuta la configuracion `Flutter Web (Chrome 55005)` para usar siempre el mismo puerto.

## 8) Despliegue en Render (Static Site)

1. Build command:

```bash
flutter build web --release --dart-define=API_BASE_URL=https://tu-backend.onrender.com/api/
```

2. Publish directory: `build/web`
3. Asegura que CORS del backend incluya el dominio del frontend en Render.
