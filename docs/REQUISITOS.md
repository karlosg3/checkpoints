# Checkpoints — Especificación de Requisitos (2027)

## Visión del Producto
**Checkpoints** es una aplicación móvil diseñada para definir y seguir tus metas de **2027** bajo una premisa central: *ninguna meta tiene por qué terminar al completarse*. Cada meta lograda actúa como un **checkpoint** que puede desbloquear o encadenar una **meta consecuente**, permitiendo registrar la evolución completa de tus objetivos.

## Horizontes Temporales (2027)
1. **Meta del Año:** Objetivo principal destacado en el tablero de inicio.
2. **Metas por Mes (Ene–Dic 2027):** Planeación mensual con navegación rápida por los 12 meses y conteo de avance.
3. **Metas Sin Fecha:** Logros abiertos para cumplir en cualquier momento del año, con posibilidad de moverlos a un mes específico.

## Tipos de Medición
- **Directas:** Metas binarias (`Activa` → `Completada`) completables en un toque.
- **Por Progreso:** Metas acumulativas con valor objetivo, unidad personalizable (`km`, `MXN`, `libros`, etc.), botones rápidos de suma (`+1`, `+5`, `+10` editables), registro manual con nota opcional e historial cronológico con deshacer.

## Cadenas de Consecuentes
- Al completar cualquier meta, la app muestra un diálogo de celebración con acceso directo a crear el siguiente checkpoint consecuente.
- Cada consecuente hereda categoría y `chainId`, incrementa `chainOrder` y enlaza `previousGoalId`.
- La pantalla de detalle muestra la **Ruta de Checkpoints** interactiva de toda la cadena.

## Categorías de Logros
1. **Personal**
2. **Logros Físicos**
3. **Económicos**
4. **Del Carro**
5. **Relaciones** — vínculos interpersonales, networking, nuevos amigos, pareja y comunidad.
6. **Plenitud Psicológica**

*(Con soporte para agregar categorías personalizadas con ícono y color.)*

## Decisiones de Arquitectura
- **Flutter + Dart** con **Riverpod 3** y **Clean Architecture** (`domain` / `data` / `presentation` / `core`).
- **Offline-first local** con respaldo y restauración en formato **JSON**.
- **Tema claro y oscuro** adaptable al sistema y configurable manualmente.
