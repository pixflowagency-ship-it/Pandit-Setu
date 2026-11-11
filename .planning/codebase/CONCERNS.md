---
last_mapped_commit: 7f07066cb9c902c194425d994e226c56bd6ba635
last_mapped_at: 2026-11-11
---
# Codebase Concerns

**Analysis Date:** 2026-11-11

## Tech Debt

**SMS Gateway Production Configuration:**
- Issue: `FAST2SMS_API_KEY` is not populated in `.env`; development relies on `mockOtp` returned in HTTP API responses
- Files: `src/services/sms.service.ts`, `src/services/auth.service.ts`, `.env.example`
- Impact: Real SMS messages are not dispatched to user mobile numbers until client production credentials are provided
- Fix approach: Provision client Fast2SMS account, register approved DLT SMS template in India, and set `FAST2SMS_API_KEY` in production environment

**Large Single-File Flutter Screen Widgets:**
- Issue: Several mobile screens exceed 1,500 lines of code in a single file
- Files: `frontend/pandit_ssetu/lib/screens/pooja_booking_flow_screen.dart` (~2,250 lines), `frontend/pandit_ssetu/lib/screens/pandit_onboarding_screen.dart` (~1,700 lines), `frontend/pandit_ssetu/lib/screens/pandit_dashboard_screen.dart` (~1,200 lines)
- Impact: Increased maintenance overhead and potential widget rebuild performance impact
- Fix approach: Extract nested steps, modals, and custom form cards into dedicated sub-widgets in `frontend/pandit_ssetu/lib/widgets/`

## Known Bugs

**Physical Device Emulator Loopback Default:**
- Symptoms: Connecting a physical Android device via USB without `--dart-define` attempts to connect to `10.0.2.2:5000` (which is emulator-only)
- Files: `frontend/pandit_ssetu/lib/config/api_config.dart`
- Trigger: Launching the app on a physical phone without reverse port forwarding or build-time definition
- Workaround: Execute `adb reverse tcp:5000 tcp:5000` and run with `--dart-define=API_BASE_URL=http://localhost:5000/api/v1` or use LAN IP

## Security Considerations

**CORS Origin Wildcard in Development:**
- Risk: `CORS_ORIGIN=*` allows any web domain to query API when enabled
- Files: `src/app.ts`, `src/config/env.ts`
- Current mitigation: `getAllowedOrigins()` parses strict origin arrays in production
- Recommendations: Maintain strict whitelist of authorized web domains (Admin Portal and customer web app) in production `.env`

**Single-Use OTP Storage Destruction:**
- Risk: Rapid multiple taps on OTP verification button could trigger concurrent requests
- Files: `src/services/otp.service.ts:53`, `frontend/pandit_ssetu/lib/screens/pandit_login_screen.dart`
- Current mitigation: Mobile UI has `_isLoading` guard preventing concurrent submissions; Redis `del` ensures OTP single-use security
- Recommendations: Rate limit `POST /api/v1/auth/verify-otp` by IP and phone to prevent brute-force attacks

## Performance Bottlenecks

**Large Store Catalog Pagination:**
- Problem: The store product database contains 1,267+ active items
- Files: `src/controllers/products.controller.ts`, `frontend/pandit_ssetu/lib/screens/shop_screen.dart`
- Cause: Fetching large limits or unindexed text searches could degrade response times under high concurrency
- Improvement path: Query uses indexed categories, pagination (`limit=20`), and client debounce timer (`_debounceTimer`) during live search

## Fragile Areas

**WSL Hyper-V Virtual Ethernet Routing:**
- Files: `src/config/db.ts`, `.env`
- Why fragile: Windows developers running PostgreSQL inside WSL2 have changing IP addresses (e.g. `172.31.66.185`) across reboots
- Safe modification: Use a fixed Docker Compose setup or host port forwarding so `localhost:5432` maps consistently
- Test coverage: Verified with database connection probes on startup

## Scaling Limits

**In-Memory Redis Geohash Rooms:**
- Current capacity: Single Redis instance handling thousands of pandit location updates
- Limit: Memory limits when tracking hundreds of thousands of concurrent real-time locations
- Scaling path: Introduce Redis Cluster or separate geohash caching cluster for spatial operations

## Dependencies at Risk

**xlsx (SheetJS):**
- Risk: Community edition of `xlsx` (^0.18.5) has known audit advisories for prototype pollution when parsing untrusted user files
- Files: `package.json`, `src/db/import_pooja_excel.ts`
- Impact: Minimal since it is only invoked via CLI npm scripts for administrator catalogue seeding
- Migration plan: Consider migrating to `exceljs` for production runtime file processing

## Missing Critical Features

**Production Keystore Release Signing:**
- Problem: APK currently generated with debug or standard signing key
- Blocks: Google Play Store upload requires client's official `.jks` production release keystore and alias credentials

**Live Video Call Credentials:**
- Problem: `AGORA_APP_ID` and `AGORA_APP_CERTIFICATE` need client account creation for remote E-Pooja streaming

## Test Coverage Gaps

**Push Notification FCM Delivery:**
- What's not tested: Real push notification delivery to physical device background tokens
- Files: `src/services/notification.service.ts`
- Risk: Device token revocation or payload format changes might go unnoticed without E2E device testing
- Priority: Medium

---

*Concerns audit: 2026-11-11*
