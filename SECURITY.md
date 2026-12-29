# Security Policy

## Privacy & Data Handling

Phase 10 Scorekeeper is an offline-only iOS app:
- All active games, preferences, and game history are stored locally on-device via `UserDefaults`.
- The app makes **no network requests**, collects **no analytics or telemetry**, and includes **no third-party SDKs**.

## Signing & Secrets Hygiene

- Personal Apple Development Team IDs and private bundle identifiers must stay in `Config/Local.xcconfig`, which is excluded via `.gitignore`.
- Never commit `.mobileprovision`, `.p12`, `.cer`, `.p8`, `.key`, or `.env` files.

## Reporting a Vulnerability

If you discover a security issue in this repository, please use GitHub's **Private Vulnerability Reporting** feature on the repository's **Security** tab (or open a private advisory) rather than filing a public issue.
