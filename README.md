# Teenti App (Hema la biashara yako)

**Teenti** is a comprehensive, modern mobile Point of Sale (POS), inventory management, and business analytics application built for retail businesses in Tanzania and East Africa.

---

## 🌟 Key Features

### 🛒 Point of Sale (Till) & Checkout
* **Fast Checkout**: Easily add products to cart, adjust quantities, and calculate totals in real-time.
* **Multiple Payment Methods**: Supports Cash, Mobile Money (M-Pesa, Tigo Pesa, Airtel Money), Card, and Credit / Invoice.
* **Instant Stock Checks**: Prevents selling items beyond available inventory.

### 🧾 Receipts & Sales Tracking
* **Digital & Printable Receipts**: Generates clear, professional receipts complete with receipt numbers (e.g. `R-00101`), shop details, cashier info, and itemized totals.
* **Tanzania VAT Compliance**: Supports VAT-inclusive pricing, configurable VAT rates (default 18%), and Taxpayer Identification Number (TIN) display.
* **Sales History**: Complete log of past transactions with filtering and detailed views.

### 📦 Inventory & Stock Control
* **Product Catalog**: Manage selling price, buying cost, and stock quantities.
* **Stock Alerts**: Automatic low-stock warnings (e.g. stock ≤ 5) and out-of-stock indicators.
* **Stock Adjustments**: Track stock modifications and product updates across branches.

### 🏢 Multi-Shop & Role-Based Access Control
* **Multi-Branch Support**: Seamlessly switch between multiple shop locations (e.g., Kariakoo Branch, Mwenge Branch).
* **Granular Permissions**: 
  * **Owner**: Full access to sales, stock, profit analytics, multi-shop creation, and VAT/TIN settings.
  * **Manager**: Manage stock, view reports, process sales, and oversee branch operations.
  * **Sales Staff / Cashier**: Till access, sales processing, and stock viewing.
  * **Accountant**: Collections and financial report access.

### 📊 Dashboard & Financial Analytics
* **"My Day" Daily Summary**: Real-time sales totals and cash drawer reconciliations for cashiers.
* **Profit & Loss Analytics**: Track Gross Sales, Cost of Goods Sold (COGS), Net Profit, and Tax liabilities.
* **Customer Management & Collections**: Track customer records and outstanding credit/payments.

---

## 🎨 Design & Branding
* **Primary Theme Color**: Modern Vibrant Orange (`#F97316`).
* **Design System**: Material 3 with customized inputs, buttons, card layouts, and dialogs.
* **Custom Logo**: Vector-drawn tent arrow emblem built using Flutter's `CustomPainter`.

---

## 🛠️ Tech Stack & Architecture

* **Framework**: [Flutter](https://flutter.dev/) (Dart)
* **Design System**: Material 3
* **State Management**: Reactive `AppState` notifier with `ListenableBuilder`
* **API / Data Layer**: Layered `ApiService` architecture supporting REST API backends with mock fallback for offline/demo operation.

---

## 🚀 Getting Started

### Prerequisites
* [Flutter SDK](https://docs.flutter.dev/get-started/install) (v3.0 or higher)
* Android Studio / VS Code with Flutter extension
* Android Emulator, iOS Simulator, or connected physical device

### Installation & Running

1. **Clone the repository:**
   ```bash
   git clone https://github.com/your-username/TeentiApp.git
   cd TeentiApp
   ```

2. **Install dependencies:**
   ```bash
   flutter pub get
   ```

3. **Run static analysis & tests:**
   ```bash
   flutter analyze
   flutter test
   ```

4. **Run the application:**
   ```bash
   # Run on connected Android emulator or physical phone
   flutter run

   # Run on Chrome for Web preview
   flutter run -d chrome
   ```

---

## 📄 License
Copyright © Teenti. All rights reserved.
