# El Grito Sagrado · port nativo en Godot

![ci](https://github.com/lucasvidela94/el-grito-sagrado-godot/actions/workflows/ci.yml/badge.svg)

Port **plenamente nativo** a Godot 4 del juego de estrategia en tiempo real *El Grito Sagrado* (1520–1916), creado por [Ignacio Becerra](https://www.linkedin.com/in/ignacio-becerra-528761252) y publicado gratis en [elgritosagrado.com](https://elgritosagrado.com/).

Nada de WebView ni de navegador en tiempo de ejecución: la interfaz, el mapa, las unidades, la economía, el combate y el audio corren en **Godot 4.7 con GDScript**, usando los mismos datos, textos, sprites, escenarios y sonidos del original.

![Menú principal](docs/screenshots/menu.jpg)

## Estado del port

| Área | Estado |
|---|---|
| Menú principal, Opciones, Créditos, Códice (136 personajes con retrato) | ✅ Nativo |
| Campaña: 15 misiones con sus fechas, textos, personajes, música y elenco propio | ✅ Nativas como escenarios jugables: las 15 con guion propio |
| Historia de cada misión: intro con retratos, texto y voces del original; "Saltar historia" | ✅ Nativa (pantalla `story`) |
| Guion de misión con eventos propios (pasos, objetivos, diálogos, oleadas, actores) | ✅ Motor `MissionScript` + guiones de las 15 misiones |
| Batalla RTS: mapa procedural, selección, órdenes, recolección, construcción, entrenamiento, combate, oleadas, victoria/derrota, minimapa | ✅ Nativo |
| Audio: música (12 temas), efectos, voces de las 15 misiones y variantes (1501 clips del original) | ✅ Vía buses `Music` / `SFX` |
| Progreso de campaña: misiones ganadas guardadas y marcadas en la campaña | ✅ `user://progress.cfg` |
| Guardado de partida en curso, niebla de guerra, tecnologías, héroes, navegación | ⏳ Pendiente |
| Guiones propios de cada misión (eventos, marcadores, diálogos, rendición o retirada) | ✅ 15 de 15: m01, m02, m03, mayo, m04, m05, m06, m07, m08, caseros, m09, curupayti, m10, m11 y m12 |

![Campaña](docs/screenshots/campaign.jpg)
![Historia de la misión](docs/screenshots/story.jpg)
![Briefing de misión](docs/screenshots/briefing.jpg)
![Batalla](docs/screenshots/battle.jpg)
![Códice](docs/screenshots/codex.jpg)

## Cómo jugarlo

Requisitos: **Godot 4.7+**, **Node 20+** y **ffmpeg** (para cortar los clips de audio del original). Los assets originales no se distribuyen en este repo: el script de setup los descarga del sitio oficial y los prepara.

```bash
git clone <url-de-este-repo>
cd el-grito-sagrado-godot
node tools/setup.mjs        # descarga espejo, verifica, extrae datos, arma assets e importa en Godot
godot --path godot          # o abrí godot/project.godot en el editor
```

Atajos de desarrollo para capturas y pruebas:

```bash
godot --path godot -- --goto=battle --demo --shot=/tmp/battle.png --wait=7
godot --path godot -- --goto=campaign --shot=/tmp/campaign.png
```

### Controles

- **Clic izquierdo**: seleccionar unidad o edificio; arrastrar para seleccionar en bloque.
- **Clic derecho**: mover, atacar, recolectar (puntero sobre recursos), construir (sobre un sitio en obra).
- **Rueda**: zoom. **WASD / flechas**: mover cámara. **Minimapa**: clic para saltar.
- **Esc**: cancelar colocación, cerrar pausa o abrir el menú de pausa. **F11**: pantalla completa.
- Con obreros seleccionados aparecen los botones de construcción; con un edificio propio seleccionado, los de entrenamiento.

## Arquitectura

```
godot/
  main/main.tscn, main/main.gd   Escena raíz: cambio de pantalla con fundido, flags de desarrollo (--goto, --shot, --demo)
  autoload/
    game_data.gd                 GameData: carga y valida JSON generados; expone definiciones tipadas
    audio.gd                     Audio: buses Music/SFX, música con loop, clips con variantes aleatorias
    settings.gd                  Settings: configuración persistente (user://settings.cfg), F11
    navigator.gd                 Navigator: señal screen_requested + go(pantalla, args)
    progress.gd                  Progress: misiones de campaña ganadas (user://progress.cfg)
  defs/
    unit_def.gd, building_def.gd, node_def.gd   Definiciones tipadas (parseo único de los JSON)
    scenario.gd                  Scenario + Scenario.Side (escenario jugable tipado)
    scenarios.gd                 Content: arma los 15 escenarios de campaña (elenco, edificios y unidades
                                 permitidas según los datos de cada misión) y los 3 de modo libre
  battle/
    battle_grid.gd               Rejilla de solidez + A* (AStarGrid2D)
    economy.gd                   Monederos, pagos, recolección total
    combat.gd                    Cálculo de daño y bonificaciones por clase
    wave_director.gd             Oleadas enemigas
    battle_camera.gd             Cámara: paneo, zoom, límites
    entity_registry.gd           Registro de unidades/edificios/recursos, consultas y lista de moribundos
    map_generator.gd             Poblado determinista del mapa (bases, recursos, unidades iniciales)
    selection_controller.gd      Selección (clic, caja, edificio), arrastre y órdenes contextuales
    placement_controller.gd      Fantasma de construcción, validación de huella y colocación
    mission_script.gd            MissionScript: pasos con objetivo, watches, actores, spawn de grupos, win/lose
    mission_scripts.gd           Registro de guiones por misión
    scripts/el_estrecho.gd       Guion de m01: cruz, motín amotinado, invierno, salida al estrecho
    scripts/santa_maria.gd       Guion de m02: hambre, oleada querandí y asedio con flechas de fuego, espera de Garay
    scripts/agua_hirviendo.gd    Guion de m03: Retiro, Defensa del Cabildo y dos ataques ingleses
    scripts/mayo.gd              Guion de mayo: Plaza llena, cuarteles ganados y Suipacha
    scripts/tierra_arrasada.gd   Guion de m04: Éxodo jujeño con Belgrano, vanguardia realista en el vado, llegada a Tucumán
    scripts/san_lorenzo.gd       Guion de m05: columna realista, carga, caída de San Martín, rescate de Cabral
    scripts/guerra_gaucha.gd     Guion de m06: corral de Infernales, emboscada y defensa de Salta
    scripts/el_cruce.gd          Guion de m07: preparativos en el Plumerillo, cruce de los Andes y Chacabuco
    scripts/obligado.gd          Guion de m08: baterías, cañoneo y desembarco en la Vuelta de Obligado
    scripts/caseros.gd           Guion de caseros: Pronunciamiento, Ejército Grande y batalla de Caseros
    scripts/pan_y_carne.gd       Guion de m09: invierno galés, Rawson, capilla y primera cosecha con acequia
    scripts/curupayti.gd         Guion de curupayti: asalto a la trinchera y repliegue con los heridos
    scripts/la_frontera.gd       Guion de m10: malón, zanja de Alsina, marcha de Roca y mástil en el río Negro
    scripts/la_fuga.gd           Guion de m11: preparativos de la fuga, balsa del Limay y fortín de la Confluencia
    scripts/granero_mundo.gd     Guion de m12: chacras y granero, cosecha, escuela y voto secreto
    terrain.gd                   Terreno proyectado (texturas de suelo del original)
    sheet_anim.gd                Animación por láminas + tinte de equipo por shader
    unit.gd, building.gd, resource_node.gd   Entidades tipadas (Unit usa enums State/Order; emiten died/attacked/completed/train_finished/depleted)
    world_overlay.gd, minimap.gd, hud.gd     HUD y overlays
  screens/
    <nombre>/<nombre>.tscn + .gd  Una escena por pantalla: main_menu, campaign, story, battle, codex, options, credits
  ui/
    theme.tres                   Tema centralizado (variaciones ButtonRed, ButtonWood, ButtonGhost, ButtonGreen…)
    theme_builder.gd/.tscn       Genera theme.tres (npm run theme)
    style.gd                     Paleta, fuentes y helpers de widgets que consumen el tema
    fonts/                       Alegreya, Alegreya Sans y Alegreya SC (OFL) + licencias
  shaders/team_tint.gdshader     Color de equipo con máscara
  tests/
    unit/unit_tests.gd/.tscn     Pruebas puras sin assets (rejilla, economía, combate, oleadas) — corren en CI
    smoke_test.gd/.tscn          Contenido + integración de batalla (requiere generated/)
  generated/                     Datos, assets y clips (ignorado por git; lo reconstruye tools/)
```

### Flujo de datos

1. `tools/bajar.mjs` baja el sitio `/jugar/` a `web/` y `tools/verificar.mjs` chequea integridad (tipos, referencias, hashes).
2. `tools/extract_data.mjs` importa los módulos de datos del original en Node y los vuelca a `godot/generated/data/*.json` (definiciones, campaña, personajes y narrativa de las 15 misiones: intro, líneas y elenco).
3. `tools/prepare_assets.mjs` separa las máscaras de equipo de las láminas, copia texturas y música, y corta con ffmpeg los 1501 clips de voz y efectos de los 19 paquetes del original.
4. `GameData` parsea los JSON una sola vez a `UnitDef` / `BuildingDef` / `NodeDef`; `Scenarios` construye objetos `Scenario` tipados. El resto del código no toca diccionarios con claves cortas.

### Dónde tocar

- **Balance, composición de misiones u oleadas**: `godot/defs/scenarios.gd` (los textos de misión vienen de `campaign.json`).
- **Reglas puras**: `godot/battle/{battle_grid,economy,combat,wave_director}.gd` + sus pruebas en `godot/tests/smoke_test.gd`.
- **Entidades**: `godot/battle/{unit,building,resource_node}.gd`.
- **UI / estilo**: cambiá `godot/ui/theme_builder.gd` y regenerá con `npm run theme`; las pantallas viven en `godot/screens/<nombre>/`.
- **Assets**: agregá o cambiá pasos en `tools/prepare_assets.mjs`; nunca edites `godot/generated/` a mano.

## Pruebas

```bash
npm run test:unit    # 25 checks puros, sin assets: rejilla/A*, economía, combate, oleadas (lo que corre CI)
npm run test:smoke   # 260 checks con assets: contenido (18 escenarios, intros, voces y guardas históricas) + integración de batalla, guiones de las 15 misiones y narrador de historia
npm test             # ambos (vía tools/run_tests.sh, con timeout y verificación de log)
```

- **Unitarias** (`godot/tests/unit/`): no necesitan `generated/`, así que corren en GitHub Actions sobre un clone limpio (`.github/workflows/ci.yml`).
- **Smoke** (`godot/tests/smoke_test.gd`): valida los 15 escenarios de campaña y los 3 de modo libre (ids de unidades/edificios/entrenamientos, sprites, líneas de intro con su voz y música), y juega batallas: recolección, entrenamiento sin apilamiento, construcción, combate y señal `attacked`, objetivo amurallado inalcanzable (ataque y movimiento), reanudación de ataque-y-avanzar, animación de muerte, limpieza de registros, modales de victoria/derrota y marcado de misión ganada.

## Herramientas

| Script | Qué hace |
|---|---|
| `tools/bajar.mjs` | Baja el espejo de `/jugar/` y `/e/` a `web/` |
| `tools/verificar.mjs` | Verifica el espejo (tipos, referencias, hashes) y escribe `web/manifiesto.sha256` |
| `tools/extract_data.mjs` | Vuelca los datos del juego original a JSON |
| `tools/prepare_assets.mjs` | Arma `godot/generated/{data,assets,audio_clips}` |
| `tools/setup.mjs` | Corre todo lo anterior e importa el proyecto en Godot |

## Créditos y licencias

**El Grito Sagrado** es una obra de **Ignacio Becerra**: juego, textos, música, voces, edificios, mapas, interfaz e ilustraciones. Sitio oficial: [elgritosagrado.com](https://elgritosagrado.com/) · [Créditos y licencias completos](https://elgritosagrado.com/creditos/).

Este repositorio es un port no oficial y no está afiliado al autor original. **No redistribuye** el código ni los assets del juego: los scripts de `tools/` los descargan del sitio oficial para armar el proyecto en tu máquina.

- **Materiales derivados de 0 A.D.** — © [Wildfire Games](https://wildfiregames.com/) y colaboradores ([play0ad.com](https://play0ad.com/)), licencia [CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/). El original indica allí qué láminas de personas, jinetes y animales, suelos, cuadros de escena y sonidos derivan de 0 A.D.; en este port se usan tal cual los publica El Grito Sagrado y quedan bajo la misma licencia.
- **Tipografías** — Alegreya, Alegreya Sans y Alegreya SC, de Juan Pablo del Peral para Huerta Tipográfica, SIL Open Font License 1.1. Se incluyen en `godot/ui/fonts/` con sus licencias.
- **Motor** — [Godot Engine](https://godotengine.org/), licencia MIT.
- **Código de este port** — licencia MIT, ver [LICENSE](LICENSE).

## Próximos pasos

1. Ampliar las pruebas de integración con rutas reales por misión (construcción, entrenamiento, movimiento y combate con órdenes normales, sin teletransportes ni bajas forzadas): ya hay rutas reales para m01, m05 y m07; el resto de los guiones se recorre con atajos de test.
2. Tecnologías, héroes, niebla de guerra y guardado de partida en curso; voces de tropa y de historia ya están conectadas.
3. Reducir la dependencia de las entidades con `BattleScreen` (hoy usan consultas de `battle.registry`/`battle.economy`/`battle.grid` a través de la pantalla).
4. Preset de exportación a escritorio (Linux/Windows/macOS) y prueba de export real.

## Auditoría

La arquitectura se validó con rondas de revisión por pares de solo lectura (parley con Claude Code · Opus 5.6, conversación `cnv_9b49cfe05ad6d165`): diseño previo a la reestructuración, auditoría histórica, code review del motor `MissionScript` y revisión final de los 9 guiones.

Correcciones salidas de la auditoría: separación de autoloads, datos tipados (`UnitDef`, `BuildingDef`, `NodeDef`, `Scenario`), servicios extraídos (`BattleGrid`, `Economy`, `Combat`, `WaveDirector`, `BattleCamera`, `EntityRegistry`, `MapGenerator`), tema centralizado, escenas `.tscn` por pantalla, `Unit` con enums `State`/`Order` y señales `died`/`attacked`, y pruebas separadas puras (CI) e integración.

Correcciones salidas del code review: firma de la señal `attacked(attacker, target, ranged)`, `setup.mjs` funcionando en un clone limpio, unidades entrenadas sin superponerse, lista de moribundos sin errores al liberar cadáveres, fin de órdenes de movimiento inalcanzables sin atravesar muros ni quedar trabadas, reanudación de ataque-y-avanzar tras un combate automático, torres que sueltan blancos fuera de rango, carga de recursos sin cambiar de tipo, `is_modal_open()` correcto (briefing/pausa/resultado), separación de unidades con solidez, oleadas dentro del mapa, arrastre de selección que no queda colgado, generación determinista, y CI con timeout y verificación de log.

Siguiente iteración: se extrajeron `SelectionController` (selección por clic/caja, arrastre y órdenes) y `PlacementController` (fantasma, validación y colocación) — `screens/battle/battle.gd` quedó en ~510 líneas — y se completó la migración a señales de `Building.completed`, `Building.train_finished` y `ResourceNode.depleted`.

Última iteración: narrativa completa de las 15 misiones extraída del original (intro, líneas, elenco, música), pantalla nativa de historia con retratos, texto y las voces originales de cada línea, elenco y edificios entrenables por misión tomados de los datos originales, los 19 paquetes de voz convertidos (1501 clips) y progreso de campaña persistente con marca de misión completada.

Historia: la voz del narrador usa un canal dedicado y se corta al pasar de viñeta, retroceder a campaña, saltar la historia o salir de la pantalla; las navegaciones rechazadas durante una transición no silencian la viñeta.

Guiones de misión: motor `MissionScript` por tick (pasos con objetivo, `exit`/`timeout`, watches, actores, spawn de grupos, win/lose, edificios de guion) aplicado a las 15 misiones de la campaña, con HUD de objetivo y diálogos, marcadores dorados de zona y pruebas de integración que recorren victoria y derrota. Los finales de guion conservan además el texto de cierre original de cada misión. Los edificios entrenables de cada misión respetan el elenco explícito (`player.trains`) en lugar de mezclar siempre las unidades por defecto del edificio. El code review de Opus 5.6 endureció la base: victoria al cerrar el último paso, una sola transición por tick, caída/rescate de San Lorenzo por evento (Cabral muere al salvarlo), helpers compartidos, pruebas aisladas del guardado real y cobertura de todas las rutas de derrota. La revisión final agregó los edificios requeridos a cada plan (`required_buildings()`), corrigió el arranque de m05/m07/m11/m12, los finales de guion ahora muestran también el texto original de la campaña, y m12 aclara que votan los vecinos naturalizados.
