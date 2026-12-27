<p align="center">
  <img src="docs/brand/checkpoints-blueprint.png" alt="Checkpoints Blueprint Logo" width="132" />
</p>

<h1 align="center">Checkpoints — Metas 2027</h1>

<p align="center">
  App móvil en <strong>Flutter</strong> con <strong>Riverpod</strong> y <strong>Clean Architecture</strong> para definir, medir y encadenar tus metas de 2027.
</p>

---

## Filosofía: cada meta es un Checkpoint

Una meta lograda no tiene por qué terminar ahí. En **Checkpoints**, cada logro completado puede desbloquear una **meta consecuente**, construyendo cadenas de evolución continua a lo largo del año (por ejemplo: *Correr 5 km → Correr 10 km → Medio Maratón*).

## Funcionalidades principales

- **Horizontes de 2027:**
  - **Meta del Año:** Meta principal destacada en el tablero de inicio.
  - **Metas por Mes:** Navegador de Enero a Diciembre 2027 con filtros por categoría y avance mensual.
  - **Metas Sin Fecha:** Logros abiertos para cumplir a lo largo del año (con opción de mover a un mes específico en cualquier momento).
- **Dos modos de seguimiento:**
  - **Directas:** Completado en un toque.
  - **Por progreso:** Meta objetivo, unidad libre (`km`, `MXN`, `libros`, `sesiones`, etc.), botones rápidos de suma (`+1`, `+5`, `+10` configurables), registro con nota opcional e historial cronológico con deshacer.
- **Cadenas de Consecuentes:** Al completar cualquier meta, la app celebra el logro y ofrece crear el siguiente checkpoint heredando categoría y enlazando la ruta visual completa (`CP #1 → CP #2 → CP #3`).
- **Categorías de logros:**
  - `Personal` · `Logros Físicos` · `Económicos` · `Del Carro` · `Relaciones` · `Plenitud Psicológica` (más creación de categorías personalizadas).
- **Offline-first + Respaldo JSON:** Todo se guarda localmente en el dispositivo, con exportación e importación de respaldo en formato JSON.
- **Tema adaptable:** Modo Oscuro, Claro o Automático según el sistema.
- **Splash Screen obligatoria y sistema de movimiento:** Animación de entrada con la cinta y flecha del logo rodeando el círculo esmeralda central con curva `easeInOut` + `elasticOut` y salida hacia la esquina superior derecha (sin corte en primer inicio y repetible desde Ajustes), además de anillos orbitales de progreso, barras con punta de flecha, celebración animada y transiciones diagonales a `45°`.

## Arquitectura (Clean Architecture + Riverpod)

```text
lib/
├── core/
│   ├── constants/        # Categorías base, meses 2027, íconos
│   ├── theme/            # Tema oscuro y claro (Charcoal & Emerald)
│   └── utils/            # Formateadores numéricos y de fechas
└── features/
    └── goals/
        ├── domain/       # Dart puro: entidades, repositorio abstracto y casos de uso
        ├── data/         # DTOs JSON, datasource local (SharedPreferences) y repositorio
        └── presentation/ # Riverpod 3 (AsyncNotifier / Notifier), pantallas y widgets
```

## Cómo ejecutar

```bash
flutter pub get
flutter test
flutter analyze
flutter run
```
