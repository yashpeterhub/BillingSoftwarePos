# Shringar Mandir POS System - Authentication Portal

This directory was designated for the **Authentication & Registration System** for new and existing clients/customers. The complete, premium implementation is integrated inside the core application.

## 🚀 Overview of Implemented Features

1. **🔒 Secure & Seamless Login (`lib/screens/login_screen.dart`)**
   - Elegant user interface with responsive layouts, modern input styling, and custom brand icon representation.
   - Fully supports **Email ID** and **Password** inputs.
   - Dynamic validation checks for proper email formats and secure password lengths.
   - Instant authentication feedback via premium custom **SnackBars** for successful login or incorrect credentials.
   - **Password visibility toggle** (eye icon) for a premium user experience.

2. **🆕 Premium Registration for New Clients (`lib/screens/register_screen.dart`)**
   - Access to registration from the login screen ("Register Here").
   - Captures client credentials:
     - **Full Name**
     - **Contact Number** (Phone with formatting validation)
     - **Email ID**
     - **Password** and **Confirm Password**
   - Automatically synchronizes with **Supabase Backend Services**.
   - Handles double password confirmation mismatch checks to prevent user typos.

3. **☁️ Supabase Backend Integration (`lib/services/supabase_service.dart`)**
   - Registered users are instantly saved to the Supabase **Authentication Backend**, automatically saving metadata like full name and phone number.
   - In addition to standard authentication, the service attempts to write new client records directly to a database table (e.g., `clients` or `profiles`) to make dashboard management and data relations seamless.
   - Uses a graceful try-catch fallback, ensuring new registrations succeed even during transient database sync updates.

4. **🔄 Main Application Navigation & Connection (`lib/screens/splash_screen.dart`)**
   - Integrated check into the initial loading splash screen.
   - If a valid session exists in Supabase, the app navigates directly to the POS dashboard (`HomeScreen`).
   - If no user is authenticated, the app gently routes them to the `LoginScreen`.
   - **Logout Functionality:** Cashiers or clients can log out from the top-right popup menu on the billing screen, which invokes a confirmation dialog, terminates the Supabase session, and safely resets the app back to the login screen.

---

## 🛠️ Verification & Next Steps

When running the application (either on an Emulator, physical device, or web port):
- The splash screen will read the Supabase Client Auth status.
- If not signed in, you will be presented with a beautiful, modern green-hued emerald Login form.
- You can register a new account under **Register Here**, fill in the fields, and notice that they instantly write records into the backend.
