# Resumen Técnico del Backend — Nomahud

## Stack Tecnológico

| Componente | Tecnología |
|---|---|
| Framework | **NestJS 11.x** (TypeScript 5.7) |
| Base de datos | **MySQL 8.0** (`mysql2`) con **TypeORM 0.3.x** y migraciones |
| Autenticación | JWT (`@nestjs/jwt` + `passport-jwt`), Refresh Tokens rotativos y **Google OAuth 2.0** |
| Seguridad HTTP | `helmet` + Rate Limiting global y por ruta (`@nestjs/throttler`) |
| Validación | `class-validator` + `class-transformer` (`ValidationPipe` global) |
| Envío de emails | **Brevo HTTP API** (primario) + `nodemailer` SMTP (respaldo) |
| Almacenamiento | **AWS S3** (`@aws-sdk/client-s3` o compatible) con fallback a disco local (`uploads/`) |
| Reportes PDF | `pdfkit` |
| Tareas programadas | `@nestjs/schedule` (limpieza de tokens, tasas de cambio y notificaciones) |
| Testing | **Jest 30.x** + `ts-jest` + `supertest` |
| Contenedores y Deploy | Docker + Docker Compose + Railway (`railway.json`) |

---

## Estructura del Proyecto

```text
backend/
├── src/
│   ├── main.ts                    # Punto de entrada (Helmet, CORS dinámico, ValidationPipe)
│   ├── app.module.ts              # Módulo raíz, TypeORM, ThrottlerGuard e InvitadoInterceptor
│   ├── app.controller.ts          # Endpoint raíz (/)
│   ├── app.service.ts             # Servicio raíz
│   ├── data-source.ts             # DataSource para CLI de migraciones TypeORM
│   ├── app/test/                  # Tests unitarios de AppController y AppService
│   ├── auth/                      # Registro, login, Google OAuth, refresh tokens, confirmación, recuperación e invitados
│   ├── usuarios/                  # Consulta, edición y eliminación del propio usuario
│   ├── perfiles/                  # Perfil profesional, avatar (validación binaria) y preferencias
│   ├── proyectos/                 # Proyectos, miembros/roles, invitaciones por email y enlaces públicos
│   ├── tareas/                    # CRUD de tareas, permisos por rol de proyecto y auto-registro de tiempo
│   ├── clientes/                  # CRUD de clientes paginado
│   ├── finanzas/                  # Transacciones financieras y resumen con conversión de divisas
│   ├── divisas/                   # Tasas de cambio (open.er-api.com), caché 12h, cron y conversión
│   ├── tiempo/                    # Registro de horas trabajadas y resumen
│   ├── viajes/                    # Gestión de viajes, validación de presupuesto e itinerario
│   ├── documentos/                # Subida, reemplazo, validación magic bytes y descarga por streaming
│   ├── reportes/                  # Generación de reportes de proyecto en PDF
│   ├── dashboard/                 # Estadísticas mensuales, próximos viajes/tareas y actividad reciente
│   ├── notificaciones/            # Cron jobs de vencimientos, presupuesto de viajes y resumen semanal
│   ├── mail/                      # Servicio de correo transaccional (Brevo API / SMTP)
│   ├── storage/                   # Abstracción de almacenamiento S3 y sistema de archivos local
│   ├── salud/                     # Healthcheck de aplicación y base de datos (/salud)
│   ├── common/                    # Decorador @User, PaginacionDto, InvitadoInterceptor y jobs de limpieza
│   └── migraciones/               # Historial de migraciones SQL de TypeORM
├── test/
│   ├── app.e2e-spec.ts            # Test E2E base
│   ├── flujo-critico.e2e-spec.ts  # Test E2E de flujos críticos de negocio
│   └── jest-e2e.json              # Configuración Jest E2E
├── uploads/                       # Almacenamiento local cuando no se usa S3
├── init-db.sql                    # Script inicial para contenedor MySQL standalone
├── package.json
├── tsconfig.json
├── eslint.config.mjs
├── Dockerfile
├── docker-compose.yml
└── railway.json
```

