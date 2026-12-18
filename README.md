# workout-lab

Laboratorio visual contra [workout-api](https://github.com/Aldepe/workout-api). Cada protección de la API (rate limiting, idempotencia, caché y reintentos seguros) se demuestra con un botón y se entiende de un vistazo. El lab no simula resultados: lanza peticiones reales y muestra lo que la API responde, con sus cabeceras (`Retry-After`, `X-Cache`, `Idempotent-Replayed`).

| Repo | Qué es |
|---|---|
| [workout-api](https://github.com/Aldepe/workout-api) | API en Django/DRF. Las decisiones de diseño de los tres repos están ahí, en `docs/decisions/` |
| [workout-web](https://github.com/Aldepe/workout-web) | Cliente web para usuarios |
| **workout-lab** | Este laboratorio |

## Arranque

La API va primero y **en modo lab**, con límites bajos para que el bloqueo se vea con pocas peticiones ([ADR-0019](https://github.com/Aldepe/workout-api/blob/main/docs/decisions/0019-topologia-local-red-compartida-y-modo-lab.md)):

```powershell
cd ..\workout-api; docker compose -f docker-compose.yml -f docker-compose.lab.yml up -d --build
```

```powershell
cd ..\workout-lab; docker compose up -d --build
```

Abre http://localhost:8081.

## Escenarios

Definidos en el [ADR-0018](https://github.com/Aldepe/workout-api/blob/main/docs/decisions/0018-escenarios-del-lab.md). Cada uno tiene sus parámetros, y sus valores por defecto ya enseñan el efecto.

| Escenario | Qué hace | Resultado esperado en modo lab |
|---|---|---|
| **Ráfaga** | *N* lecturas a la vez | Exactamente 20 × `200` y el resto `429` con `Retry-After` |
| **Doble envío** | *N* `POST` idénticos con la misma `Idempotency-Key` a la vez | **1 entreno** en la BD; el resto `409` (en curso) o la respuesta guardada |
| **Caché** | Lecturas de estadísticas, una escritura y más lecturas | Primera lectura `MISS`, luego `HIT`, y tras escribir `HIT` directamente gracias al precalentado de Celery |
| **Reintentos** | Un guardado en una red que pierde las respuestas; reintenta con backoff exponencial y jitter | Con la misma clave, **1 entreno**. Con el interruptor de "cliente ingenuo", un entreno por intento |

Cada escenario muestra el p50, el p95 y el máximo de latencia, el recuento por código de estado y el detalle de cada petición.

## Decisiones propias del lab

Resumen del [ADR-0022](https://github.com/Aldepe/workout-api/blob/main/docs/decisions/0022-diseno-de-workout-lab.md):

- **Un usuario efímero por ejecución.** Antes de cada escenario se registra un usuario `lab-…@lab.example.com`. Así cada ejecución empieza con la ventana del rate limit y la base de datos limpias, y los resultados se pueden reproducir. Cuesta 2 peticiones del límite de autenticación (10/min por IP en modo lab), así que caben unas 5 ejecuciones por minuto. Si se supera, el lab lo explica en pantalla.
- **Las respuestas perdidas se simulan en el cliente.** El servidor recibe y procesa cada intento, y el lab descarta la respuesta como si se hubiera perdido por el camino. Es el caso real que importa: "el servidor lo guardó, pero el móvil nunca se enteró".
- **Cliente HTTP propio.** No usa el de `workout-web`: aquí no hay renovación de token ni reintentos automáticos, porque los reintentos son justo lo que el lab quiere controlar y medir.
- **Mismo sistema visual que `workout-web`.** `lib/ui/theme.dart` y `lib/ui/adaptive_shell.dart` son copias idénticas. Los colores de estado se apoyan en la paleta: el azul claro significa "servido desde lo guardado", tanto un HIT de caché como un replay idempotente ([ADR-0023](https://github.com/Aldepe/workout-api/blob/main/docs/decisions/0023-sistema-visual-de-los-clientes.md)).
- **Resultados con vida.** Cada petición aparece con un pequeño rebote al llegar su respuesta, y el veredicto y las métricas cuentan hasta su valor. Usa la misma curva y los mismos iconos Lucide que la web ([ADR-0024](https://github.com/Aldepe/workout-api/blob/main/docs/decisions/0024-movimiento-e-iconografia.md)).

## Límites conocidos

- El navegador abre unas 6 conexiones por host y encola el resto, así que las latencias de la ráfaga incluyen ese tiempo de cola. El resultado del throttle no cambia, y los tests del backend ya cubren la concurrencia real con hilos. El lab no sustituye a k6 o Locust.
- Con pocas muestras (menos de 20), el p95 es orientativo, y el lab lo indica.

## Tests

```powershell
docker run --rm -v "${PWD}:/app" -w /app ghcr.io/cirruslabs/flutter:3.44.0 sh -c "flutter pub get && flutter analyze && flutter test"
```

Los controladores se prueban contra una API falsa que imita el throttle y la idempotencia del servidor.
