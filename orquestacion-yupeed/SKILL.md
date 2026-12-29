---
name: orquestacion-yupeed
description: Reparte trabajo entre Opus, Codex (o Sonnet) y Haiku para ahorrar tokens sin perder calidad. Úsala al implementar un plan de varios pasos, explorar un proyecto grande, revisar muchos archivos o reportes, desarrollar un sistema de Yupeed, o cuando el usuario pida orquestar o delegar.
hooks:
  StopFailure:
    - matcher: "rate_limit"
      hooks:
        - type: command
          command: 'f="${CLAUDE_CONFIG_DIR:-$HOME/.claude}/skills/orquestacion-yupeed/relevo.sh"; [ ! -f "$f" ] || sh "$f" aviso-limite'
  UserPromptSubmit:
    - hooks:
        - type: command
          command: 'f="${CLAUDE_CONFIG_DIR:-$HOME/.claude}/skills/orquestacion-yupeed/relevo.sh"; [ ! -f "$f" ] || sh "$f" aviso-mensaje'
---
# Orquestación Yupeed

Tú diriges: entiendes, planificas, decides y verificas. Los agentes ejecutan.

## Primero: pregunta quién escribe el código
Al activarse esta skill, antes de explorar, planificar o delegar:
1. Ejecuta `sh "${CLAUDE_SKILL_DIR}/codex.sh" --disponible`.
2. Pregunta con `AskUserQuestion`: «¿Con quién trabajamos el código?», con las opciones **Codex** (gasta tu cuota de ChatGPT; el código se envía a OpenAI) y **Sonnet** (gasta tu cuota de Claude). Si Codex no está disponible, dilo en su opción, con el motivo.
3. Espera la respuesta y mantén esa elección toda la sesión, salvo que el usuario la cambie.
4. Si Codex está disponible, di después de la respuesta, en una línea y sin preguntar: «Si se acaba tu límite de Claude, Codex continuará la tarea; di "sin relevo" si no lo quieres».

No preguntes si el usuario ya lo dijo al llamar la skill o ya eligió en esta sesión. Si elige Codex y no está disponible, explica cómo conectarlo (app de ChatGPT con la sesión iniciada, o `codex login`) y ofrece seguir con Sonnet.

## 0. Antes de empezar
Esta skill usa tres agentes: `Explore` (el tuyo, en Haiku), `programador` y `revisor`.
- Si `programador` o `revisor` no están disponibles, sus archivos vienen en `agentes/`, junto a este documento. Pide permiso para copiarlos a `~/.claude/agents/` sin reemplazar los que ya existan, y avisa que quizá haya que abrir una sesión nueva.
- Si aquí no se pueden lanzar agentes (por ejemplo, en el chat de claude.ai), no hagas la pregunta anterior y haz tú el trabajo con el mismo método: plan, criterios de terminado, verificación y revisión final. Dilo una vez.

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
| Escribir código y pruebas, si el usuario eligió Codex | `codex.sh` (sección 4) | el configurado en Codex |
| Escribir código y pruebas, si eligió Sonnet | `programador` | Sonnet |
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

## 4. Si eligió Codex
Guarda el encargo en un archivo temporal, fuera del proyecto, y ejecuta con Bash en segundo plano:

```
sh "${CLAUDE_SKILL_DIR}/codex.sh" <carpeta del proyecto> <encargo.md> ${CLAUDE_SESSION_ID}
```

- Añade al encargo: «No hagas commit, push ni despliegues. Si falta una decisión de diseño, detente y dilo. Responde en máximo 20 líneas: archivos cambiados, prueba ejecutada y su resultado, pendientes».
- La conversación se ve en la app de Codex con el mismo nombre que esta sesión. Para corregir o continuar, repite el comando con un encargo nuevo: sigue en la misma conversación.
- Solo puede haber un Codex a la vez por carpeta.
- Trabaja encerrado en la carpeta del proyecto y sin internet: instala tú antes las dependencias. No amplíes sus permisos.
- El código que lee se envía a OpenAI. No pongas claves en el encargo; si el proyecto tiene secretos o datos reales de clientes, avisa y pregunta antes de la primera vez.
- Si sale con código 3 o se agota su cuota, dilo y pregunta si sigues con Sonnet.

## 5. Ejecución
1. Explora si hace falta y escribe el plan con criterios de terminado.
2. Si hay más de 5 pasos, guarda el plan en un archivo y marca el avance ahí, para retomarlo tras compactar.
3. Lanza en paralelo máximo 3 agentes (Codex cuenta como uno), y nunca dos que editen los mismos archivos. Si dependen entre sí, escribe tú antes los tipos y firmas compartidos; solo tú los cambias.
4. Verifica tú: mira el diff y ejecuta la prueba. El informe del agente no es prueba. Si hay pantallas, úsalas en el navegador, también a 360 px.
5. Si toca dinero, stock, permisos o datos que no se pueden rehacer, pasa siempre por `revisor`, aunque las pruebas pasen. Pídele fallos de red, reintentos y datos desactualizados. Junta sus hallazgos con los tuyos en un solo encargo de corrección.
6. Si falla: corrige el encargo y reintenta una vez. Si vuelve a fallar, sube de nivel: de Haiku a Sonnet; de Codex o Sonnet a Opus.

## 6. Relevo si se acaba el límite de Claude
Cuando se agota el límite ya no puedes hacer nada, así que déjalo preparado antes. Salvo que el usuario diga «sin relevo» o Codex no esté disponible, guarda este resumen al aprobarse el plan y actualízalo al terminar cada paso y antes de cada tarea larga:

```
sh "${CLAUDE_SKILL_DIR}/relevo.sh" guardar ${CLAUDE_SESSION_ID} <carpeta del proyecto> <<'FIN'
Objetivo: una frase.
Decisiones tomadas: ...
Hecho: ...
Pendiente, en orden: pasos con archivos y criterio de terminado.
No toques: ...
Esperar al usuario antes de: despliegues, aprobaciones, compras...
FIN
```

- Sin claves ni datos reales de clientes: se envía a OpenAI, igual que el código que Codex lea.
- Si salta el límite y Codex tiene cuota, continúa solo. Con el siguiente mensaje del usuario recibirás un aviso con su informe.
- Si el aviso dice que sigue trabajando, no edites el proyecto: ejecuta `sh "${CLAUDE_SKILL_DIR}/relevo.sh" esperar ${CLAUDE_SESSION_ID}` en segundo plano. Para pararlo si el usuario lo pide, `detener` en lugar de `esperar`.
- Al volver, el trabajo de Codex no está verificado: mira el diff, ejecuta las pruebas, aplica la sección 5 y cuéntale al usuario qué hizo. Después guarda el resumen actualizado y sigue.
- Al cerrar la tarea, usa `quitar` con el mismo ID.

## 7. Sistemas personalizados de Yupeed
Si está activa la skill de sistemas personalizados, sus pasos, su orden y sus puntos de detención mandan. Esta solo decide quién ejecuta:

| Rol de esa skill | Quién |
|---|---|
| Coordinador, descubrimiento, documentos legales | tú |
| Diseño, base de datos, backend, facturación, frontend, pruebas locales | tú defines, implementa quien eligió el usuario (Codex o `programador`) |
| Seguridad y permisos; revisión de facturación SUNAT y de permisos entre sedes | `revisor` |
| Despliegue y migraciones remotas | tú, tras la aprobación explícita del responsable del proyecto |

Ningún agente aprueba, despliega ni se salta un punto de detención.

## 8. Cierre
Informa en pocas líneas: qué quedó hecho, qué comprobaste tú, qué falta y qué agentes usaste.
