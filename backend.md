# Backend API — mejoras propuestas

## 1. Normalizar EUR (eliminar ECU)

**Problema actual:** La API almacena el Euro como `ECU` en los registros históricos.
La app Flutter tiene que mapear `ECU` → `EUR` manualmente en cada endpoint.

**Cambio propuesto:**
- Almacenar y devolver siempre `EUR` tanto en `/tasas` como en `/tasas/historial`
- Opcional: aceptar `ECU` como alias para no romper clientes antiguos

**Beneficio:** Elimina complejidad y posibles errores en los clientes.

---

## 2. Historial con filtro "solo cambios"

**Problema actual:** `/tasas/historial?moneda={CODIGO}&desde={fecha}&hasta={fecha}`
devuelve **todos** los registros del período, incluyendo muchos consecutivos con el
mismo valor (cuando la tasa no se mueve por horas).

**Cambio propuesto:**
Agregar un query param opcional:
```
/tasas/historial?moneda=USD&desde=...&hasta=...&solo_cambios=true
```
Cuando `solo_cambios=true`, el endpoint omite puntos consecutivos cuyo `valor`
no cambió (tolerancia de 0.0001). Esto reduce drásticamente el payload en períodos
de estabilidad.

**Alternativa:** Devolver solo valor_inicial y valor_final por día en lugar de
cada tick.

**Beneficio:** Menos ancho de banda, gráfica más limpia, menos puntos a renderizar
en el cliente.

---

## 3. Endpoint único para tasas + historial

**Problema actual:** La gráfica necesita dos llamadas:
1. `/tasas/historial` → puntos
2. `/tasas/variacion` → resumen

**Cambio propuesto:**
Que `/tasas/historial` devuelva opcionalmente la variación en la misma respuesta:
```json
{
  "moneda": "USD",
  "puntos": [...],
  "variacion": {
    "valor_inicial": 250.0,
    "valor_final": 255.0,
    "variacion_absoluta": 5.0,
    "variacion_porcentual": 2.0
  }
}
```

**Beneficio:** Mitad de llamadas para cargar la gráfica.

---

## 4. Última actualización en `/tasas`

**Problema actual:** `/tasas` devuelve `fecha` (ISO string) pero no hay un campo
separado `ultima_actualizacion` que indique cuándo se refrescaron los datos por
última vez desde la fuente.

**Cambio propuesto:**
Agregar al response de `/tasas`:
```json
{
  "tasas": { "USD": 250.0, "EUR": 260.0, "MLC": 245.0 },
  "fecha": "2026-07-24T14:30:00.000Z",
  "ultima_actualizacion": "2026-07-24T14:28:00.000Z"
}
```

**Beneficio:** La app puede mostrar al usuario hace cuánto se actualizaron los
datos realmente (no solo cuándo se consultaron).

---

## 5. Versión actual del API

**Problema actual:** No hay versionado explícito.

**Cambio propuesto:**
Agregar header de respuesta `X-API-Version: 1.0.0` y considerar prefijo de ruta
(`/v1/tasas`) para futuros cambios breaking.

**Beneficio:** Los clientes pueden adaptarse gradualmente a cambios.

---

## 6. Rate limiting y caché

**Problema actual:** No hay headers de caché ni rate-limit visibles.

**Cambio propuesto:**
- Agregar headers HTTP `Cache-Control: max-age=300` en `/tasas`
- Agregar headers `X-RateLimit-Remaining`, `X-RateLimit-Reset`
- Documentar los límites

**Beneficio:** Los clientes pueden cachear inteligentemente y el desarrollador
sabe cuándo está cerca del límite.

---

## Resumen de prioridad sugerida

| Prioridad | Cambio | Impacto |
|-----------|--------|---------|
| Alta | Normalizar EUR (eliminar ECU) | Elimina workarounds en todos los clientes |
| Alta | `solo_cambios=true` en historial | Reduce payload 50-90% en períodos estables |
| Media | Unificar historial+variación | Reduce llamadas a la mitad |
| Media | `ultima_actualizacion` en `/tasas` | Mejora UX |
| Baja | Versionado explícito | Escalabilidad a largo plazo |
| Baja | Rate limiting / caché headers | Profesionalismo |