---

## Configuración de Base de Datos y Migraciones

Definida en `src/app.module.ts` mediante `TypeOrmModule.forRootAsync()` (usando `configService.getOrThrow`) y en `src/data-source.ts` para la CLI:

| Variable | Descripción | Ejemplo |
|---|---|---|
| `DB_HOST` | Host de MySQL | `mysql` / `127.0.0.1` |
| `DB_PORT` | Puerto de MySQL | `3306` |
| `DB_USERNAME` | Usuario | `root` |
| `DB_PASSWORD` | Contraseña | `changeme` |
| `DB_NAME` | Nombre de la BD | `nomadhud` |
| `DB_SYNCHRONIZE` | Sincronización automática de esquema (solo si es `'true'`) | `false` |

- **Fuente de verdad:** Las migraciones en `src/migraciones/` son la fuente de verdad del esquema (`synchronize` está desactivado por defecto).
- **Auto-ejecución en producción:** `migrationsRun` se activa automáticamente cuando `NODE_ENV === 'production'`.

### Migraciones Incluidas (`src/migraciones/`)

1. `1791604527162-BaselineInicial.ts` — Esquema base inicial de todas las tablas principales.
2. `1791607000000-RolInvitado.ts` — Soporte de rol `invitado` en usuarios y tablas de colaboración.
3. `1791608000000-MonedaProyecto.ts` — Columna `moneda` en proyectos.
4. `1791609000000-ComparticionPublica.ts` — Tabla `proyecto_comparticion` para enlaces públicos.
5. `1791610000000-GoogleAuth.ts` — Columna única `googleId` en `usuario` para inicio de sesión con Google.

### Comandos de Migración

```bash
npm run migration:show
npm run migration:run
npm run migration:revert
npm run migration:generate -- src/migraciones/NombreMigracion
```

---

## Variables de Entorno

```env
# Base de datos
DB_HOST=mysql
DB_PORT=3306
DB_USERNAME=root
DB_PASSWORD=changeme
DB_NAME=nomadhud
DB_SYNCHRONIZE=false

# Servidor y CORS
PORT=3000
NODE_ENV=development
FRONTEND_URL=http://localhost:3000
BACKEND_URL=http://localhost:3001
# Solo para depuración temporal (no activar en producción):
# CORS_ABIERTO=false

# Autenticación JWT
JWT_SECRET=changeme-min-32-chars
JWT_EXPIRES_IN=24h

# Google OAuth 2.0
GOOGLE_CLIENT_ID=
GOOGLE_CLIENT_SECRET=
GOOGLE_CALLBACK_URL=http://localhost:3001/auth/google/callback

# Correo (Brevo API tiene prioridad; si está vacío usa SMTP; si ambos faltan, omite envío sin romper el flujo)
BREVO_API_KEY=
SMTP_HOST=
SMTP_PORT=587
SMTP_USER=
SMTP_PASS=
MAIL_FROM=noreply@nomahud.com

# Almacenamiento S3 opcional (si no se define S3_BUCKET, guarda en ./uploads)
S3_BUCKET=
S3_REGION=us-east-1
S3_ACCESS_KEY=
S3_SECRET_KEY=
S3_ENDPOINT=
```

---

## Seguridad, Roles y Paginación

- **Helmet:** Activo globalmente con `crossOriginResourcePolicy: { policy: 'cross-origin' }` para permitir carga de avatares/documentos entre orígenes en desarrollo.
- **CORS:** Permite múltiples orígenes configurados en `FRONTEND_URL` separados por comas, con `credentials: true`.
- **Rate Limiting (`ThrottlerGuard`):** Guard global (10 req / 60s por defecto en el perfil `auth`) y límites específicos por endpoint sensible (p. ej. 5 intentos/min en login, 10/hora en registro, 5/hora en recuperación/reenvío).
- **Rol `invitado` (`InvitadoInterceptor`):** Interceptor global que restringe a las cuentas creadas mediante invitación a consultar únicamente proyectos compartidos, miembros, tareas (lectura y `PATCH /tareas/:id`), su propio perfil, salud y endpoints de sesión/conversión (`POST /auth/completar-registro`). Cualquier otra ruta devuelve `403 Forbidden`.
- **Paginación estándar (`PaginacionDto`):** Los listados principales aceptan `?page=1&limit=20` (máximo `100`) y responden con la estructura `{ datos, total, pagina, limite }`.

