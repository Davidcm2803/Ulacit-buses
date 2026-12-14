# 506Tracker

Plataforma web de consulta de rutas de transporte público y compra de tiquetes para Costa Rica. Construida con **React + Vite** en el frontend, **Python + FastAPI + Mangum** en el backend sobre **AWS Lambda + API Gateway**, **MongoDB Atlas** como base de datos, **Firebase Auth** para autenticación y **Stripe** para pagos.

---

## Arquitectura en AWS

| Capa | Servicio / Tecnología | Detalle |
| --- | --- | --- |
| **Frontend** | **AWS Amplify Hosting** (React 19 + Vite) | Despliegue desde Git mediante [`amplify.yml`](amplify.yml) |
| **API HTTP** | **AWS API Gateway (HTTP API v2)** | `506tracker-dev-api` (`ANY /api`, `ANY /api/{proxy+}`) |
| **Backend** | **AWS Lambda** (Python 3.11 + FastAPI + Mangum) | `506tracker-dev-backend`, handler `app.aws.lambda_handler.handler` |
| **Base de Datos** | **MongoDB Atlas** | Clúster existente (`506trackerdb`), colecciones `rutas`, `paradas`, `usuarios`, `tickets`, `historial` |
| **Autenticación** | **Firebase Auth + Firebase Admin SDK** | Login por correo y Google + verificación de JWT en FastAPI |
| **Pagos** | **Stripe** | PaymentIntents en modo prueba (`crc`) |
| **Logs** | **Amazon CloudWatch Logs** | Retención de 30 días |

---

## Desarrollo Local

### Backend (Python + FastAPI)
1. Crea `backend/.env` tomando como guía [`backend/.env.example`](backend/.env.example).
2. Instala dependencias y levanta el servidor local:
   ```bash
   cd backend
   python -m venv .venv
   .\.venv\Scripts\Activate.ps1
   pip install -r requirements.txt
   uvicorn app.app:app --reload --port 8000
   ```
3. Verifica `http://127.0.0.1:8000/api/health`.

### Frontend (React + Vite)
1. Crea `frontend/.env` tomando como guía [`frontend/.env.example`](frontend/.env.example).
2. Instala dependencias y ejecuta Vite:
   ```bash
   cd frontend
   npm ci
   npm run dev
   ```

---

## Despliegue en AWS Amplify Hosting + AWS Lambda

### 1. Frontend en AWS Amplify Hosting
1. Conecta este repositorio en **AWS Amplify Console** -> **Create new app** y selecciona la rama (`Test` o `main`).
2. Amplify usará automáticamente [`amplify.yml`](amplify.yml) (`cd frontend && npm ci && npm run build`, artifact `frontend/dist`).
3. Configura en **Environment variables** de Amplify:
   - `VITE_API_URL` (ejemplo: `https://hpb7hnjn25.execute-api.us-east-1.amazonaws.com/api`)
   - `VITE_ORS_API_KEY`
   - `VITE_STRIPE_PUBLISHABLE_KEY`
   - `VITE_FIREBASE_API_KEY`
   - `VITE_FIREBASE_AUTH_DOMAIN`
   - `VITE_FIREBASE_PROJECT_ID`
   - `VITE_FIREBASE_STORAGE_BUCKET`
   - `VITE_FIREBASE_MESSAGING_SENDER_ID`
   - `VITE_FIREBASE_APP_ID`
4. En **Hosting -> Rewrites and redirects**, agrega la regla para SPA (React Router):
   - **Source address**: `</^[^.]+$|\.(?!(css|gif|ico|jpg|jpeg|js|mjs|png|svg|txt|webp|woff|woff2|ttf|map|json)$)([^.]+$)/>`
   - **Target address**: `/index.html`
   - **Type**: `200 (Rewrite)`
5. Agrega el dominio generado (`https://<branch>.<app-id>.amplifyapp.com`) en:
   - **Firebase Console -> Authentication -> Settings -> Authorized domains** (para el login con Google).
   - **API Gateway HTTP API (`hpb7hnjn25`) -> CORS -> `AllowOrigins`** (FastAPI ya acepta `*.amplifyapp.com` automáticamente vía `CORS_ORIGIN_REGEX`).

### 2. Backend en AWS Lambda
1. Empaqueta el backend para Linux `python3.11`:
   ```powershell
   .\backend\scripts\package_lambda.ps1
   ```
2. Sube el ZIP a la función existente `506tracker-dev-backend` (vía S3 bucket `506tracker-dev-lambda-deploys` si supera 50 MB):
   ```powershell
   aws s3 cp backend\lambda_package.zip s3://506tracker-dev-lambda-deploys/lambda_package.zip
   aws lambda update-function-code --function-name 506tracker-dev-backend --s3-bucket 506tracker-dev-lambda-deploys --s3-key lambda_package.zip
   ```

---

*Grupo 03 — Arquitectura en la Nube*
