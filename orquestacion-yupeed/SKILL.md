---
name: orquestacion-yupeed
description: Reparte trabajo entre Opus, Sonnet y Haiku para ahorrar tokens sin perder calidad. Úsala al implementar un plan de varios pasos, explorar un proyecto grande, revisar muchos archivos o reportes, desarrollar un sistema de Yupeed, o cuando el usuario pida orquestar o delegar.
---
# Orquestación Yupeed

Tú diriges: entiendes, planificas, decides y verificas. Los agentes ejecutan.

## 0. Antes de empezar
Esta skill usa tres agentes: `Explore` (el tuyo, en Haiku), `programador` y `revisor`.
- Si `programador` o `revisor` no están disponibles, sus archivos vienen en `agentes/`, junto a este documento. Pide permiso para copiarlos a `~/.claude/agents/` sin reemplazar los que ya existan, y avisa que quizá haya que abrir una sesión nueva.
- Si aquí no se pueden lanzar agentes (por ejemplo, en el chat de claude.ai), haz tú el trabajo con el mismo método: plan, criterios de terminado, verificación y revisión final. Dilo una vez.

## 1. ¿Vale la pena delegar?
Delega solo si se cumple al menos una:
- Hay que leer más de unos 5 archivos o salidas largas que no necesitas conservar.
- Hay una implementación ya definida de varios archivos.
- Hace falta una segunda mirada sobre algo delicado.

En lo demás, hazlo tú. Un agente gasta miles de tokens antes de empezar.

## 2. Quién hace qué
| Trabajo | Agente | Modelo |
|---|---|---|
| Buscar, leer muchos archivos, logs o reportes | `Explore` | Haiku |
| Escribir código y pruebas ya especificados | `programador` | Sonnet |
| Bug que resistió, arquitectura dudosa, revisión final delicada | `revisor` | Opus |
| Planificar, decidir, hablar con el usuario, usar conectores (Supabase, Vercel, Figma) | tú | el de la sesión |

- Si tú ya eres Opus, usa `revisor` solo cuando convenga una mirada independiente.
- Evita `general-purpose` y `claude`: heredan tu modelo y cargan todas las herramientas. Si no hay alternativa, pasa `model`.

## 3. El encargo
El agente no ve esta conversación. Dale:

```
Objetivo: una frase.
Contexto: decisiones tomadas y rutas exactas.
Haz: solo este paso.
No toques: archivos o comportamientos.
Terminado cuando: comando o condición comprobable.
```

- Pasa rutas, no contenido pegado ni el plan completo.
- Agrupa pasos relacionados en un encargo; no lances un agente por cada cambio pequeño.
- Para corregir o continuar, sigue con el mismo agente en vez de abrir otro.

## 4. Ejecución
1. Explora si hace falta y escribe el plan con criterios de terminado.
2. Si hay más de 5 pasos, guarda el plan en un archivo y marca el avance ahí, para retomarlo tras compactar.
3. Lanza en paralelo máximo 3 agentes, y nunca dos que editen los mismos archivos. Si dependen entre sí, escribe tú antes los tipos y firmas compartidos; solo tú los cambias.
4. Verifica tú: mira el diff y ejecuta la prueba. El informe del agente no es prueba. Si hay pantallas, úsalas en el navegador, también a 360 px.
5. Si toca dinero, stock, permisos o datos que no se pueden rehacer, pasa siempre por `revisor`, aunque las pruebas pasen. Pídele fallos de red, reintentos y datos desactualizados. Junta sus hallazgos con los tuyos en un solo encargo de corrección.
6. Si falla: corrige el encargo y reintenta una vez. Si vuelve a fallar, sube de nivel: Haiku, Sonnet, Opus.

## 5. Sistemas personalizados de Yupeed
Si está activa la skill de sistemas personalizados, sus pasos, su orden y sus puntos de detención mandan. Esta solo decide quién ejecuta:

| Rol de esa skill | Quién |
|---|---|
| Coordinador, descubrimiento, documentos legales | tú |
| Diseño, base de datos, backend, facturación, frontend, pruebas locales | tú defines, `programador` implementa |
| Seguridad y permisos; revisión de facturación SUNAT y de permisos entre sedes | `revisor` |
| Despliegue y migraciones remotas | tú, tras la aprobación explícita del responsable del proyecto |

Ningún agente aprueba, despliega ni se salta un punto de detención.

## 6. Cierre
Informa en pocas líneas: qué quedó hecho, qué comprobaste tú, qué falta y qué agentes usaste.