---

## API — Endpoints

### Salud y Raíz
| Método | Ruta | Auth | Descripción |
|---|---|---|---|
| GET | `/` | — | Mensaje de estado base |
| GET | `/salud` | — | Healthcheck con verificación de MySQL (`ok` / `degradado`) |

### Auth (`/auth`)
| Método | Ruta | Auth | Descripción |
|---|---|---|---|
| GET | `/auth/google` | — | Inicia flujo OAuth 2.0 con Google (cookie `state` firmada/validada con `timingSafeEqual`) |
| GET | `/auth/google/callback` | — | Callback de Google; crea/vincula usuario y redirige al frontend con sesión en el fragmento URL |
| POST | `/auth/registro` | — | Registra usuario (soporta `invitacionToken` para crear cuenta de invitado verificada al instante) |
| POST | `/auth/inicio-sesion` | — | Login con credenciales (devuelve `token`, `refreshToken` y `usuario`) |
| POST | `/auth/renovar` | — | Rota el `refreshToken` y emite un nuevo par `token` + `refreshToken` |
| POST | `/auth/cerrar-sesion` | `JwtAuthGuard` | Revoca el `refreshToken` activo del usuario |
| POST | `/auth/completar-registro` | `JwtAuthGuard` | Convierte una cuenta con rol `invitado` a rol `normal` con acceso completo |
| POST | `/auth/confirmar-cuenta` | — | Confirma correo electrónico mediante token |
| POST | `/auth/reenviar-confirmacion` | — | Reenvía correo de confirmación (cooldown de 60s) |
| POST | `/auth/solicitar-recuperacion` | — | Envía enlace de recuperación de contraseña (respuesta genérica anti-enumeración) |
| POST | `/auth/restablecer-contrasena` | — | Restablece contraseña usando token válido |

### Usuarios (`/usuarios`) — `JwtAuthGuard`
> Todos los endpoints verifican propiedad estricta (`solicitanteId === id`); acceder a otro ID devuelve `403 Forbidden`.

| Método | Ruta | Descripción |
|---|---|---|
| GET | `/usuarios/:id` | Obtiene los datos de la cuenta propia |
| PATCH | `/usuarios/:id` | Actualiza `nombre` y `ciudad` (rechaza cambios a `correo`, `fechaNacimiento` o `contrasena`) |
| DELETE | `/usuarios/:id` | Elimina la cuenta del usuario |

### Perfiles (`/perfiles`)
| Método | Ruta | Auth | Descripción |
|---|---|---|---|
| GET | `/perfiles/mi-perfil` | `JwtAuthGuard` | Obtiene o crea automáticamente el perfil del usuario autenticado |
| PATCH | `/perfiles/mi-perfil` | `JwtAuthGuard` | Actualiza bio, skills, idiomas, ubicación, estado laboral, `monedaPreferida` y `notificacionesEmail` |
| POST | `/perfiles/mi-perfil/avatar` | `JwtAuthGuard` | Sube imagen de avatar (máx. 5 MB, valida *magic bytes* PNG/JPEG/WEBP) y elimina el anterior |
| GET | `/perfiles/avatar/:filename` | — | Sirve el archivo de avatar por streaming |
| GET | `/perfiles/:id` | `JwtAuthGuard` | Obtiene el perfil público por `usuarioId` |

