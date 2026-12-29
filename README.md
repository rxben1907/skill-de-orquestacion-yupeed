# Skill de orquestación Yupeed

Skill para Claude Code que reparte el trabajo entre modelos: Opus dirige y revisa, Codex o Sonnet escribe el código (tú eliges) y Haiku lee y explora.

| Agente | Modelo | Qué hace |
|---|---|---|
| `Explore` | Haiku | Busca y lee archivos. Reemplaza al `Explore` de fábrica, que usa tu modelo principal |
| `codex.sh` | El configurado en Codex | Implementa tareas ya definidas |
| `programador` | Sonnet | Lo mismo, si eliges Sonnet |
| `revisor` | Opus | Diagnostica lo difícil y hace la revisión final |

## Instalar en Claude Code (macOS o Linux)

Descarga este repositorio (**Code → Download ZIP** y descomprímelo) y, dentro de la carpeta, ejecuta:

```bash
sh instalar.sh
```

No reemplaza archivos tuyos que sean distintos: los omite y te avisa.

**Para actualizar** desde una versión anterior, borra antes `~/.claude/skills/orquestacion-yupeed` y vuelve a ejecutarlo.

**En Windows**, copia a mano a `%USERPROFILE%\.claude\`:

- la carpeta `orquestacion-yupeed` dentro de `skills\`
- los tres archivos de `orquestacion-yupeed\agentes` dentro de `agents\`

## Conectar Codex (opcional)

Solo hace falta si quieres elegir Codex; con Sonnet no necesitas nada más. En Mac basta una de estas dos opciones:

- la app de ChatGPT instalada, con la sesión iniciada en Codex (ya incluye el comando)
- el comando `codex` instalado en la terminal, con la sesión iniciada mediante `codex login`

En Linux usa la segunda. En Windows no está probado.

El uso cuenta en tu cuenta de ChatGPT, y el código que Codex lee se envía a OpenAI. Trabaja sin internet y solo escribe en la carpeta del proyecto y en las temporales.

Las conversaciones aparecen en la app de Codex con el mismo nombre que tu sesión de Claude Code. Para eso hace falta Python 3 y se usa una función experimental de Codex; si falla, el trabajo se hace igual, pero no se ve en la app.

## Si se acaba tu límite de Claude

Mientras trabaja, Claude guarda un resumen de por dónde va. Si se agota tu límite de uso y a Codex le queda cuota, Codex continúa solo, aunque hayas elegido Sonnet. Al volver, escribe cualquier mensaje: Claude revisa lo que hizo Codex y sigue.

- Codex no publica, no hace commits y se detiene si algo necesita tu aprobación.
- La app de Claude o la terminal deben estar abiertas y el equipo encendido cuando se agote el límite.
- Para no usarlo, di «sin relevo» al empezar.
- Los resúmenes se guardan en `~/.orquestacion-yupeed`, no en tu proyecto.

## Instalar en claude.ai

Sube `orquestacion-yupeed.zip` en la sección de skills de la configuración de tu cuenta. En el chat no hay agentes, así que Claude aplica el método pero hace todo el trabajo él mismo. El reparto entre modelos y el relevo solo funcionan en Claude Code. Ese ZIP no incluye el relevo automático: para Claude Code usa `instalar.sh`.

## Usar

1. Abre una sesión nueva y elige Opus como modelo.
2. Escribe `/orquestacion-yupeed` y lo que necesitas:

```
/orquestacion-yupeed Crea un punto de venta básico con inventario y ventas.
```

Al empezar te pregunta si el código lo escribe Codex o Sonnet. Si ya lo dices en el pedido (por ejemplo, «con Sonnet»), no pregunta.

## Consejos

- Para cambios pequeños no hace falta: cada agente gasta miles de tokens antes de empezar.
- Usa una sesión nueva por proyecto y desactiva los conectores que no uses.
- Tu plan debe incluir los modelos que usa cada agente. Puedes cambiarlos en la línea `model:` de cada archivo de `agentes/`.
- La sección 5 de la skill es para los sistemas de Yupeed. Si no los haces, puedes borrarla.

## Desinstalar

Borra `~/.claude/skills/orquestacion-yupeed`, `~/.orquestacion-yupeed` y, de `~/.claude/agents`, `explore.md`, `programador.md` y `revisor.md`.
