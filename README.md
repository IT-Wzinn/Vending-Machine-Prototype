<div align="center">

# 🛒 FreshVend — Smart IoT Vending Machine

**Cashless, App-Free Vending Machine Powered by Dynamic VietQR, Spring Boot, React 19, MQTTS (TLS), and ESP32-C3**

[![Java](https://img.shields.io/badge/Java-21%20LTS-ED8B00?style=for-the-badge&logo=openjdk&logoColor=white)](https://openjdk.org/)
[![Spring Boot](https://img.shields.io/badge/Spring_Boot-3.3.5-6DB33F?style=for-the-badge&logo=springboot&logoColor=white)](https://spring.io/projects/spring-boot)
[![React](https://img.shields.io/badge/React-19.2.8-61DAFB?style=for-the-badge&logo=react&logoColor=black)](https://react.dev/)
[![TypeScript](https://img.shields.io/badge/TypeScript-6.0-3178C6?style=for-the-badge&logo=typescript&logoColor=white)](https://www.typescriptlang.org/)
[![Tailwind CSS](https://img.shields.io/badge/Tailwind_CSS-3.4-38B2AC?style=for-the-badge&logo=tailwind-css&logoColor=white)](https://tailwindcss.com/)
[![PostgreSQL](https://img.shields.io/badge/PostgreSQL-16%2B-4169E1?style=for-the-badge&logo=postgresql&logoColor=white)](https://www.postgresql.org/)
[![MQTT over TLS](https://img.shields.io/badge/MQTT-EMQX%20Cloud%20TLS-660066?style=for-the-badge&logo=eclipsemosquitto&logoColor=white)](https://www.emqx.com/)
[![ESP32-C3](https://img.shields.io/badge/Hardware-ESP32--C3-E7352C?style=for-the-badge&logo=espressif&logoColor=white)](https://www.espressif.com/)
[![Automated Tests](https://img.shields.io/badge/Tests-305%20Total%20(BE%20182%20%7C%20FE%20112%20%7C%20Sim%2011)-10B981?style=for-the-badge&logo=checkmarx&logoColor=white)](#-testing--verification)

<p>
  <a href="#-overview">Overview</a> •
  <a href="#-current-product-lineup-vm001">Product Lineup</a> •
  <a href="#-system-architecture--dispense-flow">Architecture</a> •
  <a href="#-mechanical-cad--hardware">Mechanical & Hardware</a> •
  <a href="#-local-development--quick-start">Quick Start</a> •
  <a href="#-documentation">Docs</a>
</p>

<br/>

<img src="docs/images/cad-3d-showcase.gif" alt="FreshVend 3D CAD Turntable and Push-Rod Cutaway Animation" width="88%" />
<p><sub><i>Interactive 3D CAD showcase from <a href="docs/cad/1.SLDPRT"><code>docs/cad/1.SLDPRT</code></a>: 360° exterior view and cutaway animation of the 3-slot push-rod dispense cycle.</i></sub></p>

</div>

---

## ✨ Overview

**FreshVend** is a full-stack IoT smart vending machine platform designed to eliminate cash-handling failures, app installation friction, and unverified dispense states.

- **Zero-App Customer Experience:** Customers scan a static machine QR code (`/?machineId=VM001` or `/machine/VM001`) using any smartphone camera to browse live inventory, reserve items, and check out in seconds.
- **Automated VietQR Payment Verification:** Generates dynamic NAPAS 247 VietQR transfer instructions with unique `transfer_reference` codes. The backend validates incoming **SePay** bank webhooks (`provider_transaction_id` deduplication) before releasing stock—with a configurable `PAYMENT_DEMO_MODE=true` mode for safe end-to-end testing.
- **Concurrency-Safe Stock Reservation:** Uses `reserved_quantity` tracking and scheduled expiration cleanup (default `15 minutes`) to prevent overselling under concurrent checkouts.
- **Two-Phase MQTTS Dispensing (`QoS 1` over TLS 1.3):** Commands are dispatched via **EMQX Cloud** (`port 8883`) to the **ESP32-C3** edge controller, following a strict `COMMAND_ACCEPTED` → `DISPENSE_RESULT` → `EventAckMessage` handshake.
- **Admin Reconciliation Portal:** Secured with HMAC-SHA256 `HttpOnly` JWT cookies (`admin_access_token`) and mandatory `X-Requested-With: XMLHttpRequest` CSRF headers. Operators can inspect order timelines, hardware `device_events`, and resolve incidents via audited `REFUND_CONFIRMED`, `REFUND_PENDING`, `MANUAL_DISPENSE_APPROVED`, or `INVESTIGATION_NOTE` actions.

---

## 🥤 Current Product Lineup (`VM001`)

Configured via Flyway migration [`V5__update_beverage_products.sql`](backend/src/main/resources/db/migration/V5__update_beverage_products.sql), machine **`VM001`** dispenses three standardized 320 ml beverage cans across independent push-rod lanes:

| Slot | Product Name | Price (VND) | Initial Stock | Servo GPIO | Push-Rod Timing (`R1` / `R2` Fwd·Rev) |
|:---:|---|---:|:---:|:---:|---|
| **Slot 1** | **Coca-Cola Original 320ml** (`Coca-Cola Nguyên Bản 320ml`) | `10,000 ₫` | `26` | `GPIO 4` | R1: `1600 / 1500 ms` • R2: `2700 / 2300 ms` |
| **Slot 2** | **Sting Red Strawberry 320ml** (`Sting Dâu Tây Đỏ 320ml`) | `10,000 ₫` | `26` | `GPIO 5` | R1: `2000 / 2000 ms` • R2: `2000 / 2000 ms` |
| **Slot 3** | **Pepsi Original 320ml** (`Pepsi Nguyên Bản 320ml`) | `10,000 ₫` | `26` | `GPIO 6` | R1: `2000 / 1300 ms` • R2: `3300 / 2800 ms` |

---

## 🔄 System Architecture & Dispense Flow

<div align="center">
  <img src="docs/images/freshvend-architecture-flow.gif" alt="FreshVend Full-HD Interactive End-to-End Architecture Walkthrough" width="96%" />
  <p><sub><i>Full-HD 6-step end-to-end architecture walkthrough: QR Scan → Reservation Lock &amp; VietQR → SePay Webhook → EMQX MQTTS → ESP32-C3 3-Phase Push Cycle → Stock Deduction &amp; Event ACK.</i></sub></p>
  <br/>
  <img src="docs/images/system-flow.gif" alt="FreshVend End-to-End Architecture and Two-Phase MQTT Dispense Flow" width="94%" />
  <p><sub><i>Live end-to-end transaction pipeline: QR Order → VietQR / SePay Webhook → Spring Boot → EMQX MQTTS → ESP32-C3 Servo Cycle.</i></sub></p>
</div>

<details>
<summary><b>📐 Expand Detailed Architecture & MQTT Protocol Breakdown</b></summary>

```text
[ CUSTOMER PHONE ]                              [ OPERATOR / ADMIN ]
        │ Scans static machine QR                       │ Signs in via JWT Cookie
        ▼ (HTTPS)                                       ▼ (HTTPS + CSRF Header)
┌────────────────────────────────────────────────────────────────────────────┐
│                   FRONTEND WEB APP (Vercel — Static CDN)                   │
│             React 19.2 + TypeScript 6.0 + Vite 8.3 + Tailwind CSS          │
└─────────────────────────────────────┬──────────────────────────────────────┘
                                      │ REST API (JSON / HTTPS)
                                      ▼
┌────────────────────────────────────────────────────────────────────────────┐
│                BACKEND CORE SERVICE (Render — Docker / JRE 21)             │
│                      Spring Boot 3.3.5 / Java 21 LTS                       │
│  • Order & Reservation Engine (15-min TTL + concurrency locks)             │
│  • VietQR Generator & SePay Webhook Verifier                               │
│  • Stale Paid Order Reconciliation & Dispense Recovery Schedulers          │
│  • Eclipse Paho MQTTv3 Adapter & Admin JWT/CSRF Security                   │
└──────────────┬──────────────────────────────────────────────┬──────────────┘
               │ JDBC over SSL                                │ MQTTS over TLS (8883)
               ▼                                              ▼
┌──────────────────────────────┐               ┌─────────────────────────────┐
│   POSTGRESQL (Neon.tech)     │               │  MQTT BROKER (EMQX Cloud)   │
│   Flyway Migrations V1 → V5  │               │  Serverless TLS Cluster     │
└──────────────────────────────┘               └──────────────┬──────────────┘
                                                              │ QoS 1
                                                              ▼
                                               ┌─────────────────────────────┐
                                               │  ESP32-C3 (Firmware v2.1.0) │
                                               │  • 3x Continuous Servos     │
                                               │  • NVS Odd/Even Round State │
                                               │  • SNTP Clock Verification  │
                                               └─────────────────────────────┘
```

| Direction | Topic | QoS | Purpose |
|---|---|:---:|---|
| Backend → Device | `vending/VM001/commands` | `1` | Dispatches `DispenseCommandMessage` (`commandId`, `orderId`, `slotNumber`, `expiresAt`) |
| Device → Backend | `vending/VM001/events` | `1` | Reports `COMMAND_ACCEPTED`, `COMMAND_REJECTED`, and `DISPENSE_RESULT` |
| Backend → Device | `vending/VM001/events/ack` | `1` | Sends `EventAckMessage` once the event is durably persisted in PostgreSQL |
| Device → Backend | `vending/VM001/heartbeat` | `0` | Periodic 30s health beacon (`status`, `firmwareVersion`, `uptimeSeconds`, `rssi`) |

</details>

---

## 🛠️ Mechanical CAD & Hardware

### 1. 3D Mechanical Blueprint ([`docs/cad/1.SLDPRT`](docs/cad/1.SLDPRT))

The enclosure is modeled in SolidWorks ([`docs/cad/1.SLDPRT`](docs/cad/1.SLDPRT)) as a compact **1-tier, 3-slot vending unit** (`584 × 274 × 239 mm` overall including rear push rods and front chute; `303 × 268 × 239 mm` main cabinet) with three parallel beverage channels and an angled front pickup chute:

<div align="center">
  <img src="docs/images/ban-ve-thiet-ke.png" alt="FreshVend 3D Mechanical Multi-View Blueprint" width="94%" />
  <p><sub><i>Multi-view CAD engineering sheet rendered directly from <a href="docs/cad/1.SLDPRT"><code>docs/cad/1.SLDPRT</code></a>: Front, Side, Isometric, Top Cutaway, and Top views.</i></sub></p>
</div>

### 2. Edge Controller & Firmware (`ESP32-C3` v2.1.0)

The active production firmware ([`firmware/freshvend_mqtt_v2/freshvend_mqtt_v2.ino`](firmware/freshvend_mqtt_v2/freshvend_mqtt_v2.ino)) runs on an **ESP32-C3** microcontroller and drives three continuous-rotation servos (`ESP32Servo`, `500–2400 µs` pulse range):

<div align="center">
  <img src="docs/images/esp32-c3.png" alt="ESP32-C3 Microcontroller Hardware Module" width="46%" />
  <p><sub><i>ESP32-C3 development board used for Wi-Fi, TLS 1.3 MQTT, NVS persistence, and 3-channel PWM servo actuation.</i></sub></p>
</div>

- **Non-Blocking 3-Phase Push Cycle:** Executes `PHASE_FWD` (`180°` forward push) → `PHASE_PAUSE` (`250 ms` dwell) → `PHASE_REV` (`0°` retract) → `SERVO_STOP` (`90°`) without blocking the MQTT event loop or heartbeat timer.
- **NVS Alternating Round Calibration (`Round 1 / Round 2`):** Each slot stores its alternating stroke state (`s1_round`, `s2_round`, `s3_round`) in non-volatile flash (`Preferences`). Odd/even rounds use calibrated stroke durations so both front and rear cans in a lane dispense cleanly across reboots.
- **Idempotency & Safety Guards:** Tracks `lastCmd` in NVS Flash to reject duplicate commands, validates `expiresAt` timestamps via SNTP UTC time, and enforces `SERVO_STOP` across all channels on boot and error states.
- **Machine QR Entry Point:** Ready-to-print static machine QR codes are stored in [`docs/images/`](docs/images/) ([`qr-vending-machine-VM001.png`](docs/images/qr-vending-machine-VM001.png), [`qr-vending-machine-landing.png`](docs/images/qr-vending-machine-landing.png)).

---

## ⭐ Key Capabilities

### 🛍️ Customer Flow
- **Machine Landing & Catalog:** Clean mobile-first UI supporting `/`, `/machine/VM001`, and `/?machineId=VM001&view=order`.
- **Real-Time Stock & Cart Guardrails:** Tracks `availableStock = stockQuantity - reservedQuantity` and disables out-of-stock slots automatically.
- **Smart Checkout Terminal:** Displays dynamic VietQR code, bank transfer metadata, countdown timer, and live dispense progress steps (`PAID` → `DISPENSING` → `COMPLETED` / `DISPENSE_FAILED`).

### 🔐 Backend & Payment Resilience
- **SePay Webhook Integration:** Validates API key authorization, prevents duplicate transaction processing (`provider_transaction_id`), and auto-triggers dispensing when `DISPENSE_AUTO_TRIGGER=true`.
- **Automatic Recovery Schedulers:** Includes `DispenseRecoveryService` (handles timed-out `DISPENSING` commands) and `StalePaidOrderReconciliationService` (flags paid orders stuck past threshold for operator review).
- **Hardware Simulation Mode:** Built-in `SimulatedDeviceAdapter` for deterministic CI/local testing plus an independent Python MQTT TLS simulator (`device-simulator/simulator.py`).

### 🛡️ Admin Reconciliation Portal
- **Protected Routes (`/admin`, `/admin/reconciliation`):** JWT authentication stored in `HttpOnly` cookies (`admin_access_token`, `SameSite=Lax`) with mandatory `X-Requested-With: XMLHttpRequest` CSRF enforcement on state-changing requests.
- **Full Auditability:** Filter orders by `NEEDS_RECONCILIATION`, `PAID`, `DISPENSING`, `DISPENSE_FAILED`, or `EXPIRED`; inspect payment/device event timelines; execute `REFUND_CONFIRMED`, `REFUND_PENDING`, `MANUAL_DISPENSE_APPROVED`, or `INVESTIGATION_NOTE` with required audit reasons.

---

## 📁 Repository Structure

```text
Vending Machine Prototype/
├── README.md                          # Project documentation (this file)
├── PRODUCT_SPEC.md                    # Product specification & business rules
├── IMPLEMENTATION_PLAN.md             # Engineering roadmap & architecture plan
├── .env.example                       # Root environment template
│
├── backend/                           # Spring Boot 3.3.5 / Java 21 core service
│   ├── Dockerfile                     # Multi-stage Temurin JRE 21 production image
│   ├── pom.xml                        # Maven dependencies (JPA, Flyway, Paho MQTTv3)
│   └── src/main/
│       ├── java/com/vendingmachine/   # Modules: admin, common, config, device, dispense, machine, order, payment, product
│       └── resources/
│           ├── application.yml
│           └── db/migration/          # Flyway SQL migrations (V1 → V5)
│
├── frontend/                          # React 19 + TypeScript 6 + Vite 8 + Tailwind CSS
│   ├── package.json
│   └── src/
│       ├── components/                # CartDrawer, CheckoutModal, ProductCard, Admin UI
│       ├── context/                   # CartContext, AdminAuthContext
│       ├── pages/                     # LandingPage, CustomerOrderPage, Admin Portal
│       ├── services/                  # REST API clients
│       └── test/                      # 19 Vitest test suites (112 tests)
│
├── firmware/                          # ESP32 / ESP32-C3 Arduino sketches
│   ├── freshvend_mqtt_v2/             # Active v2.1.0 firmware (3-phase servo + NVS rounds)
│   ├── freshvend_mqtt/                # v1 MQTT TLS firmware
│   ├── codeservo_v2/ & codeservo_v3/  # Standalone servo timing calibration sketches
│   └── README.md                      # Hardware notes & NVS architecture
│
├── device-simulator/                  # Standalone Python MQTT over TLS hardware simulator
│   ├── simulator.py
│   ├── test_simulator.py              # 11 unit tests (schema, expiry, idempotency)
│   └── requirements.txt
│
├── scripts/                           # Operational & E2E verification helpers
│   ├── setup_dev_db.sql               # Local PostgreSQL database/user bootstrap
│   ├── start_backend.ps1              # Local backend launcher
│   ├── pay_current_order.ps1          # Simulated payment helper
│   ├── test_e2e_success.ps1           # Full E2E order-to-dispense script
│   ├── check_esp32_online.py          # EMQX Cloud heartbeat monitor
│   └── test_esp32_dispense.py         # Direct MQTT TLS dispense test for VM001
│
└── docs/                                  # Contracts, guides, CAD drawings & GIFs
    ├── cad/
    │   └── 1.SLDPRT                       # SolidWorks 3D mechanical part/assembly model
    ├── images/
    │   ├── freshvend-architecture-flow.gif # Full-HD 1920x1080 6-step architecture flow GIF
    │   ├── cad-3d-showcase.gif            # 360° 3D CAD & push-rod cutaway animation
    │   ├── system-flow.gif                # Animated end-to-end architecture flow
    │   ├── ban-ve-thiet-ke.png            # Multi-view 3D CAD engineering sheet
    │   ├── esp32-c3.png                   # ESP32-C3 board reference
    │   └── qr-vending-machine-*.png       # Printable QR entry codes
    ├── API_CONTRACT.md
    ├── MQTT_CONTRACT.md
    ├── DEPLOYMENT.md
    ├── LOCAL_E2E_TEST_GUIDE.md
    └── SOFTWARE_HANDOVER_REPORT.md
```

---

## 🧰 Tech Stack & Cloud Deployment

| Layer | Technology | Hosting / Runtime | Notes |
|---|---|---|---|
| **Frontend** | React `19.2.8`, TypeScript `~6.0`, Vite `^8.3`, Tailwind CSS `^3.4` | **Vercel** | Static CDN, `tsc -b && vite build` |
| **Backend** | Java `21 LTS`, Spring Boot `3.3.5`, Spring Data JPA, Actuator | **Render** | Multi-stage Docker (`backend/Dockerfile`) |
| **Database** | PostgreSQL `16+`, Flyway (`V1`–`V5`) | **Neon.tech** | Serverless Postgres (`ap-southeast-1`, SSL) |
| **IoT Messaging** | Eclipse Paho MQTTv3 `1.2.5`, MQTT `3.1.1` over TLS | **EMQX Cloud** | Port `8883`, QoS `1` commands/events |
| **Edge Hardware** | ESP32-C3, `ESP32Servo`, `PubSubClient`, `ArduinoJson`, NVS | **ESP32-C3** | 3x continuous-rotation push-rod servos |

---

## ✅ Testing & Verification

The repository includes **305 automated tests** across all three runtime components:

| Component | Framework | Test Inventory | Command |
|---|---|---:|---|
| **Backend** | JUnit 5 + Mockito + H2/Postgres | **182 tests** (32 suites) | `cd backend && ./mvnw test` |
| **Frontend** | Vitest `5.0.5` + Testing Library | **112 tests** (19 files — `112/112` passed) | `cd frontend && npm test` |
| **Device Simulator** | Python `unittest` | **11 tests** (`11/11` passed) | `cd device-simulator && python -m unittest test_simulator.py` |

> **Verification Note:** In the latest full run on `2026-12-12`, the Frontend (`112/112`) and Python Simulator (`11/11`) suites passed completely; on Backend, `181/182` passed with `1` clock-granularity assertion sensitivity (`StalePaidOrderReconciliationIntegrationTest.test1`) comparing `Instant` microsecond vs. nanosecond precision.

---

## 🚀 Local Development & Quick Start

### Prerequisites
- **Java 21 (JDK)** — Eclipse Temurin recommended
- **Node.js 20+** & **npm 10+**
- **Python 3.10+** (for the MQTT simulator & hardware scripts)
- **PostgreSQL 16+** (optional for local dev; tests use H2 in-memory by default)

### 1. Database Setup (Optional for Local Postgres)
```bash
psql -U postgres -h localhost -f scripts/setup_dev_db.sql
```

### 2. Run Backend (`http://localhost:8080`)
```bash
cd backend
./mvnw test              # Run backend test suite
./mvnw spring-boot:run   # Start API server (Flyway applies V1..V5 automatically)
```

### 3. Run Frontend (`http://localhost:5173`)
```bash
cd frontend
npm install
npm test                 # Run 112 Vitest tests
npm run build            # Type-check & production Vite build
npm run dev              # Start Vite dev server
```
- **Customer View:** `http://localhost:5173/machine/VM001` (or `http://localhost:5173/?machineId=VM001&view=order`)
- **Admin Reconciliation:** `http://localhost:5173/admin/reconciliation`

### 4. Run MQTT Device Simulator or Check Physical ESP32-C3
```bash
# Option A: Software Simulator
cd device-simulator
pip install -r requirements.txt
python -m unittest test_simulator.py -v
python simulator.py

# Option B: Check physical ESP32-C3 online heartbeat & test slot dispense
python scripts/check_esp32_online.py
python scripts/test_esp32_dispense.py 1 1   # Slot 1, Round 1
```

---

## 📚 Documentation

- **[`PRODUCT_SPEC.md`](./PRODUCT_SPEC.md)** — Full functional specification and system rules
- **[`docs/API_CONTRACT.md`](./docs/API_CONTRACT.md)** — REST API endpoints, payloads, error codes, and auth rules
- **[`docs/MQTT_CONTRACT.md`](./docs/MQTT_CONTRACT.md)** — MQTTS topic schema, QoS guarantees, and two-phase event flow
- **[`docs/DEPLOYMENT.md`](./docs/DEPLOYMENT.md)** — Cloud deployment guide (Neon, Render, Vercel, EMQX Cloud)
- **[`docs/LOCAL_E2E_TEST_GUIDE.md`](./docs/LOCAL_E2E_TEST_GUIDE.md)** — Local end-to-end verification walkthrough
- **[`docs/SOFTWARE_HANDOVER_REPORT.md`](./docs/SOFTWARE_HANDOVER_REPORT.md)** — Software audit and handover report
- **[`docs/cad/1.SLDPRT`](./docs/cad/1.SLDPRT)** — SolidWorks 3D mechanical CAD model

---

## 🔒 Security Principles

1. **No Secrets in Version Control:** `.env`, database credentials, SePay API keys, and Wi-Fi/MQTT credentials must stay out of Git (use `.env.example` templates).
2. **Hardened Admin Sessions:** Admin JWTs are signed with HMAC-SHA256 and stored in `HttpOnly`, `SameSite=Lax` cookies (`Secure` in HTTPS environments), with mandatory `X-Requested-With: XMLHttpRequest` CSRF verification.
3. **Fail-Safe Hardware Actuation:** On boot, power loss, stale `expiresAt`, or invalid SNTP clock state, the ESP32-C3 keeps all servo PWM outputs at `SERVO_STOP (90°)` and never replays completed `commandId`s.

---

<div align="center">
  <sub>Built for the <b>FreshVend Smart Vending Machine Prototype</b> project <code>[HKI2627] - [012012213602]</code>.<br/>Special thanks to <b>Prof. Nguyễn Văn Chiến</b> for guidance and feedback on our Java Programming project.</sub>
</div>
