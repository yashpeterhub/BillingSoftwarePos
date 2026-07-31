# ShopBill — Flutter POS Billing App

A complete Point of Sale (POS) billing application for retail shops with barcode scanning, product management, and bill history.

---

## Features

- **Barcode Scanner** — Scan product barcodes using phone camera (mobile_scanner)
- **Smart Cart** — Auto-adds scanned products; increments qty if already in cart
- **Product Database** — SQLite local database (fully offline)
- **Bill Generation** — Itemized bills with discount support
- **Receipt View** — Clean receipt dialog after checkout
- **Product Manager** — Add, edit, delete products with barcode scan support
- **Bill History** — All past bills with expandable item breakdown
- **Dashboard** — Today's bill count, revenue, and product count

---

## Project Structure

```
lib/
├── main.dart
├── db/
│   └── database_helper.dart       ← SQLite: all queries
├── models/
│   ├── product.dart
│   ├── cart_item.dart
│   ├── bill.dart
│   └── bill_item.dart
├── providers/
│   ├── cart_provider.dart         ← Cart state (Provider)
│   ├── product_provider.dart      ← Product CRUD
│   └── bill_provider.dart         ← Bill save & history
└── screens/
    ├── home_screen.dart            ← Dashboard + BottomNav
    ├── billing_screen.dart         ← Scanner + Cart
    ├── checkout_screen.dart        ← Finalize + Receipt
    ├── product_list_screen.dart    ← Product listing
    ├── add_edit_product_screen.dart← Add/Edit form
    └── bill_history_screen.dart    ← Past bills
```

---

## Setup Instructions

### 1. Prerequisites
- Flutter SDK 3.x installed
- Android Studio or VS Code with Flutter plugin
- Android device/emulator (API 21+) or iOS device/simulator (iOS 13+)

### 2. Get dependencies
```bash
flutter pub get
```

### 3. Android — Camera Permission
The `android/app/src/main/AndroidManifest.xml` already includes:
```xml
<uses-permission android:name="android.permission.CAMERA" />
```
No extra step needed.

### 4. iOS — Camera Permission
The `ios/Runner/Info.plist` already includes:
```xml
<key>NSCameraUsageDescription</key>
<string>ShopBill uses the camera to scan product barcodes for billing.</string>
```
No extra step needed.

### 5. Run the app
```bash
flutter run
```

---

## Sample Data

The app seeds 5 sample products on first launch so you can test immediately:

| Barcode       | Name                 | Price  |
|--------------|----------------------|--------|
| 8901030890013| Maggi Noodles 70g    | ₹14.00 |
| 8906001320015| Parle-G Biscuits 250g| ₹20.00 |
| 8901063151155| Tata Salt 1kg        | ₹28.00 |
| 8901030000010| Amul Butter 100g     | ₹55.00 |
| 8901030000027| Sunlight Soap 150g   | ₹35.00 |

---

## How to Use

### Billing Flow
1. Open **Billing** tab
2. Point camera at any product barcode
3. Product is automatically added to cart
4. Adjust quantities using + / − buttons
5. Tap **Generate Bill**
6. Optionally apply discount
7. Tap **Save & Generate Bill** → Receipt shown

### Product Management
1. Open **Products** tab
2. Tap **+ Add Product** (FAB)
3. Fill Name, Barcode (or tap scan icon), Price, Stock
4. Tap **Add Product**
5. Tap any product to edit; swipe left to delete

---

## Dependencies

```yaml
sqflite: ^2.3.3           # Local SQLite database
mobile_scanner: ^5.2.3    # Barcode/QR scanner
provider: ^6.1.2          # State management
intl: ^0.19.0             # Date formatting
pdf: ^3.10.8              # PDF generation (future)
printing: ^5.13.1         # Print/share (future)
share_plus: ^10.0.2       # Share receipts
audioplayers: ^6.1.0      # Beep on scan (optional)
```

---

## Customization

- **App name**: Change `ShopBill` in `main.dart` AppBar and `pubspec.yaml`
- **Primary color**: Change `Color(0xFF1D9E75)` throughout to your brand color
- **Currency**: Replace `₹` with your currency symbol
- **Add GST**: Extend the `bills` table with a `tax` column and update `CheckoutScreen`
