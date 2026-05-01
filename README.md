# homewarden_app

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Backend + MySQL (phpMyAdmin)

This repository now includes a simple PHP backend in `backend/`:

- `backend/config.php` - MySQL connection settings
- `backend/register.php` - user registration
- `backend/login.php` - user login
- `backend/save_resource.php` - save resource
- `backend/save_subscription.php` - save subscription
- `backend/save_finance_operation.php` - save income/expense operation
- `backend/save_note.php` - save calendar note
- `backend/save_budget_plan.php` - save budget limits
- `backend/save_finance_category.php` - save custom income/expense category
- `backend/update_subscription_state.php` - update pause/date state
- `backend/delete_subscription.php` - delete subscription
- `backend/load_user_data.php` - load all user data after login
- `backend/schema.sql` - database schema

Flutter calls these endpoints from `lib/data/auth_api_service.dart`.

Before running:

1. Start Apache and MySQL (for example, via XAMPP).
2. Open phpMyAdmin and import `backend/schema.sql` (recommended into a fresh `homewarden_db`).
3. Put `backend/` contents into your web root (for XAMPP: `htdocs/homewarden_api`).
4. Make sure DB credentials in `backend/config.php` are correct.
5. Keep API base URL as `http://localhost:8080/homewarden_api` in app code.
6. If app runs on a physical Android phone via USB, run:
   - `adb reverse tcp:8080 tcp:80`
   Then phone can use your laptop `localhost` without IP setup.
