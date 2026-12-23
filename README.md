# Bajbalkar Ropvatika App (BRC)

Client applications for the Bajbalkar Ropvatika (BRC) platform:

- `apps/customer/` — Flutter customer Android application
- `apps/consultant/` — Flutter agronomist & consultant triage application
- `apps/web/` — React 19 + TypeScript administrative web console

## Configuration Note

Environment files (`.env`), Firebase configuration (`google-services.json`), and Android release signing credentials (`key.properties`, `*.jks`, `*.keystore`) are intentionally excluded from version control. See `apps/customer/android/key.properties.example` for release signing setup.
