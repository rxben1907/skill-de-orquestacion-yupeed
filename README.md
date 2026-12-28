# Skill de orquestación Yupeed

Skill para Claude Code que reparte el trabajo entre modelos: Opus dirige y revisa, Sonnet escribe el código y Haiku lee y explora.

| Agente | Modelo | Qué hace |
|---|---|---|
| `Explore` | Haiku | Busca y lee archivos. Reemplaza al `Explore` de fábrica, que usa tu modelo principal |
| `programador` | Sonnet | Implementa tareas ya definidas |
| `revisor` | Opus | Diagnostica lo difícil y hace la revisión final |

## Instalar en Claude Code (macOS o Linux)

Descarga este repositorio (**Code → Download ZIP** y descomprímelo) y, dentro de la carpeta, ejecuta:

```bash
sh instalar.sh
```

No reemplaza archivos tuyos que sean distintos: los omite y te avisa.

**En Windows**, copia a mano a `%USERPROFILE%\.claude\`:

- la carpeta `orquestacion-yupeed` dentro de `skills\`
- los tres archivos de `orquestacion-yupeed\agentes` dentro de `agents\`

## Instalar en claude.ai

Sube `orquestacion-yupeed.zip` en la sección de skills de la configuración de tu cuenta. En el chat no hay agentes, así que Claude aplica el método pero hace todo el trabajo él mismo. El reparto entre modelos solo funciona en Claude Code.

## Usar

1. Abre una sesión nueva y elige Opus como modelo.
2. Escribe `/orquestacion-yupeed` y lo que necesitas:

```
/orquestacion-yupeed Crea un punto de venta básico con inventario y ventas.
```

## Consejos

- Para cambios pequeños no hace falta: cada agente gasta miles de tokens antes de empezar.
- Usa una sesión nueva por proyecto y desactiva los conectores que no uses.
- Tu plan debe incluir los modelos que usa cada agente. Puedes cambiarlos en la línea `model:` de cada archivo de `agentes/`.
- La sección 5 de la skill es para los sistemas de Yupeed. Si no los haces, puedes borrarla.

## Desinstalar

Borra `~/.claude/skills/orquestacion-yupeed` y, de `~/.claude/agents`, `explore.md`, `programador.md` y `revisor.md`.
