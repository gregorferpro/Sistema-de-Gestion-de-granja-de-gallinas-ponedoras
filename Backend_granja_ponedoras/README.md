# Backend Granja Ponedoras

API REST con Django + DRF + PostgreSQL para Avicola Santiaguito.

## 1) Requisitos

- Python 3.11+
- PostgreSQL

## 2) Instalacion local

```bash
python -m venv venv
venv\Scripts\activate
pip install -r requirements.txt
copy .env.example .env
```

## 3) Variables de entorno

Configura en `.env`:

```env
SECRET_KEY=
DEBUG=True
ALLOWED_HOSTS=localhost,127.0.0.1
DATABASE_URL=
DB_NAME=granja_ponedoras_db
DB_USER=postgres
DB_PASSWORD=
DB_HOST=localhost
DB_PORT=5432
CORS_ALLOWED_ORIGINS=http://localhost:5173,http://127.0.0.1:5173
FRONTEND_BASE_URL=http://localhost:5173

GOOGLE_CLIENT_ID=
GOOGLE_CLIENT_SECRET=

EMAIL_HOST=smtp.gmail.com
EMAIL_PORT=587
EMAIL_HOST_USER=
EMAIL_HOST_PASSWORD=
EMAIL_USE_TLS=True
EMAIL_USE_SSL=False
DEFAULT_FROM_EMAIL=no-reply@avicola-santiaguito.local
```

## 4) Migraciones y arranque

```bash
python manage.py makemigrations
python manage.py migrate
python manage.py seed_data
python manage.py check
python manage.py runserver
```

`seed_data` restablece credenciales de desarrollo en cada ejecución:

- `admin / admin123` (SUPERUSER)
- `operador / operador123` (OPERATOR)
- `cliente / cliente123` (CLIENT)

Swagger: `http://127.0.0.1:8000/api/docs/`

## 5) Auth y endpoints clave

- Login JWT: `POST /api/auth/login/`
- Me: `GET /api/auth/me/`
- Refresh: `POST /api/auth/refresh/`
- Google login: `POST /api/auth/google/`
- Password reset request: `POST /api/auth/password-reset/`
- Password reset confirm: `POST /api/auth/password-reset-confirm/`
- Usuarios: `/api/users/`
- Clientes: `/api/clients/`
- Pedidos: `/api/orders/`
- Inventario huevos: `GET /api/inventory/egg-inventory/`
- Comentarios publicos: `GET/POST /api/public/testimonials/`
- Dashboard: `GET /api/dashboard/summary/`

## 6) Flujo Google Login

1. Frontend obtiene `id_token` de Google.
2. Envía `POST /api/auth/google/` con `{ "id_token": "..." }`.
3. Backend valida token con `GOOGLE_CLIENT_ID`.
4. Si usuario no existe: crea `User` (role `CLIENT`) y `Client`.
5. Devuelve `access`, `refresh` y `user`.

## 7) Recuperacion de contrasena

1. `POST /api/auth/password-reset/` con email.
2. Respuesta siempre generica por seguridad.
3. Si existe usuario, backend genera `uid/token` y envía correo.
4. En desarrollo (`DEBUG=True`) el email sale en consola por `console email backend`.
5. Frontend usa link `/reset-password?uid=...&token=...`.

## 8) Despliegue en Render

`render.yaml` ya incluye:

- `buildCommand`: instala dependencias, `collectstatic`, `migrate`
- `startCommand`: `gunicorn config.wsgi:application`
- `DATABASE_URL` desde Render DB

Variables minimas en Render:

- `SECRET_KEY`
- `DEBUG=False`
- `ALLOWED_HOSTS`
- `CORS_ALLOWED_ORIGINS`
- `DATABASE_URL`
- `GOOGLE_CLIENT_ID`
- `EMAIL_*` (si no usaras solo consola)