### Proyectos, Colaboración y Vista Pública
| Método | Ruta | Auth | Descripción |
|---|---|---|---|
| POST | `/proyectos` | `JwtAuthGuard` | Crea un proyecto |
| GET | `/proyectos` | `JwtAuthGuard` | Lista paginada de proyectos propios o donde el usuario es miembro |
| GET | `/proyectos/:id` | `JwtAuthGuard` | Detalle de proyecto (propietario o miembro) |
| PATCH | `/proyectos/:id` | `JwtAuthGuard` | Actualiza proyecto (solo propietario; al pasar a `completado` con `ganancia > 0` registra ingreso automático en Finanzas) |
| DELETE | `/proyectos/:id` | `JwtAuthGuard` | Elimina proyecto (solo propietario) |
| POST | `/proyectos/:id/invitar` | `JwtAuthGuard` | Envía invitación por correo con rol `editor` o `lector` (expira en 7 días) |
| GET | `/proyectos/:id/miembros` | `JwtAuthGuard` | Lista propietario y miembros del proyecto |
| PATCH | `/proyectos/:id/miembros/:usuarioId` | `JwtAuthGuard` | Cambia el rol (`editor` / `lector`) de un miembro |
| DELETE | `/proyectos/:id/miembros/:usuarioId` | `JwtAuthGuard` | Expulsa a un miembro del proyecto |
| POST | `/proyectos/:id/link-publico` | `JwtAuthGuard` | Genera enlace público temporal (30 días) de solo lectura |
| GET | `/proyectos/invitaciones/:token` | — | Vista previa de una invitación (con `ThrottlerGuard`) |
| POST | `/proyectos/invitaciones/aceptar` | Opcional | Acepta invitación y agrega al usuario como miembro del proyecto |
| GET | `/proyectos-publico/:token` | — | Obtiene resumen público del proyecto y progreso de tareas sin autenticación |

### Tareas (`/tareas`) — `JwtAuthGuard`
- Permisos basados en el rol dentro del proyecto: `propietario` y `editor` pueden crear, editar y eliminar; `lector` tiene solo lectura.
- Al cambiar el estado de una tarea a `completada` por primera vez (`autoTiempoRegistrado = false`), genera automáticamente un registro de tiempo (`estimacionHoras ?? 1`).
- Rutas: `POST /tareas`, `GET /tareas` (paginado), `GET /tareas/proyecto/:proyectoId`, `GET /tareas/:id`, `PATCH /tareas/:id`, `DELETE /tareas/:id`.

### Clientes (`/clientes`) — `JwtAuthGuard`
- CRUD completo paginado del usuario: `POST /clientes`, `GET /clientes`, `GET /clientes/:id`, `PATCH /clientes/:id`, `DELETE /clientes/:id`.

### Finanzas (`/finanzas`) — `JwtAuthGuard`
- CRUD paginado de transacciones (`ingreso` / `gasto`) vinculables a proyectos y clientes propios (o proyectos donde sea `editor`).
- `GET /finanzas/resumen?moneda=USD` — Calcula ingresos, gastos y balance convirtiendo cada transacción a la moneda solicitada mediante `DivisasService`.

### Divisas (`/divisas`) — `JwtAuthGuard`
| Método | Ruta | Descripción |
|---|---|---|
| GET | `/divisas/monedas` | Lista las monedas soportadas (`USD`, `EUR`, `ARS`, `BRL`, `MXN`, `COP`, `CLP`, `PEN`, `CRC`) |
| GET | `/divisas/tasas?base=USD` | Devuelve tasas de cambio actualizadas (caché de 12h + tasas de respaldo offline) |

### Tiempo (`/tiempo`) — `JwtAuthGuard`
- CRUD paginado de registros de horas (`POST`, `GET`, `GET /:id`, `PATCH /:id`, `DELETE /:id`) + `GET /tiempo/resumen` (total de horas, por proyecto y por semana/mes).

### Viajes (`/viajes`) — `JwtAuthGuard`
- CRUD paginado de viajes (`POST`, `GET`, `GET /:id`, `PATCH /:id`, `DELETE /:id`) con validación de fechas y verificación de presupuesto contra el balance financiero disponible.
- Al pasar un viaje a `completado` con presupuesto > 0 (`autoGastoRegistrado = false`), crea automáticamente el gasto en Finanzas.
- Ítems de itinerario anidados con validación de rango de fechas y tope presupuestario:
  - `POST /viajes/:viajeId/itinerario`
  - `PATCH /viajes/:viajeId/itinerario/:itemId`
  - `DELETE /viajes/:viajeId/itinerario/:itemId`

