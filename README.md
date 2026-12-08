# Teenti App

Teenti is a Flutter Point of Sale (POS) and inventory management mobile application for retail businesses in Tanzania and East Africa.

## Features

### Point of Sale (Till)
- Product catalogue search and cart management
- Support for Cash, Mobile Money (M-Pesa, Tigo Pesa, Airtel Money), Card, and Invoice
- Real-time stock checks during checkout
- Quick cash denomination chips and quantity steppers

### Receipts & Sales
- Printable and WhatsApp-shareable receipts
- Itemized sales receipts with receipt numbers, cashier details, and shop information
- Tanzania VAT support (18% VAT rate, VAT-inclusive pricing, and TIN display)
- Complete sales history with date filters and voiding support

### Inventory & Stock
- Product management with buying price, selling price, and stock levels
- Automatic low stock and out of stock indicators
- Stock intake, counts, and inter-branch transfers

### Multi-Shop & User Permissions
- Single and multi-branch management
- Permission-based access control for Owners, Managers, Sales Staff, and Accountants

### Reports & Analytics
- Daily cashier shift summary ("My Day")
- Sales revenue, cost of goods sold, profit calculations, and payment breakdown reports
- Customer purchase records and collections tracking

## Tech Stack

- **Framework**: Flutter (Dart)
- **UI**: Material 3
- **State Management**: `AppState` ListenableBuilder
- **Color Theme**: Brand Orange (`#D84D1F`)

## Getting Started

### Prerequisites

- Flutter SDK (3.0 or higher)
- Android Studio or VS Code with Flutter extension
- Connected Android device or emulator

### Development Setup

1. Fetch dependencies:
   ```bash
   flutter pub get
   ```

2. Run static analysis:
   ```bash
   flutter analyze
   ```

3. Start the application:
   ```bash
   flutter run
   ```

## License

Copyright © Teenti. All rights reserved.
