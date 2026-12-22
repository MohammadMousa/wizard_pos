# Wizard POS

The cashier till for Wizard, a multi-store retail system. It is a Flutter app
for web, Android and Linux, in English and Arabic (right to left), and works
against the [Wizard backend](https://github.com/MohammadMousa/wizard).

[![Watch the Wizard video tour](https://img.youtube.com/vi/CQsAerFCw7w/hqdefault.jpg)](https://youtu.be/CQsAerFCw7w)

*Watch the video tour.*

| Project | What it is |
|---|---|
| [wizard](https://github.com/MohammadMousa/wizard) | Backend and REST API |
| **wizard_pos** (this repo) | Cashier till |
| [wizard_admin](https://github.com/MohammadMousa/wizard_admin) | Admin portal |
| [wizard_client](https://github.com/MohammadMousa/wizard_client) | Customer app |

---

## Screenshots

![Sale screen with product photos, categories and a cart with offers applied](docs/screenshots/pos/01-sale.png)

*Selling: scan, search or tap products; offers apply by themselves.*

![Payment window with a cash amount, quick amounts and the change due](docs/screenshots/pos/02-cash-payment.png)

*Taking cash, with the change worked out.*

![Sale complete with the customer's e-receipt QR code and print buttons](docs/screenshots/pos/03-e-receipt.png)

*After the sale: the customer scans the QR for their e-receipt, or you print it.*

![Today's orders with the chosen order's items, totals and print buttons](docs/screenshots/pos/04-todays-orders.png)

*Today's orders, with reprint and return.*

![Open shift showing the expected drawer cash, cash movements and sales](docs/screenshots/pos/05-shift.png)

*The shift: drawer, cash in and out, and sales.*

![Customer return with today's receipts and the items chosen for refund](docs/screenshots/pos/06-return.png)

*Returning items from a receipt.*

---

## What it does

**Selling**
- Barcode scanning with a USB or Bluetooth scanner or the camera, plus search and categories
- Products sold by weight, or by unit such as cartons and boxes
- Offers, coupons and cashier discounts within the company limit
- Hold a sale and resume it later
- Optional customer on a sale, with their purchase history

**Payment**
- The payment methods enabled for the branch, including cash and card
- Split one sale across several payments
- Sell all or part of a sale on a customer's account
- Receipts and invoices to print or download

**After the sale**
- Today's orders for this till or the whole branch
- Returns, refunds and exchanges
- Shifts: opening cash, cash in and out, and the difference at closing
- Low-stock and expiry warnings

**Offline (Android and Linux)**
- The company chooses how the till uses its saved copy of the catalogue:
  off (server only), caching (server first, saved copy when it cannot be
  reached) or full (saved copy first, sales sent in the background, quick on
  a slow link)
- Without a connection only cash can be taken; a banner shows the state and
  the sales waiting to be sent
- With a connection, card and QR-link payments work in every mode: the sale
  is passed to the server first
- The web till needs a connection

**Planned**
- Thermal printer and cash drawer drivers
- A real card terminal (SoftPOS or Mada)
- Receipts by SMS, email or WhatsApp from the till
- E-invoicing at the till

**Setup**
- A terminal is activated with a one-time code or QR scan, if the company
  uses codes; otherwise by signing in
- Cashiers sign in with a username and PIN
- Arabic and English, light and dark themes, and the Saudi Riyal symbol

---

## Running locally

Start the backend first, then:

```bash
flutter pub get

# Web
flutter run -d chrome --web-port=4002 --dart-define=API_BASE_URL=http://localhost:8081

# Linux
flutter run -d linux --dart-define=API_BASE_URL=http://localhost:8081

# Android emulator
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8081
```

## Server address

The app uses the first of these that is set:

1. **Custom Connection**, switched on in Settings → Server Connection
2. Web only: `config.json` served next to the app, so the server can be changed
   without rebuilding
3. `API_BASE_URL` given at build or run time
4. A local default on port 8081

## Release build (Android)

Settings for each environment live in `config/` (git-ignored; only the
`*.example.json` templates are committed).

```bash
cp config/prod.example.json config/prod.json   # then fill in the real values
scripts/build_release.sh prod                  # bumps the version, builds the APK
```

---

## Development

```bash
flutter analyze
flutter test
flutter gen-l10n   # after editing lib/l10n/*.arb
```

| Folder | Holds |
|---|---|
| `lib/screens`, `lib/widgets` | Screens and their parts |
| `lib/state` | Sign-in, cart, shift and other app state |
| `lib/services` | Server calls, scanner, sounds, saved preferences |
| `lib/data` | Local database, offline sales and catalogue copy |
| `lib/l10n` | English and Arabic text |

**Stack:** Flutter, Provider, Drift (local database), `mobile_scanner`.

A **demo card reader** switch in Settings approves card payments without a
reader, for demonstrations only. Never turn it on in a real shop.
