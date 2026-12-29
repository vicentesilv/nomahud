# Nomahud

Plataforma integral de gestión para nómadas digitales y profesionales independientes. Centraliza en un solo espacio proyectos colaborativos, tareas (Kanban y calendario), clientes, finanzas multimoneda, registro de tiempo, planificación de viajes con control de presupuesto y gestión/edición de documentos ofimáticos, disponible tanto en **Web** como en **Android (Capacitor)**.

---

## Tabla de Contenidos

- [Características Principales](#características-principales)
- [Stack Tecnológico](#stack-tecnológico)
- [Arquitectura del Repositorio](#arquitectura-del-repositorio)
- [Requisitos Previos](#requisitos-previos)
- [Variables de Entorno](#variables-de-entorno)
- [Inicio Rápido con Docker](#inicio-rápido-con-docker)
- [Ejecución Local (Sin Docker)](#ejecución-local-sin-docker)
- [Aplicación Móvil (Android con Capacitor)](#aplicación-móvil-android-con-capacitor)
- [Pruebas y Calidad de Código](#pruebas-y-calidad-de-código)
- [Despliegue](#despliegue)
- [Documentación Adicional](#documentación-adicional)

---

## Características Principales

- **Autenticación y Seguridad:**
  - Registro tradicional con verificación por correo, inicio de sesión con **Google OAuth 2.0** y recuperación de contraseña.
  - Sesiones con **JWT** + rotación automática de **Refresh Tokens** (30 días).
  - Sistema de **cuentas de invitado** con permisos acotados (`InvitadoInterceptor`) para colaborar en proyectos compartidos y opción de conversión a cuenta completa.
  - Cabeceras de seguridad con `helmet`, validación estricta de DTOs y *rate limiting* con `@nestjs/throttler`.
- **Proyectos Colaborativos y Tareas:**
  - Gestión de proyectos con estados, prioridades, fechas, moneda y ganancia estimada (genera automáticamente un ingreso financiero al completarse).
  - Invitaciones por correo con roles (`propietario`, `editor`, `lector`), administración de equipo y **enlaces públicos** de solo lectura.
  - Tablero **Kanban**, vista de lista y **Calendario**, con registro automático de tiempo al completar tareas.
- **Clientes, Tiempo y Reportes PDF:**
  - Directorio de clientes vinculado a proyectos y transacciones.
  - Temporizador integrado y registro manual de horas trabajadas.
  - Exportación de reportes ejecutivos de proyecto en **PDF** (`pdfkit`).
- **Finanzas Multimoneda y Divisas:**
  - Control de ingresos, gastos y balance con soporte para 9 divisas (`USD`, `EUR`, `ARS`, `BRL`, `MXN`, `COP`, `CLP`, `PEN`, `CRC`).
  - Conversión automática con tasas actualizadas diariamente y caché en memoria.
- **Viajes e Itinerarios:**
  - Planificación de viajes con validación de presupuesto disponible, control de costos por ítem de itinerario y registro automático de gasto al finalizar el viaje.
- **Gestor y Editor de Documentos en el Navegador:**
  - Subida y descarga segura (validación de extensiones, MIME y *magic bytes*) con almacenamiento en **AWS S3** (o compatible) y fallback automático a disco local.
  - Visor y **editor integrado en el navegador** para archivos de texto/CSV, documentos Word (`.docx`), hojas de cálculo Excel (`.xlsx`) y presentaciones PowerPoint (`.pptx`, incluyendo edición visual, diapositivas nuevas y modo presentación).
- **Notificaciones Automáticas:**
  - Recordatorios por correo de tareas próximas a vencer, alertas de presupuesto de viaje (≥ 80%) y resumen semanal de actividad.

---

## Stack Tecnológico

| Capa | Tecnologías |
|---|---|
| **Frontend Web** | React 19, TypeScript 6, Vite 8, React Router 7, Axios |
| **Ofimática en Cliente** | `mammoth` + `docx` (Word), `xlsx` (Excel), `jszip` + motor propio (PowerPoint), `dompurify` |
| **Móvil Nativo** | Capacitor 8 (`@capacitor/android`, Camera, Filesystem, Share, SplashScreen, StatusBar) |
| **Backend API** | NestJS 11, TypeScript 5.7, Passport + JWT, `class-validator`, `helmet`, `@nestjs/throttler`, `@nestjs/schedule` |
| **Base de Datos** | MySQL 8.0, TypeORM 0.3 (con migraciones) |
| **Correo y Archivos** | Brevo HTTP API / Nodemailer (SMTP), AWS SDK S3 (`@aws-sdk/client-s3`) / Disco local, `pdfkit` |
| **Testing** | Jest 30, `ts-jest`, Supertest (31 suites unitarias + 2 suites E2E) |
| **Infraestructura** | Docker & Docker Compose, Nginx, Netlify (Frontend), Railway (Backend) |

---

## Arquitectura del Repositorio

```text
nomahud/
├── backend/                  # API REST en NestJS 11
│   ├── src/
│   │   ├── auth/             # JWT, Refresh Tokens, Google OAuth, confirmación/recuperación
│   │   ├── usuarios/         # Gestión de cuenta propia y roles (normal / invitado)
│   │   ├── perfiles/         # Perfil profesional, skills, idiomas, avatar y preferencias
│   │   ├── proyectos/        # Proyectos, miembros, invitaciones y vista pública
│   │   ├── tareas/           # Tareas por proyecto y asignación
│   │   ├── clientes/         # CRUD de clientes
│   │   ├── finanzas/         # Ingresos, gastos y resúmenes multimoneda
│   │   ├── divisas/          # Tasas de cambio, conversión y caché
│   │   ├── tiempo/           # Registros de horas y resúmenes
│   │   ├── viajes/           # Viajes e ítems de itinerario
│   │   ├── documentos/       # Subida, reemplazo, validación y descarga de archivos
│   │   ├── reportes/         # Generación de reportes PDF por proyecto
│   │   ├── dashboard/        # Métricas consolidadas y actividad reciente
│   │   ├── notificaciones/   # Cron jobs de recordatorios, alertas y resumen semanal
│   │   ├── mail/             # Envío transaccional vía Brevo API o SMTP
│   │   ├── storage/          # Abstracción de almacenamiento S3 / sistema de archivos local
│   │   ├── salud/            # Endpoint de healthcheck (/salud)
│   │   ├── common/           # Decoradores, PaginacionDto, InvitadoInterceptor, jobs de limpieza
│   │   ├── migraciones/      # Migraciones de TypeORM
│   │   └── data-source.ts    # Configuración CLI de TypeORM
│   ├── test/                 # Pruebas E2E (app y flujo crítico)
│   ├── Dockerfile
│   ├── docker-compose.yml    # Compose standalone para backend + MySQL
│   └── railway.json          # Configuración de despliegue en Railway
├── frontend/                 # SPA en React 19 + Vite + Capacitor
│   ├── src/
│   │   ├── components/       # Layout, ProtectedRoute, Temporizador, EquipoProyecto, diálogos
│   │   ├── contexts/         # AuthContext, DivisaContext, ThemeContext
│   │   ├── pages/            # Vistas de Auth, Dashboard, Proyectos, Kanban, Calendario, VisorDocumentos, etc.
│   │   ├── services/         # Cliente Axios con refresh automático de sesión
│   │   └── utils/            # Helpers de Capacitor/plataforma, descarga de archivos y parser PPTX
│   ├── android/              # Proyecto nativo Android generado con Capacitor
│   ├── capacitor.config.ts
│   ├── Dockerfile            # Multi-stage (Vite dev / Build + Nginx prod)
│   └── nginx.conf
├── docker-compose.yml        # Orquestación completa (Frontend + Backend + MySQL 8 + MailDev)
├── netlify.toml              # Configuración de despliegue del frontend en Netlify
├── .env.example              # Plantilla de variables de entorno
└── resumen_back.md           # Documentación técnica detallada del backend
```

---

## Requisitos Previos

- **Con Docker (recomendado):** Docker Engine 24+ y Docker Compose v2+.
- **Sin Docker:**
  - Node.js **20+** y `npm`
  - MySQL **8.0+**
- **Para compilar Android (opcional):** Android Studio, JDK 17+ y Android SDK.

---

## Variables de Entorno

Copia el archivo de ejemplo en la raíz del proyecto antes de levantar los contenedores (o en `backend/.env` si ejecutas el backend fuera de Docker):

```bash
cp .env.example .env
```

### Variables Principales

| Variable | Requerida | Descripción | Valor por defecto / Ejemplo |
|---|---|---|---|
| `DB_HOST` | Sí | Host de MySQL (`mysql` en Docker, `127.0.0.1` en local) | `mysql` |
| `DB_PORT` | Sí | Puerto de MySQL | `3306` |
| `DB_USERNAME` | Sí | Usuario de MySQL | `root` |
| `DB_PASSWORD` | Sí | Contraseña de MySQL | `changeme` |
| `DB_NAME` | Sí | Nombre de la base de datos | `nomadhud` |
| `DB_SYNCHRONIZE` | No | Sincronización automática de entidades TypeORM (solo dev local) | `false` |
| `JWT_SECRET` | Sí | Clave secreta para firmar tokens JWT (mín. 32 caracteres) | `changeme-min-32-chars` |
| `JWT_EXPIRES_IN` | No | Tiempo de expiración del Access Token | `24h` |
| `FRONTEND_URL` | No | Origen(es) permitidos en CORS (admite lista separada por comas) y base de enlaces en correos | `http://localhost:3000` |
| `VITE_API_URL` | No | URL pública del backend consumida por el frontend | `http://localhost:3001` |

### Variables Opcionales (Correo, Google OAuth y S3)

| Variable | Descripción |
|---|---|
| `BREVO_API_KEY` | API Key de Brevo para envío de correos por HTTP (prioritario sobre SMTP). |
| `SMTP_HOST`, `SMTP_PORT`, `SMTP_USER`, `SMTP_PASS` | Configuración SMTP alternativa (p. ej. `maildev` en puerto `1025` o Gmail en `587`). |
| `MAIL_FROM` | Remitente de los correos (`noreply@nomahud.com`). |
| `GOOGLE_CLIENT_ID`, `GOOGLE_CLIENT_SECRET` | Credenciales OAuth 2.0 de Google Cloud Console. |
| `GOOGLE_CALLBACK_URL` | URL de retorno OAuth (`http://localhost:3001/auth/google/callback`). |
| `BACKEND_URL` | URL base del backend usada como respaldo para construir el callback de Google. |
| `S3_BUCKET`, `S3_REGION`, `S3_ACCESS_KEY`, `S3_SECRET_KEY`, `S3_ENDPOINT` | Configuración opcional para almacenar avatares y documentos en S3 o almacenamiento compatible (R2/MinIO). Si `S3_BUCKET` no se define, se usa `backend/uploads/`. |

---

## Inicio Rápido con Docker

Desde la raíz del proyecto:

```bash
cp .env.example .env
# Edita .env con contraseñas/secretos seguros
docker compose up -d --build
```

Servicios disponibles al levantar el entorno completo:

| Servicio | URL / Puerto Local | Descripción |
|---|---|---|
| **Frontend** | http://localhost:3000 | Aplicación web React (Vite HMR) |
| **Backend API** | http://localhost:3001 | API NestJS (`GET /salud` para verificar estado) |
| **MySQL 8.0** | `localhost:3308` | Base de datos expuesta al host (internamente `3306`) |
| **MailDev Web** | http://localhost:1080 | Bandeja web para inspeccionar correos en desarrollo (SMTP interno: `maildev:1025`) |

> **Nota sobre migraciones:** Con `DB_SYNCHRONIZE` desactivado, ejecuta las migraciones dentro del contenedor del backend la primera vez que inicialices la base de datos:
> ```bash
> docker exec -it nestjs-app npm run migration:run
> ```

---

## Ejecución Local (Sin Docker)

### 1. Backend

```bash
cd backend
npm install

# Configura tu archivo backend/.env apuntando a tu instancia local de MySQL
# Ejecuta las migraciones de base de datos:
npm run migration:run

# Inicia el servidor en modo desarrollo (puerto 3000 por defecto, o define PORT=3001)
PORT=3001 npm run start:dev
```

### 2. Frontend

```bash
cd frontend
cp .env.example .env
# Si corres fuera de Docker usando el proxy de Vite, descomenta en frontend/.env:
# VITE_PROXY_TARGET=http://localhost:3001

npm install
npm run dev
```

---

## Aplicación Móvil (Android con Capacitor)

El frontend está preparado para empaquetarse como aplicación nativa Android (`com.nomahud.app`):

```bash
cd frontend
npm run build
npx cap sync android
npx cap open android
```

En entorno nativo, si no se define `VITE_API_URL` en tiempo de compilación, el cliente HTTP utiliza automáticamente la URL pública del backend configurada como respaldo en `src/services/api.ts`.

---

## Pruebas y Calidad de Código

### Backend (`cd backend`)

```bash
# Ejecutar las 31 suites de pruebas unitarias
npm run test

# Ejecutar pruebas con reporte de cobertura
npm run test:cov

# Ejecutar pruebas End-to-End (app y flujo crítico)
npm run test:e2e

# Ejecutar toda la suite (unitarias + E2E)
npm run test:all

# Linter y formateo
npm run lint
npm run format
```

### Frontend (`cd frontend`)

```bash
# Verificación de tipos y build de producción
npm run build

# Linter ESLint
npm run lint
```

---

## Despliegue

- **Frontend (Netlify):** Configurado mediante [netlify.toml](netlify.toml) (`base = "frontend"`, `command = "npm run build"`, `publish = "dist"`), con redirección SPA a `/index.html`. Alternativamente, `frontend/Dockerfile` ofrece una etapa `production` con **Nginx** y proxy inverso `/api/`.
- **Backend (Railway / Docker):** Configurado con [backend/railway.json](backend/railway.json) (Railpack) y `backend/Dockerfile` multi-stage. En producción (`NODE_ENV=production`), TypeORM ejecuta automáticamente las migraciones pendientes al iniciar (`migrationsRun: true`).

---

## Documentación Adicional

Para consultar el detalle completo de endpoints, entidades, relaciones, migraciones, *cron jobs*, seguridad y arquitectura interna de la API, revisa **[resumen_back.md](resumen_back.md)**.
