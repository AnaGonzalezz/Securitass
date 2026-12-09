# Flutter App Skeleton (Diseño basado en EVA)

Esqueleto modular en Flutter diseñado con separación clara de responsabilidades por paquetes/carpetas.

## Estructura de carpetas (`lib/`)

- `constants/`: Colores corporativos (`colors.dart`) y constantes/rutas globales (`app_constants.dart`).
- `commons/`: Tema Material 3, tipografía (`Outfit` + `Figtree` en `style.dart`) y utilidades de red (`network_utils.dart`).
- `utils/`: Extensiones de UI (`extensions.dart`) y formateo de fechas (`date_format_helper.dart`).
- `models/`: Modelos de datos del dominio (`user_model.dart`).
- `data/`: Contexto de persistencia local (`database_context.dart`).
- `helpers/`: Helpers de almacenamiento y utilidades (`storage_helper.dart`).
- `services/`: Servicios globales de ciclo de vida (`app_lifecycle_service.dart`).
- `controllers/`: Controladores de estado con GetX (`auth_controller.dart`, `navigation_controller.dart`).
- `widgets/`: Componentes UI reutilizables (`app_button.dart`, `app_text_field.dart`, `app_card.dart`, `app_dialog.dart`, `custom_drawer.dart`).
- `screens/`: Vistas organizadas por flujo (`onboarding/`, `auth/`, `dashboard/`).

## Verificación

```bash
flutter pub get
flutter analyze
flutter test
```
