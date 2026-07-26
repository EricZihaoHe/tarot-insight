# Permissions

Arcana has one operating-system permission and no user roles or accounts.

| Resource | Operation | Allowed actor | Enforcement | Denied behavior |
|---|---|---|---|---|
| Camera | Read frames for AR tracking | Device user after system consent | iPadOS camera permission | AR cannot start; standard readings remain available |
| Local reflections | Create, read, edit, export | Person using the unlocked device | Device sandbox | Other apps cannot directly access the store |
| Preferences | Read and update | Person using the unlocked device | Device sandbox | Other apps cannot directly access Arcana UserDefaults |
| Exported PDF | Write | Device user through system picker | Files picker and destination provider | Export reports failure; source data remains unchanged |

Arcana does not request location, contacts, microphone, notifications, tracking, photo-library, or health-data access. There is no row-level security because there is no shared server database.

