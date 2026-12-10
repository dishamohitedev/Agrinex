# 🌱 AgriNex — A Farmer-First Agricultural Platform

**Empowering farmers with intelligent crop advisory, smart irrigation, plant disease assistance, and accessible agricultural information.**

AgriNex is a farmer-first agricultural platform designed to make agricultural information and decision-support tools more accessible. By combining a modern web interface, an offline-first Flutter mobile app, a Python-based backend, a managed PostgreSQL database, and AI-assisted recommendations, AgriNex aims to help farmers make more informed decisions about crop cultivation, irrigation, plant health, and agricultural resources.

The platform brings essential agricultural workflows into one place, with a focus on usability, practical recommendations, and reliable data management.

---

## 📌 Table of Contents

- [Overview](#-overview)
- [Problem Statement](#-problem-statement)
- [Our Solution](#-our-solution)
- [Key Features](#-key-features)
- [Technology Stack](#-technology-stack)
- [System Architecture](#-system-architecture)
- [Complete Application Workflow](#-complete-application-workflow)
- [AI Integration](#-ai-integration)
- [Database Design](#-database-design)
- [Repository Structure](#-repository-structure)
- [Getting Started](#-getting-started)
- [Environment Configuration](#-environment-configuration)
- [Running the Application](#-running-the-application)
- [API Documentation](#-api-documentation)
- [Testing and Code Quality](#-testing-and-code-quality)
- [Security and Data Protection](#-security-and-data-protection)
- [Future Scope](#-future-scope)
- [Contributing](#-contributing)
- [License](#-license)

---

## 🌾 Overview

Agriculture involves multiple interconnected decisions, from selecting suitable crops and managing irrigation to identifying plant health problems and finding relevant government schemes.

However, agricultural information and digital tools are often spread across different platforms, making it difficult for farmers to access and use the information they need.

**AgriNex aims to simplify these workflows through a unified agricultural platform.**

The application combines a React web frontend and a Flutter mobile app with a FastAPI backend and Supabase for database and storage services. AI-assisted functionality supports agricultural recommendations, while deterministic backend logic provides a fallback for supported workflows when an external AI service is unavailable.

### Project Objectives

- Make agricultural information easier to access.
- Assist farmers with crop planning and cultivation decisions.
- Support more informed irrigation management.
- Provide tools for plant disease assistance.
- Improve access to information about agricultural schemes.
- Encourage knowledge-sharing through a farmer community.
- Build a maintainable, secure, and extensible software architecture.

---

## 🎯 Problem Statement

Farmers face several challenges when making day-to-day agricultural decisions.

1. **Fragmented information:** Crop guidance, irrigation information, and agricultural schemes may require consulting multiple sources.
2. **Crop planning uncertainty:** Selecting an appropriate crop requires consideration of factors such as soil type, location, previous crops, and irrigation availability.
3. **Irrigation management:** Poorly informed watering decisions can contribute to inefficient water usage.
4. **Plant health concerns:** Recognizing potential plant diseases and finding appropriate next steps can be difficult without accessible guidance.
5. **Limited knowledge-sharing:** Farmers can benefit from sharing cultivation experiences, asking questions, and learning from others.
6. **Accessibility:** Agricultural technology should present information in a practical, understandable format rather than requiring users to navigate complex technical systems.

AgriNex addresses these challenges through a unified, farmer-oriented digital experience.

---

## 💡 Our Solution

AgriNex organizes agricultural assistance into connected modules.

| Module | Purpose |
|---|---|
| Crop Advisory | Support crop-related decisions using relevant agricultural inputs |
| Smart Irrigation | Generate irrigation guidance using available crop and environmental inputs |
| Plant Disease Assistance | Support plant-health assessment through the disease-assistance workflow |
| Government Schemes | Make agricultural scheme information easier to discover |
| Farmer Community | Provide a space for farmers to exchange knowledge and experiences |
| Agricultural Data | Store and manage relevant user inputs and application information |

The goal is to make agricultural technology useful, understandable, and adaptable to real farming needs.

---

## 🚀 Key Features

### 🌱 1. Intelligent Crop Advisory

Provides a workflow for generating crop-related recommendations based on relevant farming information.

Potential inputs include:

- Location
- Farm size
- Soil type
- Previous crop
- Irrigation availability

The recommendation workflow can use configured AI assistance or deterministic backend logic, depending on the feature and available services.

### 💧 2. Smart Irrigation Assistance

Helps users make more informed irrigation decisions through structured inputs and backend recommendation logic.

The system is designed to support water-conscious farming practices. Recommendations should be treated as decision-support guidance rather than guaranteed agronomic outcomes.

### 🍃 3. Plant Disease Assistance

Provides a workflow for submitting plant-health information and supporting disease-related assessment.

The application includes private storage infrastructure intended for disease images. The accuracy of any image-based disease identification depends on the model or analysis method actually configured in the application.

### 🏛️ 4. Agricultural Government Schemes

Organizes agricultural scheme information so that farmers can discover relevant opportunities and understand the information available to them.

The backend database supports seed data for agricultural schemes. Production use should include verification of eligibility criteria, deadlines, and scheme details against official sources.

### 👨‍🌾 5. Farmer Community

Designed to support interaction and knowledge-sharing among farmers, including exchanging agricultural experiences and discussing farming challenges.

### 🔐 6. Secure Data Management

Uses Supabase-backed PostgreSQL, database migrations, Row Level Security policies, and private storage buckets to support controlled access to application data.

### 🧪 7. Maintainable Backend

The backend uses FastAPI and a structured development workflow with database migrations, automated tests, and code-quality checks.

### 🔄 8. AI Service Fallback

The backend can start without a Gemini API key and uses local deterministic explanations for supported recommendation and irrigation workflows. This reduces dependency on an external AI service for those fallback paths.

### 📱 9. Offline-First Mobile App & Multilingual Support

The Flutter mobile app (`mobile/`) provides an offline-first experience tailored for field use:

- **Multilingual UI:** Supports English (`EN`), Hindi (`HI`), and Marathi (`MR`) via `flutter_localizations`.
- **Offline Caching & Sync:** Uses local SQLite (`sqflite`) storage and connectivity checks to cache data and synchronize when back online.
- **Voice, Speech & Device Integration:** Includes text-to-speech (`flutter_tts`), voice input (`speech_to_text`), camera/gallery/PDF picking (`image_picker`, `file_picker`), location services (`geolocator`), local notifications (`flutter_local_notifications`), phone/link launching (`url_launcher`), and secure token storage (`flutter_secure_storage`).
- **Mobile Modules:** Splash, passwordless Email OTP login, 3-step onboarding (with AI Soil Report verification & nutrient analysis), Today dashboard (with voice reader & Smart Farm Services), Farm Profile, Crops Hub, Smart Irrigation, Weather & Risk Alerts, Finance & Schemes, global AI Farm Assistant & Reminders, Disease Alert Network, Resource Marketplace, Harvest Intelligence, Storage Management, Smart Selling, Community & Learning, and More.

---

## 🛠️ Technology Stack

AgriNex spans a React web frontend, a Flutter mobile app, and a FastAPI backend.

| Layer | Technology | Role |
|---|---|---|
| Web Frontend | React + TypeScript | Interactive web interface (`frontend/`) |
| Mobile App | Flutter + Dart (`>= 3.4.0`) | Offline-first Android/iOS mobile app (`mobile/`) |
| Mobile State & Routing | `provider`, `go_router` | State management and declarative navigation |
| Mobile Storage & Sync | `sqflite`, `flutter_secure_storage`, `connectivity_plus` | Local SQLite cache, secure tokens, and offline sync |
| Mobile Localization & Voice | `flutter_localizations`, `intl`, `flutter_tts`, `speech_to_text` | EN / HI / MR translations, voice readout & speech input |
| Backend | Python | Application logic and API implementation |
| API Framework | FastAPI | HTTP endpoints and request handling |
| Database | PostgreSQL via Supabase | Persistent relational data |
| Database & Storage Services | Supabase | Database access and file storage |
| AI Integration | Google Gemini API | Optional AI-assisted functionality |
| API Contract | OpenAPI | API schema and documentation |
| Testing | `pytest`, `flutter test` | Backend and mobile automated tests |
| Code Quality | Ruff, `flutter analyze` | Python linting and Flutter static analysis |
| Database Versioning | SQL migrations | Reproducible database setup |
| CI | GitHub Actions | Automated validation workflows |

---

## 🏗️ System Architecture

AgriNex follows a client-server architecture with separate web and mobile clients, a backend API, and a managed data layer.

```mermaid
flowchart TD
    U[Farmer / User]
    FE[React + TypeScript Web App]
    MOB[Flutter Mobile App + Local SQLite]
    API[FastAPI Backend]
    AUTH[Authentication and Access Control]
    LOGIC[Application and Recommendation Logic]
    AI[Optional Gemini API]
    DB[(Supabase PostgreSQL)]
    STORAGE[Private Supabase Storage]

    U --> FE
    U --> MOB
    FE --> API
    MOB --> API
    API --> AUTH
    AUTH --> LOGIC
    LOGIC <--> DB
    LOGIC --> AI
    LOGIC <--> STORAGE
    AI --> LOGIC
    LOGIC --> API
    API --> FE
    API --> MOB
```

### Architecture Responsibilities

**Web Frontend & Mobile App**
- Present the application's user interface across browser (`frontend/`) and mobile (`mobile/`).
- Collect user inputs and display results (with EN/HI/MR localization, voice readout, and local SQLite caching on mobile).
- Communicate with the backend through HTTP APIs.
- Handle loading states, validation feedback, offline states, and API errors.

**Backend**
- Receives and validates requests.
- Executes application and recommendation logic.
- Coordinates database and storage operations.
- Integrates with the optional AI service where configured.
- Returns structured responses to the frontend.

**Supabase**
- Stores persistent relational application data.
- Supports access policies through Row Level Security.
- Provides private storage for supported image and document workflows.

**Gemini API**
- Provides optional AI-assisted explanations and recommendations where integrated.
- Is not required for backend startup.
- Must be configured using a server-side environment variable.

The architecture separates presentation, business logic, and persistence to make the application easier to test, maintain, and extend.

---

## 🔄 Complete Application Workflow

This section explains the intended end-to-end flow of AgriNex, from a farmer opening the application to receiving a result.

### Step 1: User Opens the Application

The farmer accesses the React web application or the Flutter mobile app.

The client presents the available agricultural modules and collects the information required for the selected workflow.

### Step 2: User Selects a Feature

The farmer chooses a workflow, such as crop advisory, irrigation assistance, or plant disease assistance.

The frontend displays the relevant input fields for that workflow.

### Step 3: User Provides Information

Depending on the selected module, the farmer supplies relevant details.

For example, a crop advisory request may include location, soil type, farm size, previous crop, and irrigation availability.

The frontend performs appropriate input validation before submitting the request.

### Step 4: Client Sends an API Request

The web or mobile client sends an HTTP request to the corresponding FastAPI endpoint (or queues/reads cached data locally on mobile when offline).

The request contains the necessary input data in the expected format.

```text
Farmer Input
     ↓
React Web App / Flutter Mobile App
     ↓
HTTP API Request
     ↓
FastAPI Endpoint
```

### Step 5: Backend Validates the Request

FastAPI receives the request and validates its structure and data types.

The backend then checks the relevant application rules and access permissions before processing the request.

Invalid requests should return an appropriate error response rather than proceeding with incomplete or malformed data.

### Step 6: Application Logic Processes the Request

The backend executes the business logic for the selected module.

Depending on the workflow, this may involve:

- Reading relevant information from Supabase.
- Applying deterministic recommendation rules.
- Preparing inputs for an optional AI service.
- Accessing an authorized uploaded image or document.
- Generating a structured result for the frontend.

### Step 7: AI Assistance or Deterministic Fallback

For supported recommendation workflows, the backend can use configured AI assistance.

If the Gemini service is not configured, the backend can use local deterministic explanations for the supported fallback paths.

The availability of this fallback does not imply that every AI-related feature has an equivalent non-AI implementation.

### Step 8: Data Is Retrieved or Persisted

When required by the workflow, the backend reads or writes information in Supabase.

Database access is subject to the application's configured permissions and database policies.

Uploaded files are handled through the designated private storage buckets when that functionality is implemented in the relevant workflow.

### Step 9: Backend Returns the Result

The backend returns a structured HTTP response to the React frontend.

The response may contain a recommendation, an explanation, relevant agricultural information, or an error describing why the request could not be completed.

### Step 10: Farmer Receives the Output

The frontend presents the response in an understandable format.

The farmer can review the information and decide on the appropriate next action.

```mermaid
flowchart TD
    A[Open AgriNex]
    B[Select Agricultural Module]
    C[Enter Required Information]
    D[Validate Inputs]
    E[Send Request to FastAPI]
    F{Request Valid?}
    G[Return Validation Error]
    H[Execute Backend Logic]
    I{AI Available and Needed?}
    J[AI-Assisted Processing]
    K[Deterministic Fallback]
    L[Read or Write Supabase Data]
    M[Return Structured Response]
    N[Display Result to Farmer]

    A --> B --> C --> D --> E --> F
    F -- No --> G
    F -- Yes --> H --> I
    I -- Yes --> J
    I -- No --> K
    J --> L
    K --> L
    L --> M --> N
```

*The exact sequence of AI processing, database operations, and storage access depends on the selected module. This is the overall application workflow, not a claim that every module executes every step.*

---

## 🤖 AI Integration

AI is used as a supporting capability within AgriNex rather than as a replacement for the application's core backend.

### AI-Assisted Processing

Where configured, the backend can send appropriate inputs to the Gemini API to support agricultural recommendations or explanations.

The backend remains responsible for request validation, application rules, and presenting a structured response to the frontend.

### Deterministic Fallback

When the Gemini API is unavailable because no API key has been configured, supported recommendation and irrigation workflows can use local deterministic explanations.

This allows the backend to start without an external AI dependency for those workflows.

### Responsible AI Design

- Agricultural recommendations should be presented as guidance, not guaranteed outcomes.
- AI-generated information should be checked against reliable agricultural knowledge.
- Image-based disease identification must not be represented as accurate unless supported by the configured analysis implementation.
- AI-generated content must not bypass authentication, authorization, or database access controls.
- API keys must remain on the server and must never be exposed in frontend code.

---

## 🗄️ Database Design

AgriNex uses Supabase PostgreSQL for persistent data management.

Database setup is organized through numbered SQL migration files, making it easier to initialize the schema consistently.

### Database Setup Components

The supplied migration workflow provisions:

- Application database tables.
- Seed data for crops and agricultural schemes.
- Private storage buckets for soil reports and disease images.
- Row Level Security policies.

### Storage Buckets

| Bucket | Intended Purpose |
|---|---|
| `soil-reports` | Storage for soil-related reports |
| `disease-images` | Storage for plant disease-related images |

Both buckets are intended to be private. Access should be granted only through the application's authorized access mechanisms.

### Database Migrations

The current setup instructions require migrations `001` through `008` to be executed in numeric order (`007_marketplace.sql` and `008_harvest_storage_selling_assistant.sql` provision marketplace listings/reviews, harvest predictions, AI assistant history/reminders, and geo disease alerts).

These migrations define the initial database setup and related security policies. Refer to the SQL files in `backend/migrations/` for the authoritative schema.

---

## 📁 Repository Structure

```text
AgriNex/
├── backend/
│   ├── app/
│   │   └── main.py
│   ├── migrations/
│   │   ├── 001_*.sql
│   │   ├── 002_*.sql
│   │   ├── 003_*.sql
│   │   ├── 004_*.sql
│   │   ├── 005_*.sql
│   │   ├── 006_*.sql
│   │   ├── 007_*.sql
│   │   └── 008_*.sql
│   ├── tests/
│   ├── .env.example
│   └── requirements-dev.txt
│
├── frontend/
│   ├── src/
│   ├── public/
│   ├── package.json
│   └── .env.example
│
├── mobile/
│   ├── lib/
│   │   ├── core/          # App config and GoRouter navigation
│   │   ├── data/          # API client, SQLite DB, offline sync, auth & TTS services
│   │   ├── domain/        # Farm domain models
│   │   ├── l10n/          # EN / HI / MR localization (.arb & generated)
│   │   └── ui/            # Theme, shared widgets, and feature screens
│   ├── test/
│   ├── assets/images/
│   ├── pubspec.yaml
│   └── .env.example
│
├── packages/
│   ├── api-client/
│   │   ├── openapi.json
│   │   └── export_openapi.py
│   └── shared/
│
├── docs/
│   └── architecture documentation
│
└── .github/
    └── workflows/
        └── CI pipeline
```

*This tree summarizes the supplied repository layout. Files and directories marked with wildcards are illustrative; the exact names should match the actual repository.*

### Directory Responsibilities

- `backend/` — FastAPI application, SQL migrations, environment configuration, and backend tests.
- `frontend/` — React and TypeScript web application.
- `mobile/` — Flutter (Dart) offline-first mobile application with EN/HI/MR localization, local SQLite caching, voice readout, global AI Assistant, and feature screens (`splash`, `auth`, `today`, `crops`, `irrigation`, `weather`, `farm`, `finance`, `assistant`, `disease_network`, `marketplace`, `harvest`, `storage`, `selling`, `community`, `more`).
- `packages/api-client/` — OpenAPI schema export and TypeScript client-generation utilities.
- `packages/shared/` — Shared constants used across applicable packages.
- `docs/` — Architecture and technical documentation.
- `.github/workflows/` — Continuous integration for backend, frontend, and the currently configured repository checks.

---

## ⚙️ Getting Started

Follow these steps to run the backend, web frontend, and mobile app locally.

### Prerequisites

Install the following:

- Python with a version compatible with `backend/requirements-dev.txt`.
- Node.js and npm compatible with the frontend dependencies.
- Flutter SDK (`>= 3.4.0`) for running the mobile app (`mobile/`).
- A Supabase account and project.
- Git.

A Gemini API key is optional.

### 1. Clone the Repository

```bash
git clone <YOUR_GITHUB_REPOSITORY_URL>
cd AgriNex
```

Replace the placeholder with the actual repository URL.

### 2. Configure Supabase

1. Create a Supabase project.
2. Open the SQL Editor in your Supabase dashboard.
3. Execute the SQL migrations in `backend/migrations/` in numeric order, from `001` through `008`.
4. Confirm that the required tables, seed data, storage buckets, and Row Level Security policies have been created.

Use a development database when testing changes.

### 3. Configure the Backend

Open a terminal at the repository root.

```powershell
cd backend

python -m venv .venv
.\.venv\Scripts\Activate.ps1

pip install -r requirements-dev.txt

Copy-Item .env.example .env
```

If PowerShell blocks virtual-environment activation, use an appropriate environment activation method for your machine.

Open `backend/.env` and provide the required Supabase configuration.

### 4. Start the Backend

From the `backend/` directory, run:

```bash
uvicorn app.main:app --reload --port 8000
```

The backend will be available at:

- API base URL: `http://localhost:8000`
- Swagger UI: `http://localhost:8000/docs`
- OpenAPI schema: `http://localhost:8000/openapi.json`

### 5. Configure the Frontend

Open a separate terminal at the repository root.

```powershell
cd frontend

npm install

Copy-Item .env.example .env

npm run dev
```

Configure the frontend environment variables according to `frontend/.env.example`, including the appropriate backend API URL if required by the existing implementation.

Open the local URL printed by the frontend development server.

### 6. Configure and Run the Mobile App (`mobile/`)

Open a separate terminal at the repository root (with an Android emulator, iOS simulator, or physical device connected).

```powershell
cd mobile

Copy-Item .env.example .env.dev

flutter pub get
flutter gen-l10n
flutter run --dart-define-from-file=.env.dev
```

Update `API_BASE_URL` in `mobile/.env.dev` if needed (`http://10.0.2.2:8000/api` works on Android emulators, `http://127.0.0.1:8000/api` works via `adb reverse tcp:8000 tcp:8000`, and for production APK builds pass `--dart-define=API_BASE_URL=https://agrinex-coral.vercel.app/api`).

### 7. Verify the Application

Confirm that:

- The backend starts without configuration errors.
- The API documentation is accessible.
- The web frontend and/or Flutter mobile app start successfully.
- The clients can reach the backend.
- Required Supabase resources are configured.
- The selected feature workflows return the expected responses.

---

## 🔑 Environment Configuration

Keep credentials in local environment files and never commit populated `.env` files.

### Backend Environment

Configure the following variables in `backend/.env`:

| Variable | Purpose | Required |
|---|---|---|
| `SUPABASE_URL` | Supabase project URL | Yes |
| `SUPABASE_ANON_KEY` | Supabase anonymous/public API key | Yes, according to the supplied setup |
| `SUPABASE_SERVICE_ROLE_KEY` | Privileged server-side Supabase access | Yes, according to the supplied setup |
| `GEMINI_API_KEY` | Gemini API integration | Optional |

The exact variables required at runtime depend on the backend's configuration and the feature being used.

**Security requirements:**

- Never commit actual API keys or database credentials.
- Never expose `SUPABASE_SERVICE_ROLE_KEY` to the frontend.
- Use the least privileged credentials appropriate for each operation.
- Treat the Supabase anonymous key as a public client key, not as a secret that replaces authorization.
- Keep `.env.example` limited to variable names and placeholder values.

### Frontend Environment

Refer to `frontend/.env.example` for the exact variable names expected by the React application.

Only expose values intended for browser use. Backend secrets must remain server-side.

### Mobile Environment

Configure `mobile/.env.dev` from `mobile/.env.example` and pass it via `--dart-define-from-file=.env.dev`:

| Variable | Purpose | Example |
|---|---|---|
| `API_BASE_URL` | Backend API base URL | `http://10.0.2.2:8000/api` |
| `APP_ENV` | Application environment | `dev` |
| `SENTRY_DSN` | Optional Sentry error-reporting DSN | *(empty)* |

---

## 📚 API Documentation

AgriNex uses FastAPI to expose HTTP endpoints to the frontend.

FastAPI generates interactive API documentation from the implemented routes and request/response schemas.

Once the backend is running, visit:

**Swagger UI:** `http://localhost:8000/docs`

**OpenAPI JSON:** `http://localhost:8000/openapi.json`

### API Request Lifecycle

1. The frontend submits a request to an implemented endpoint.
2. FastAPI validates the incoming data.
3. The backend performs the associated application logic.
4. Authorized database or storage operations are executed when needed.
5. The API returns a structured response or an appropriate error.

For accurate endpoint names, HTTP methods, parameters, and response schemas, consult the generated Swagger documentation rather than relying on assumed route names.

### OpenAPI Contract

The repository includes tooling for exporting the backend's OpenAPI schema.

From the repository root, run:

```bash
python packages/api-client/export_openapi.py
```

The exported schema and client-generation utilities help maintain a consistent contract between the backend and the TypeScript frontend.

---

## 🧪 Testing and Code Quality

Automated tests help verify backend behavior and reduce regressions as new features are added.

### Run Backend Tests

From the `backend/` directory:

```bash
pytest -v
```

### Run Python Linting

```bash
ruff check .
```

### Build the Frontend

From the `frontend/` directory:

```bash
npm run build
```

Use the scripts defined in `frontend/package.json` for any additional linting or type-checking commands.

### Analyze and Test the Mobile App

From the `mobile/` directory:

```powershell
flutter analyze
flutter test
```

### Continuous Integration

The repository includes a GitHub Actions workflow intended to validate the backend, frontend, and repository checks.

A healthy CI workflow helps ensure that changes are tested before being merged.

---

## 🔐 Security and Data Protection

Security is an important consideration for an application handling farmer information, agricultural records, and uploaded files.

AgriNex's setup includes database access policies and private storage infrastructure. These must be configured and tested correctly before production use.

Key security practices include:

- **Row Level Security:** Apply and test database access policies for the intended users and operations.
- **Credential protection:** Keep service-role credentials and AI API keys on the backend.
- **Input validation:** Validate incoming data and reject invalid requests.
- **Private file storage:** Keep soil reports and disease images private unless a specific authorized sharing workflow is implemented.
- **Access control:** Verify authorization before accessing protected data or files.
- **Error handling:** Return useful errors without exposing secrets, internal stack traces, or sensitive database details.
- **Dependency maintenance:** Keep dependencies updated and review security advisories.
- **Testing:** Add tests for unauthorized access, invalid input, and data isolation between users.

The presence of security policies in migrations is not by itself proof that the application is secure. Policies, backend access paths, and storage permissions must all be reviewed and tested.

---

## 🔮 Future Scope

Potential future improvements for AgriNex include:

- **More localized crop advisory:** Incorporate verified regional agricultural information.
- **Weather-aware irrigation:** Use reliable weather data and suitable crop-specific inputs to improve irrigation guidance.
- **Enhanced disease assistance:** Evaluate suitable image-analysis models and validate their accuracy on representative plant images.
- **Grounded AI recommendations:** Use verified agricultural documents and retrieval-based approaches where appropriate.
- **Multilingual accessibility:** Improve support for farmers who prefer regional languages.
- **Improved community tools:** Add moderation, reporting, and better knowledge discovery.
- **Data-driven insights:** Provide understandable summaries of agricultural information and trends.
- **Expanded testing:** Add integration tests and security-focused tests for critical workflows.

These are potential extensions, not claims that every capability is already implemented.

---

## 🤝 Contributing

Contributions that improve usability, reliability, accessibility, security, or agricultural relevance are welcome.

A suggested contribution workflow:

1. Fork the repository.
2. Create a feature branch.
3. Make a focused change.
4. Run the relevant tests and code-quality checks.
5. Submit a pull request with a clear explanation of the change.

Please ensure that new features include appropriate validation, documentation, and tests.

---

## 📄 License

No license has been specified in this README.

Before publishing the project, choose an appropriate open-source license and add the corresponding `LICENSE` file if you intend to permit reuse and redistribution.

---

## 🌿 AgriNex — Technology with a Purpose

AgriNex brings agricultural workflows together through web and mobile applications, structured backend services, managed data storage, and optional AI-assisted functionality.

**Our vision is to make useful agricultural technology more accessible, practical, and farmer-centric.**

---

## 📁 Folder Structure & Coding Conventions (`mobile/` & `backend/`)

```text
mobile/lib/
  core/config/app_config.dart     # Environment URLs (--dart-define) and shared domain constants
  core/router/app_router.dart     # Declarative GoRouter routes & auth/onboarding redirect guards
  data/repositories/              # State controllers (AuthController, OfflineSyncRepository)
  data/services/                  # ApiClient, LocalDatabase, LocationHelper, VoiceReadoutService, helpers
  l10n/                           # app_en.arb, app_hi.arb, app_mr.arb + generated AppLocalizations
  ui/core/theme/                  # Unified AppTheme colors, typography, and component themes
  ui/core/widgets/                # Shared widgets (AsyncStateView, OfflineStatusBanner, GeoRadarMap, SoilManualFields)
  ui/features/<feature>/          # Screen + optional widgets/ subfolder (today, farm, crops, finance, assistant, disease_network, marketplace, harvest, storage, selling, community, irrigation, weather, more)

backend/app/
  core/config.py                  # Pydantic Settings loaded from backend/.env
  routers/                        # Thin FastAPI routers (exported via __all__ in __init__.py)
  services/                       # Business logic, swappable provider interfaces, and Gemini vision/chat services
  community/, irrigation/, recommendation/  # Domain packages
  migrations/                     # Numbered SQL migrations (001_... through 008_...)
```

**Conventions:**
- Keep routers thin in `backend/app/routers/`; place business logic and fallback providers in `services/`.
- Put configurable URLs, dropdown options, and environment flags in `AppConfig` (`--dart-define`) and `backend/.env` (never hardcode secrets; `.env` is ignored via `.gitignore`).
- Wrap asynchronous mobile screens with `AsyncStateView` + `OfflineSyncRepository` (`fetchWithCache` / `fetchListWithCache`) so loading, offline, empty, and error states stay consistent.
- Reuse `AppTheme`, `SoilManualFields`, `GeoRadarMap`, and `VoiceReadoutService` rather than duplicating form fields, map painters, or TTS instances.