### Documentos (`/documentos`) — `JwtAuthGuard`
- Extensiones permitidas (máx. 10 MB, validación de extensión, MIME y firma binaria): `.pdf`, `.png`, `.jpg`, `.jpeg`, `.webp`, `.txt`, `.csv`, `.docx`, `.xlsx`, `.pptx`.
- Rutas:
  - `POST /documentos` — Subida multipart (`archivo` + metadatos `tipo`: `proyecto` | `viaje`, `entidadId`, `nombre`).
  - `GET /documentos?tipo=proyecto` — Listado paginado filtrable por tipo.
  - `GET /documentos/:id` — Metadatos del documento.
  - `GET /documentos/:id/download` — Streaming del archivo desde S3 o disco local.
  - `PATCH /documentos/:id` — Actualiza metadatos.
  - `PUT /documentos/:id/archivo` — Reemplaza el archivo binario existente (utilizado por el editor ofimático del frontend).
  - `DELETE /documentos/:id` — Elimina registro y archivo físico/S3.

### Reportes (`/reportes`) — `JwtAuthGuard`
| Método | Ruta | Descripción |
|---|---|---|
| GET | `/reportes/proyecto/:id/pdf?moneda=USD` | Genera y descarga un reporte ejecutivo en PDF con estado, métricas financieras, horas, progreso, tareas y transacciones del proyecto |

### Dashboard (`/dashboard`) — `JwtAuthGuard`
| Método | Ruta | Descripción |
|---|---|---|
| GET | `/dashboard?moneda=USD` | Resumen consolidado: proyectos activos, total de clientes, finanzas del mes (con conversión opcional de moneda), horas del mes, próximos viajes, tareas pendientes y línea de tiempo de actividad reciente |

---

## Entidades (Modelos TypeORM)

