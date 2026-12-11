<div align="center">

# 🌾 Agrinex

An AI-powered farming companion that guides farmers from soil to sale, in their own language.

[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)
[![Status](https://img.shields.io/badge/status-active-brightgreen)](https://github.com/dishamohitedev/Agrinex)
[![Languages](https://img.shields.io/badge/languages-English%20%7C%20%E0%A4%B9%E0%A4%BF%E0%A4%A8%E0%A5%8D%E0%A4%A6%E0%A5%80%20%7C%20%E0%A4%AE%E0%A4%B0%E0%A4%BE%E0%A4%A0%E0%A5%80-orange)](#features)

[▶ Watch the demo](https://drive.google.com/file/d/1jaoQJ1cN5_sZD8ceLOuJ5B7b3lTg8yc1/view?usp=sharing) · [🚀 Live API](https://agrinex-coral.vercel.app/docs) · [🐞 Report a bug](https://github.com/dishamohitedev/Agrinex/issues)

</div>

---

## 💡 Why Agrinex?

Farmers make dozens of high-stakes decisions every season: when to irrigate, what is wrong with a crop, when to harvest, and where and when to sell. Most are made on guesswork, and most tools are English-only and too complex for low-literacy users.

**Agrinex** puts all of this in one simple, mobile-first app with big buttons, voice support, and local-language screens, backed by AI that uses each farm's own soil, crop, weather, and location data.

---

## ✨ Features

| | Feature | What it does |
|---|---|---|
| 🧪 | **AI Soil Report Analysis** | Upload a soil report (camera, gallery, or PDF). AI verifies it is a real soil report, reads pH, N, P, K, and organic carbon, and suggests fertilizer actions. |
| 📅 | **Today Dashboard + Voice Reader** | Weather, water stress, and next irrigation at a glance, with key points read aloud. |
| 💧 | **Smart Irrigation** | Water stress score, 7-day soil water balance, next irrigation date and quantity, and seasonal water budget. |
| 🌿 | **Crop Health Scanner** | Photograph a leaf to get the likely disease, confidence score, treatment steps, and cost. Low-confidence images are flagged instead of guessed. |
| 🌱 | **Crop Planning & Smart Sowing** | Season-wise crop suggestions with investment, profit range, risk, eligible schemes, best sowing date, and seed quantity. |
| 🚨 | **Disease Alert Network** | Map of nearby outbreaks within 15 / 25 / 50 km with preventive steps, readable aloud. Farmers can report diseases too. |
| 🌾 | **Harvest Intelligence** | Photo-based harvest readiness %, expected harvest date, and estimated yield in quintals. |
| 🏬 | **Storage Management** | Nearby warehouses and cold storage on a map and list with capacity, rate, and cost, plus crop-specific spoilage warnings. |
| 💰 | **Smart Selling** | Best mandi, best date, 14-day price forecast, mandi comparison (price vs distance), and direct buyers like hotels and co-ops. |
| 🧑‍🌾 | **Resource Marketplace** | Find, rate, and call labour crews and equipment providers. |
| 📒 | **Farm Finance** | Expenses, labour payments, and sales with a live profit and loss summary and CSV export. |
| 🏛️ | **Weather & Risk Alerts, Schemes** | Dry spell and weather alerts, crop insurance info, and government schemes with required documents. |
| 🤝 | **Community & Learning** | Q&A forum, tips, success stories, and a local-language video library. |
| ⏰ | **Action Reminders** | Create, complete, and delete farm task reminders with local notifications. |
| 🤖 | **AI Farm Assistant** | Available on every screen. Ask by voice, text, or photo; replies in the farmer's language and deep-links to the right screen. |
| 🌐 | **Multilingual** | Full UI in English, Hindi (`हिन्दी`), and Marathi (`मराठी`), switchable in one tap. |

---

## 📸 Screenshots

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/01-dashboard.jpg" width="220"><br><sub><b>Today dashboard</b></sub></td>
    <td align="center"><img src="docs/screenshots/02-soil-report-ai.jpg" width="220"><br><sub><b>AI soil analysis</b></sub></td>
    <td align="center"><img src="docs/screenshots/03-crop-health-scanner.jpg" width="220"><br><sub><b>Crop health scanner</b></sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/04-smart-selling.jpg" width="220"><br><sub><b>Smart Selling</b></sub></td>
    <td align="center"><img src="docs/screenshots/05-storage-management.jpg" width="220"><br><sub><b>Storage management</b></sub></td>
    <td align="center"><img src="docs/screenshots/06-harvest-intelligence.jpg" width="220"><br><sub><b>Harvest intelligence</b></sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/07-disease-alert-network.jpg" width="220"><br><sub><b>Disease alert network</b></sub></td>
    <td align="center"><img src="docs/screenshots/08-resource-marketplace.jpg" width="220"><br><sub><b>Resource marketplace</b></sub></td>
    <td align="center"><img src="docs/screenshots/09-ai-assistant.jpg" width="220"><br><sub><b>AI assistant</b></sub></td>
  </tr>
</table>

---

## 🎥 Demo

- [▶ Agrinex Video Demo](https://drive.google.com/file/d/1jaoQJ1cN5_sZD8ceLOuJ5B7b3lTg8yc1/view?usp=sharing)

---

## 🛠 Tech Stack

| Layer | Technology |
|---|---|
| Mobile App | Flutter (`Dart >= 3.4.0`), `go_router`, `provider`, `sqflite`, `flutter_secure_storage` |
| Web Frontend | React, TypeScript, Vite, Tailwind CSS (`frontend/`) |
| Backend / API | FastAPI (Python), Pydantic v2, Uvicorn, deployed on Vercel |
| Database & Storage | PostgreSQL + Private Storage Buckets via Supabase (`migrations/001`–`008`) |
| AI / Vision | Google Gemini API (`google-genai`, `gemini-3.5-flash-lite`) for soil, disease, harvest & chat |
| Auth | Passwordless Email OTP via Supabase Auth (6–8 digit OTP verification) |
| Voice | `flutter_tts` readout & `speech_to_text` voice input (`EN` / `HI` / `MR`) |
| Maps / Location | `geolocator` GPS + OpenStreetMap Nominatim reverse geocoding + custom radar map |
| Notifications | `flutter_local_notifications` for reminders and outbreak alerts |
| CI & Quality | GitHub Actions (`ruff`, `pytest`, `flutter analyze`, `flutter test`), built with Google Antigravity |

---

## 🚀 Getting Started

```bash
# 1. Clone
git clone https://github.com/dishamohitedev/Agrinex.git
cd Agrinex

# 2. Backend setup & run
cd backend
python -m venv .venv
.\.venv\Scripts\Activate.ps1   # Linux/macOS: source .venv/bin/activate
pip install -r requirements-dev.txt
cp .env.example .env            # then add your Supabase & Gemini keys
uvicorn app.main:app --reload --port 8000

# 3. Mobile app setup & run (in a new terminal)
cd mobile
flutter pub get
flutter gen-l10n
flutter run --dart-define=API_BASE_URL=https://agrinex-coral.vercel.app/api
```

### Environment variables

| Variable | Description |
|---|---|
| `GEMINI_API_KEY` | Google Gemini API key for AI soil report, disease, harvest & assistant vision/chat |
| `SUPABASE_URL` | Supabase project URL |
| `SUPABASE_ANON_KEY` | Supabase public anon/publishable key |
| `SUPABASE_SERVICE_ROLE_KEY` | Supabase service role key for backend operations |
| `API_BASE_URL` | Mobile API base URL (`--dart-define=API_BASE_URL=...`, e.g. `https://agrinex-coral.vercel.app/api`) |

*Never commit your real `.env` file.*

---

## 🗺 Roadmap

- [ ] Replace seeded mandi, warehouse, and buyer data with live APIs
- [ ] Push notifications for nearby disease outbreaks
- [x] Offline-first caching for low-connectivity areas
- [ ] More regional languages

---

## 🤝 Contributing

Issues and pull requests are welcome. Please [open an issue](https://github.com/dishamohitedev/Agrinex/issues) first to discuss major changes.

---

## 📄 License

Distributed under the [MIT License](LICENSE).

---

## 👩‍💻 Authors

- **Disha Mohite** — [dishamohitedev](https://github.com/dishamohitedev)
- **Rushikesh Shedage** — [Rushikesh45-code](https://github.com/Rushikesh45-code)
- **Atharav Tambe** — [atharavamoltambe](https://github.com/atharavamoltambe)

<div align="center">⭐ If you like this project, please give it a star.</div>
