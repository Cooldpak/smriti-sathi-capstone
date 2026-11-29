# System architecture

```mermaid
flowchart LR
  Patient[Flutter patient app<br/>SQLite session queue] <-->|REST / queued sync| API[FastAPI application]
  Caregiver[Caregiver web dashboard] <-->|JWT REST| API
  Doctor[Authorized clinician] <-->|JWT REST| API
  Admin[Administrator] <-->|JWT REST| API
  API --> Services[Profile · Games · Adaptive rules<br/>Reminders · Analytics · Alerts]
  Services --> DB[(PostgreSQL production<br/>SQLite development)]
  Services --> Adapt[Transparent adaptive scoring]
```

## Use cases
```mermaid
flowchart LR
 Patient((Patient)) --> Games[Play cognitive activities]
 Patient --> Rem[Respond to reminders]
 Patient --> Voice[Use voice / language settings]
 Caregiver((Caregiver)) --> Profile[Create patient profile]
 Caregiver --> Set[Manage reminders]
 Caregiver --> Review[Review engagement and alerts]
 Doctor((Doctor / therapist)) --> Reports[Review authorized reports]
 Admin((Administrator)) --> Content[Manage users and localized content]
```

## Data model
```mermaid
erDiagram
  USER ||--o{ PATIENT : cares_for
  PATIENT ||--o{ GAME_SESSION : completes
  PATIENT ||--o{ REMINDER : receives
  PATIENT ||--o{ ALERT : generates
  USER { int id string email string role }
  PATIENT { int id int caregiver_id string name string language boolean consent }
  GAME_SESSION { int id int patient_id string client_id float score int level }
  REMINDER { int id int patient_id string title datetime due_at string status }
  ALERT { int id int patient_id string message boolean acknowledged }
```

## DFD level 0
```mermaid
flowchart LR
 P[Patient] -->|activity, reminder response| S((Smriti Sathi))
 C[Caregiver] -->|profiles, reminders, review requests| S
 D[Clinician] -->|authorized report request| S
 A[Administrator] -->|content / account management| S
 S -->|activities and reminders| P
 S -->|reports and alerts| C
 S -->|activity summaries| D
 S -->|administrative views| A
```

## DFD level 1
```mermaid
flowchart LR
 P[Patient] --> P1((1 Profile and access))
 C[Caregiver] --> P1
 P --> P2((2 Games and session capture))
 P2 --> P3((3 Adaptive level selection))
 P3 --> P2
 C --> P4((4 Reminder management))
 P --> P4
 P2 --> P5((5 Analytics))
 P4 --> P6((6 Alerts and sync))
 P1 <--> D1[(Users / profiles)]
 P2 <--> D2[(Sessions)]
 P4 <--> D3[(Reminders)]
 P5 <--> D2
 P6 <--> D4[(Alerts / sync ledger)]
```

## Overall flow
```mermaid
flowchart TD
 Start([Open app]) --> Online{Network available?}
 Online -->|yes| Auth[Authenticate and sync]
 Online -->|no| Local[Use cached content and local queue]
 Auth --> Home[Accessible home]
 Local --> Home
 Home --> Choice{Activity}
 Choice --> Game[Play game]
 Game --> Score[Calculate activity score and next level]
 Score --> Save[Save session and queue sync]
 Choice --> Reminder[View / complete reminder]
 Save --> Home
 Reminder --> Home
```

## Adaptive difficulty
```mermaid
flowchart TD
 A[Session metrics] --> B[Clamp accuracy, time, errors to 0..1]
 B --> C[Score = .5A + .3(1-T) + .2(1-E)]
 C --> D{Score < .50?}
 D -->|yes| L[Reduce level, minimum 1]
 D -->|no| E{Score >= .80 twice consecutively?}
 E -->|yes| H[Raise level, maximum 10]
 E -->|no| M[Keep current level]
 L --> N[Store activity observation]
 H --> N
 M --> N
```

## Game session sequence
```mermaid
sequenceDiagram
  actor Patient
  participant App as Flutter app
  participant API as FastAPI
  participant DB as Database
  Patient->>App: Complete activity
  App->>App: Calculate accuracy, time, errors
  App->>API: Submit session with idempotency key
  API->>DB: Check client_id and relationship
  API->>API: Score and select next level
  API->>DB: Persist session
  API-->>App: Score and next level
```

## Offline sync sequence
```mermaid
sequenceDiagram
  participant App
  participant SQLite as Local SQLite queue
  participant API
  participant DB as PostgreSQL
  App->>SQLite: Store session with stable client_id
  App->>SQLite: Mark pending
  App->>API: Retry pending items on reconnect
  API->>DB: Insert once by unique client_id
  API-->>App: Accepted or already received
  App->>SQLite: Mark synced
```

## Deployment
```mermaid
flowchart LR
 Android[Android Flutter app] -->|HTTPS| Proxy[TLS reverse proxy]
 Browser[Caregiver browser] -->|HTTPS| Proxy
 Proxy --> API[FastAPI containers]
 API --> PG[(Managed PostgreSQL)]
 Android --> Device[(SQLite + local alarms)]
```