1. **Usuario** (`src/usuarios/entitys/usuarios.entity.ts`) — `nombre`, `correo` (único), `googleId` (único, nullable), `contrasena` (`select: false`), `ciudad`, `fechaNacimiento`, `emailVerificado`, `emailVerificadoAt`, `estadoCuenta` (`pendiente` | `activa` | `bloqueada`), `rol` (`normal` | `invitado`).
2. **AuthToken** (`src/auth/entitys/auth-token.entity.ts`) — `usuarioId` (FK), `tipo` (`confirmacion_email` | `recuperacion_password`), `tokenHash` (SHA-256), `expiraEn`, `usadoEn`, `creadoEn`.
3. **RefreshToken** (`src/auth/entitys/refresh-token.entity.ts`) — `usuarioId` (FK), `tokenHash` (SHA-256 único), `expiraEn`, `revocadoEn`, `userAgent`, `creadoEn`.
4. **Perfil** (`src/perfiles/entities/perfil.entity.ts`) — `usuarioId` (FK único), `bio`, `avatarUrl`, `sitioWeb`, `skills` (JSON), `idiomas` (JSON), `zonaHoraria`, `estadoLaboral`, `paisActual`, `ciudadActual`, `monedaPreferida`, `notificacionesEmail`.
5. **Proyecto** (`src/proyectos/entities/proyecto.entity.ts`) — `nombre`, `descripcion`, `estado`, `prioridad`, `fechaInicio`, `fechaFin`, `cliente`, `clienteId` (FK), `ganancia`, `moneda`, `creadorId` (FK).
6. **ProyectoMiembro** (`src/proyectos/entities/proyecto-miembro.entity.ts`) — `proyectoId` (FK), `usuarioId` (FK), `rol` (`editor` | `lector`), restricción única `(proyectoId, usuarioId)`.
7. **ProyectoInvitacion** (`src/proyectos/entities/proyecto-invitacion.entity.ts`) — `proyectoId` (FK), `email`, `rol` (`editor` | `lector`), `tokenHash` (único), `expiraEn`, `usadoEn`, `creadorId` (FK).
8. **ProyectoComparticion** (`src/proyectos/entities/proyecto-comparticion.entity.ts`) — `proyectoId` (FK), `tokenHash` (único), `expiraEn`, `usadoEn`, `creadoEn`.
9. **Tarea** (`src/tareas/entities/tarea.entity.ts`) — `titulo`, `descripcion`, `estado`, `prioridad`, `fechaVencimiento`, `estimacionHoras`, `autoTiempoRegistrado`, `proyectoId` (FK), `asignadoAId` (FK).
10. **Cliente** (`src/clientes/entities/cliente.entity.ts`) — `nombre`, `empresa`, `correo`, `telefono`, `sitioWeb`, `notas`, `creadorId` (FK).
11. **Transaccion** (`src/finanzas/entities/transaccion.entity.ts`) — `tipo` (`ingreso` | `gasto`), `categoria`, `monto`, `moneda`, `descripcion`, `fecha`, `proyectoId` (FK), `clienteId` (FK), `creadorId` (FK).
12. **RegistroTiempo** (`src/tiempo/entities/registro-tiempo.entity.ts`) — `proyectoId` (FK), `tareaId` (FK), `descripcion`, `fecha`, `horas`, `creadorId` (FK).
13. **Viaje** (`src/viajes/entities/viaje.entity.ts`) — `destino`, `fechaInicio`, `fechaFin`, `estado`, `presupuesto`, `moneda`, `notas`, `autoGastoRegistrado`, `creadorId` (FK), `itinerario` (`OneToMany`).
14. **ItinerarioItem** (`src/viajes/entities/itinerario-item.entity.ts`) — `viajeId` (FK), `lugar`, `fecha`, `descripcion`, `costo`, `orden`.
15. **Documento** (`src/documentos/entities/documento.entity.ts`) — `nombre`, `archivo`, `tipo` (`proyecto` | `viaje`), `entidadId`, `mimeType`, `size`, `creadorId` (FK).

---

## Tareas Programadas (Cron Jobs)

| Horario (Cron) | Servicio / Job | Función |
|---|---|---|
| `0 0 * * *` (Medianoche) | `AuthTokensCleanupJob` | Elimina tokens expirados de confirmación y recuperación (`AuthToken`). |
| `0 3 * * *` (03:00 AM) | `RefreshTokensCleanupJob` | Elimina `RefreshToken` expirados de la base de datos. |
| `0 6 * * *` (06:00 AM) | `DivisasService.precalentar` | Actualiza y almacena en caché las tasas de cambio con base `USD`. |
| `0 8 * * *` (08:00 AM) | `NotificacionesService.recordarVencimientos` | Envía correo con tareas pendientes/en progreso que vencen en ≤ 2 días (o ya vencidas). |
| `30 8 * * *` (08:30 AM) | `NotificacionesService.alertarPresupuestosViajes` | Envía alerta cuando el costo acumulado del itinerario alcanza ≥ 80% del presupuesto del viaje. |
| `0 9 * * 1` (Lunes 09:00 AM) | `NotificacionesService.resumenSemanal` | Envía resumen semanal de tareas completadas, horas registradas, ingresos y gastos (respeta `notificacionesEmail`). |

---

## Pruebas

### Suites Disponibles (31 Unitarias + 2 E2E)

