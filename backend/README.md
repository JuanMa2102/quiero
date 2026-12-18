# Vendo Backend (FastAPI + Alembic)

API compartida multi-tenant (por empresa) y multi-tienda para **Vendo**, diseñada para operar con clientes Flutter *offline-first*.

## Requisitos

- Python 3.12+
- PostgreSQL en producción (SQLite soportado para desarrollo y pruebas)

## Configuración rápida

```bash
cd backend
cp .env.example .env
# Edita .env y define JWT_SECRET_KEY (>= 32 caracteres) y DATABASE_URL
.venv/bin/alembic upgrade head
.venv/bin/uvicorn app.main:app --host 127.0.0.1 --port 8000 --reload
```

## Despliegue de Quiero con Neon y Koyeb

Flutter se conecta por HTTPS a FastAPI en Koyeb. FastAPI se conecta a Neon mediante PostgreSQL y TLS. Las tablas y los datos sincronizados viven en Neon.

1. En [Neon](https://console.neon.tech), abre el proyecto de Quiero y copia la URL desde **Connect**, con **Connection pooling** desactivado. Conserva los parámetros TLS de la URL. El backend acepta directamente el formato `postgresql://` que entrega Neon.
2. En [Koyeb](https://app.koyeb.com), crea los secretos `quiero-database-url` y `quiero-jwt-secret`. El primero recibe la URL de Neon y el segundo una clave aleatoria de al menos 32 caracteres. Conserva la misma clave JWT entre despliegues para mantener válidos los tokens vigentes.
3. Crea un **Web Service** con Docker, puerto HTTP `8000` y ruta `/`. Selecciona la instancia **Free** y la región **Washington, D.C.** si Neon está en el este de EE. UU. Para un repo en GitHub, indica `backend` en **Work directory** y configura estas variables:

   | Variable | Valor |
   | --- | --- |
   | `APP_ENV` | `production` |
   | `PORT` | `8000` |
   | `DATABASE_URL` | `{{secret.quiero-database-url}}` |
   | `JWT_SECRET_KEY` | `{{secret.quiero-jwt-secret}}` |

4. El contenedor ejecuta `alembic upgrade head` antes de iniciar Uvicorn. Comprueba `GET /health` para el proceso y `GET /ready` para una consulta real a Neon. Usa `/health` en el chequeo HTTP de Koyeb.

### Desplegar desde el directorio local

Con la [CLI de Koyeb](https://www.koyeb.com/docs/build-and-deploy/cli/installation) autenticada y los secretos creados, ejecuta esto desde la raíz del proyecto en PowerShell. La carpeta temporal contiene únicamente los archivos de compilación y código del backend.

```powershell
$deployDir = Join-Path ([IO.Path]::GetTempPath()) ('quiero-koyeb-' + [guid]::NewGuid())
New-Item -ItemType Directory -Path $deployDir | Out-Null
Copy-Item -Recurse -LiteralPath @('backend/app','backend/alembic','backend/alembic.ini','backend/requirements.txt','backend/Dockerfile','backend/.dockerignore') -Destination $deployDir
koyeb deploy $deployDir quiero/api --archive-builder docker --instance-type free --regions was --ports 8000:http --routes /:8000 --env APP_ENV=production --env PORT=8000 --env 'DATABASE_URL={{secret.quiero-database-url}}' --env 'JWT_SECRET_KEY={{secret.quiero-jwt-secret}}'
```

La URL pública aparece en Koyeb. Con esa URL, inicia la app desde `mobile`:

```powershell
flutter run --dart-define=VENDO_API_URL=https://TU-DOMINIO.koyeb.app
```

El primer despliegue sobre una base nueva crea el esquema vacío. Si ya usaste el SQLite local con datos que quieres conservar, la importación es un paso aparte. Sincroniza primero los cambios pendientes contra su servidor original y valida una copia de esos datos antes de cambiar la app de servidor.

## Migraciones con Alembic

Crear una nueva migración tras modificar modelos ORM:

```bash
.venv/bin/alembic revision --autogenerate -m "descripcion"
.venv/bin/alembic upgrade head
```

## Pruebas automatizadas

```bash
.venv/bin/pytest -v
```

## Endpoints iniciales

- `GET /health`
- `GET /ready`
- `POST /api/v1/auth/register-company` — crea usuario, empresa y tienda inicial.
- `POST /api/v1/auth/register-invite` — crea usuario y lo une a una empresa/tiendas mediante liga de invitación.
- `POST /api/v1/auth/login`, `POST /api/v1/auth/refresh`, `POST /api/v1/auth/logout`, `POST /api/v1/auth/logout-all`, `GET /api/v1/auth/me`
- `GET /api/v1/company`, `GET/POST /api/v1/company/stores`, `POST /api/v1/company/stores/{store_id}/members`, `GET /api/v1/company/members`, `DELETE /api/v1/company/members/{user_id}`
- `POST/GET /api/v1/invitations`, `GET /api/v1/invitations/{token}/preview`, `POST /api/v1/invitations/{invitation_id}/revoke`
- `GET/POST /api/v1/stores/{store_id}/categories`, `PATCH/DELETE /api/v1/stores/{store_id}/categories/{category_id}`
- `GET/POST /api/v1/stores/{store_id}/products`, `GET/PATCH /api/v1/stores/{store_id}/products/{product_id}`, `POST /api/v1/stores/{store_id}/products/{product_id}/deactivate`
- `GET /api/v1/stores/{store_id}/sync/pull`, `POST /api/v1/stores/{store_id}/sync/push`