- **Unitarias (`src/**/*.spec.ts`):**
  - `app`: `app.controller.spec.ts`, `app.service.spec.ts`
  - `auth`: `auth.controller.spec.ts`, `auth.service.spec.ts`
  - `usuarios`: `usuarios.controller.spec.ts`, `usuarios.service.spec.ts`
  - `perfiles`: `perfiles.controller.spec.ts`, `perfiles.service.spec.ts`
  - `proyectos`: `proyectos.controller.spec.ts`, `proyectos.service.spec.ts`
  - `tareas`: `tareas.controller.spec.ts`, `tareas.service.spec.ts`
  - `clientes`: `clientes.controller.spec.ts`, `clientes.service.spec.ts`
  - `finanzas`: `finanzas.controller.spec.ts`, `finanzas.service.spec.ts`
  - `divisas`: `divisas.service.spec.ts`
  - `tiempo`: `tiempo.controller.spec.ts`, `tiempo.service.spec.ts`
  - `viajes`: `viajes.controller.spec.ts`, `viajes.service.spec.ts`
  - `documentos`: `documentos.controller.spec.ts`, `documentos.service.spec.ts`
  - `reportes`: `reportes.service.spec.ts`
  - `dashboard`: `dashboard.controller.spec.ts`, `dashboard.service.spec.ts`
  - `notificaciones`: `notificaciones.service.spec.ts`
  - `mail`: `mail.service.spec.ts`
  - `common`: `invitado.interceptor.spec.ts`, `auth-tokens-cleanup.job.spec.ts`, `refresh-tokens-cleanup.job.spec.ts`
- **End-to-End (`test/*.e2e-spec.ts`):**
  - `test/app.e2e-spec.ts`
  - `test/flujo-critico.e2e-spec.ts`

### Comandos de Testing y Calidad

```bash
npm run test          # Pruebas unitarias
npm run test:watch    # Modo watch
npm run test:cov      # Cobertura de código
npm run test:e2e      # Pruebas E2E (--runInBand)
npm run test:all      # Unitarias + E2E
npm run lint          # ESLint (flat config con type-checking + Prettier)
npm run format        # Prettier sobre src/ y test/
```

---

## Docker y Despliegue

### Stack completo (desde la raíz del repositorio)

```bash
docker compose up -d
```

Levanta 4 contenedores en la red `app-network`:
- **frontend** → `localhost:3000`
- **app** (`nestjs-app`) → `localhost:3001` (interno `3000`)
- **mysql** (`mysql:8.0`) → `localhost:3308` (interno `3306`, con `healthcheck`)
- **maildev** → `localhost:1080` (Web UI) / `localhost:1025` (SMTP)

### Backend standalone (`backend/docker-compose.yml`)

```bash
cd backend
docker compose up -d
```

Levanta únicamente `app` (`localhost:3001`) y `mysql` (`localhost:3308`, inicializado con `init-db.sql`), leyendo variables desde `backend/.env`.

### Dockerfile (`backend/Dockerfile`) y Producción

- **`development`**: `node:20-alpine`, ejecuta `npm ci` y `npm run start:dev`.
- **`builder`**: compila TypeScript a `dist/` con `npm run build`.
- **`production`**: imagen limpia con `NODE_ENV=production`, `npm ci --omit=dev` y arranque mediante `node dist/main`. Compatible con despliegue directo o mediante **Railpack** (`backend/railway.json`).

---

## Grafo de Módulos (`AppModule`)

```text
AppModule
├── ConfigModule (global)
├── ScheduleModule (cron jobs)
├── ThrottlerModule + ThrottlerGuard (APP_GUARD global)
├── InvitadoInterceptor (APP_INTERCEPTOR global)
├── TypeOrmModule (MySQL 8 + migraciones)
├── SaludController (/salud)
├── StorageModule (@Global — S3 / disco local)
├── DivisasModule (tasas de cambio y conversión)
├── MailModule (Brevo API / Nodemailer)
├── AuthModule → PassportModule, JwtModule, UsuariosModule, MailModule, PerfilesModule + CleanupJobs
├── UsuariosModule
├── PerfilesModule → StorageModule
├── ProyectosModule ←→ FinanzasModule (forwardRef), MailModule
├── TareasModule ←→ TiempoModule (forwardRef)
├── ClientesModule
├── FinanzasModule → DivisasModule
├── TiempoModule
├── ViajesModule ←→ FinanzasModule (forwardRef)
├── DocumentosModule → StorageModule
├── ReportesModule → DivisasModule
├── DashboardModule → DivisasModule
└── NotificacionesModule → MailModule
```
