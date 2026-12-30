# Auditoría histórica del port (fechas, elencos y objetivos)

Contraste de los datos de las 15 misiones de campaña contra Wikipedia (es) y fuentes históricas buscadas con Exa. El texto de cada misión (reseña, introducción, líneas y final) proviene del juego original y se conserva; lo que se corrigió son los **datos propios del port**: nombre y composición del bando enemigo, modo de victoria y objetivo.

## Cómo se investigó

- `tools/research_wiki.mjs` baja vía API de Wikipedia en español los artículos de cada misión a `tools/.cache/research/wiki/` (no se versionan).
- Búsquedas con Exa sobre fuentes institucionales y académicas para confirmar fechas y hechos puntuales.

## Resultado por misión

| Misión | Fechas del original | Verificación | Veredicto |
|---|---|---|---|
| **m01 El estrecho** (1520) | 31 mar – 28 nov 1520 | Llegada a San Julián el 31 de marzo de 1520; motín en la noche del 1 al 2 de abril; cruce del estrecho el 28 de noviembre de 1520 | Correcto |
| **m02 Santa María del Buen Aire** (1536–1580) | feb 1536 – 11 jun 1580 | Fundación de Mendoza el 3 de febrero de 1536; Garay refunda Buenos Aires el 11 de junio de 1580 | Correcto |
| **m03 Agua hirviendo** (1806–1807) | 25 jun 1806 – 7 jul 1807 | Desembarco de Beresford con el Regimiento 71 el 25 de junio de 1806; cabildo abierto del 14 de agosto de 1806; la Defensa rechaza a los británicos el 5 de julio de 1807 y Whitelocke capitula el 7 de julio de 1807 | Correcto (el 7 de julio es la capitulación de Whitelocke, no un cabildo) |
| **mayo ¿Dónde está el pueblo?** (1810) | sep 1809 – 7 nov 1810 | Revolución de Mayo (25 de mayo de 1810); batalla de Suipacha el 7 de noviembre de 1810 | Correcto |
| **m04 Tierra arrasada** (1812) | 23 ago – 25 sep 1812 | Éxodo Jujeño desde el 23 de agosto de 1812; batalla de Tucumán el 24 y 25 de septiembre de 1812 | Correcto |
| **m05 Quince minutos** (1813) | 3 feb 1813 | Combate de San Lorenzo el 3 de febrero de 1813, junto al convento de San Carlos | Correcto |
| **m06 La Guerra Gaucha** (1817–1821) | ene 1817 – 17 jun 1821 | Güemes muere el 17 de junio de 1821 en la Cañada de la Horqueta | Correcto |
| **m07 El cruce** (1817) | primavera 1816 – 12 feb 1817 | Cruce de los Andes en enero de 1817 (17 de enero según Casa Rosada); batalla de Chacabuco el 12 de febrero de 1817 | Correcto |
| **m08 Cadenas en el Paraná** (1845) | 20 nov 1845 | Batalla de la Vuelta de Obligado el 20 de noviembre de 1845 | Correcto |
| **caseros La puerta abierta** (1851–1853) | 1 may 1851 – 9 jul 1853 | Pronunciamiento de Urquiza el 1 de mayo de 1851; Caseros el 3 de febrero de 1852; Constitución promulgada el 1 de mayo de 1853 y jurada el 9 de julio de 1853 | Correcto |
| **m09 Pan y carne** (1865–1868) | 28 jul 1865 – 1868 | Desembarco de los 153 colonos galeses del Mimosa en Puerto Madryn el 28 de julio de 1865 | Correcto |
| **curupayti Curupaytí** (1866) | 25 may 1865 – 22 sep 1866 | Batalla de Curupaytí el 22 de septiembre de 1866; victoria paraguaya | Correcto |
| **m10 La frontera** (1879) | 1876 – 25 may 1879 | Zanja de Alsina desde 1876; campaña del Desierto iniciada en abril de 1879 (16 de abril según Casa Rosada) | Correcto |
| **m11 La fuga del Perito** (1880) | 22 ene 1876 – 19 feb 1880 | Moreno explora desde enero de 1876; en 1880 es tomado prisionero por gente de Sayhueque en el Nahuel Huapi y escapa ayudado por Utrac. La cronología del original (consejo del 3 de febrero, fuga del 11 de febrero, llegada del 19 de febrero) es coherente con el relato de la misión; la fuente UNLP data el cautiverio «23-1 al 10-11 de 1880», dato que no se pudo conciliar del todo | Se conserva el texto original; discrepancia de fuente documentada, sin cambio de fechas |
| **m12 El granero del mundo** (1910–1916) | 1881 – 12 oct 1916 | Ley Sáenz Peña (1912); Yrigoyen electo en 1916 y presidente desde el 12 de octubre de 1916 | Correcto |

## Correcciones aplicadas al port (`godot/defs/scenarios.gd`, `MISSION_PLANS`)

Revisadas en parley con Claude Code · Opus 5.6 contra los `players[].team` y el uso de unidades de los scripts originales; los bandos enemigos ahora solo existen cuando el original tiene un jugador de `team: 2`.

1. **Bando enemigo real de cada misión** (antes se repetían milicianos/fusileros genéricos):
   - m01: solo amotinados (`amotinado`); `leal` es el hombre de armas leal y no va del lado del motín.
   - m02: lanceros, arqueros, boleadores e incendiarios querandíes (a pie, sin caballos).
   - m03: casacas rojas, highlanders y dragones británicos.
   - mayo, m04, m06, m07: infantería, bayonetas y jinetes realistas.
   - m05: partida de desembarco realista (`realista`, `realistab`, `realistac`), no infantería de marina anglo-francesa.
   - m08: infantería de marina anglo-francesa (`infante_marina`).
   - caseros: infantería y lanceros federales (Ejército de Rosas).
   - curupayti: infantería y jinetes paraguayos.
   - m10: weichafes y boleadores a caballo (como el original), sin lanceros federales.
   - m11: weichafes, boleadores y lanceros.
   - m12: solo gauchos (los `federalc` eran anacrónicos en 1910).
   - **m09:** sin ejército enemigo ni base enemiga: el original tiene a los tres jugadores en `team: 1` («Sin enemigos: el rival es el desierto»); los tehuelches eran vecinos y socios comerciales, no atacantes.
2. **Modos de victoria según el desenlace histórico**: primero se probaron modos genéricos (`survive`, `reach`, `destroy`); hoy **las 15 misiones de campaña usan `mode: "script"`** con su propio `MissionScript` (`godot/battle/scripts/`), objetivo, pasos, marcadores, diálogos y condiciones de derrota. Los modos genéricos quedan en el motor para escaramuzas y pruebas; ninguna misión de campaña tiene base enemiga.
3. La HUD muestra el objetivo del paso, los diálogos en cola y una cuenta regresiva «Resistí M:SS» durante los pasos de aguante con guion (Defensa en m03, Salta en m06, cañoneo en m08); el modal de resultado usa el texto de cierre de cada misión y, en las misiones con guion, también el final original de la campaña.
4. **Guarda en tests**: por cada misión, si el original no tiene jugador `team: 2` el escenario no puede tener unidades, oleadas ni edificios enemigos y el guion no puede declarar enemigos (m09); si lo tiene, el nombre enemigo debe coincidir y cada unidad del guion debe pertenecer al conjunto esperado para esa misión. Además, todo edificio exigido por un guion debe estar en `player.build`.

## Revisión por pares (parley, Claude Code · Opus 5.6)

- Corrigió el rumbo de m09 (sin enemigos), m05 (realistas, no infantería de marina), m10 (weichafes/boleadores), m12 (sin `federalc`), m01 (sin `leal` enemigo), m02 (sumar lancero e incendiario) y m11 (objetivo de llegada, no de resistir).
- Señaló que el motor daba victoria por destruir el campamento también en misiones de resistencia y que todas las misiones tenían base enemiga: ambos corregidos.
- Recomendó una hoja de evidencia por afirmación (cita textual, fuente, página, confianza) y empezar por m09, curupayti, m05, m11, m10 y m12, con bibliografía específica mapuche, tehuelche y paraguaya; queda como próximo paso de investigación.

## Fuentes

Wikipedia en español (bajadas con `tools/research_wiki.mjs`):

- https://es.wikipedia.org/wiki/Puerto_San_Juli%C3%A1n · https://es.wikipedia.org/wiki/Expedici%C3%B3n_de_Magallanes_y_Elcano
- https://es.wikipedia.org/wiki/Pedro_de_Mendoza · https://es.wikipedia.org/wiki/Juan_de_Garay · https://es.wikipedia.org/wiki/Pueblo_querand%C3%AD
- https://es.wikipedia.org/wiki/Invasiones_inglesas
- https://es.wikipedia.org/wiki/Revoluci%C3%B3n_de_Mayo · https://es.wikipedia.org/wiki/Batalla_de_Suipacha
- https://es.wikipedia.org/wiki/%C3%89xodo_Juje%C3%B1o · https://es.wikipedia.org/wiki/Batalla_de_Tucum%C3%A1n
- https://es.wikipedia.org/wiki/Combate_de_San_Lorenzo
- https://es.wikipedia.org/wiki/Guerra_gaucha · https://es.wikipedia.org/wiki/Mart%C3%ADn_Miguel_de_G%C3%BCemes
- https://es.wikipedia.org/wiki/Cruce_de_los_Andes · https://es.wikipedia.org/wiki/Batalla_de_Chacabuco
- https://es.wikipedia.org/wiki/Batalla_de_la_Vuelta_de_Obligado
- https://es.wikipedia.org/wiki/Batalla_de_Caseros · https://es.wikipedia.org/wiki/Constituci%C3%B3n_argentina_de_1853
- https://es.wikipedia.org/wiki/Colonizaci%C3%B3n_galesa_en_Argentina
- https://es.wikipedia.org/wiki/Batalla_de_Curupayt%C3%AD · https://es.wikipedia.org/wiki/Guerra_de_la_Triple_Alianza
- https://es.wikipedia.org/wiki/Conquista_del_Desierto · https://es.wikipedia.org/wiki/Zanja_de_Alsina
- https://es.wikipedia.org/wiki/Francisco_Pascasio_Moreno · https://es.wikipedia.org/wiki/Lago_Nahuel_Huapi
- https://es.wikipedia.org/wiki/Hip%C3%B3lito_Yrigoyen · https://es.wikipedia.org/wiki/Ley_S%C3%A1enz_Pe%C3%B1a

Fuentes históricas e institucionales (búsqueda Exa):

- Instituto de Historia y Cultura Naval (Armada española), «San Julián 1520. Revuelta en la escuadra de Magallanes»: https://armada.defensa.gob.es/archivo/mardigitalrevistas/cuadernosihcn/84cuaderno/cap01.pdf
- Instituto Nacional Sanmartiniano, «El Combate de San Lorenzo»: https://sanmartiniano.cultura.gob.ar/noticia/historia-de-san-martin-y-de-la-emancipacion-sudamericana-de-bartolome-mitre-capitulo-4-el-combate-de-san-lorenzo-1813-1814/
- Argentina.gob.ar, «El combate de la Vuelta de Obligado»: https://www.argentina.gob.ar/noticias/el-combate-de-la-vuelta-de-obligado
- Casa Rosada, «A 145 años de la Campaña del Desierto»: https://www.casarosada.gob.ar/slider-principal/50442-a-145-anos-de-la-campana-del-desierto
- Casa Rosada, «209° aniversario del Cruce de los Andes»: https://www.casarosada.gob.ar/informacion/actividad-oficial/9-noticias/51149-209-aniversario-del-cruce-de-los-andes
- SEDICI (UNLP), revista con la cronología del cautiverio de Moreno: https://sedici.unlp.edu.ar/bitstream/handle/10915/47573/Revista_completa.pdf?sequence=1
- Encyclopedia.com, «Curupayty, Battle of»: https://www.encyclopedia.com/humanities/encyclopedias-almanacs-transcripts-and-maps/curupayty-battle
- Honorable Cámara de Diputados, proyecto por el 150.º aniversario del desembarco galés (28 de julio de 1865): https://www.diputados.gob.ar/comisiones/permanentes/cpydhumano/proyecto.html?exp=3237-D-2015

## Guion de misión (`MissionScript`)

A partir de la revisión de Opus 5.6 se agregó un motor de guiones por pasos (`godot/battle/mission_script.gd`): lista de pasos con objetivo, condición de cierre, timeout y `enter`; *watches* por tick; actores; `spawn_group`; `win`/`lose`. Cuando una misión tiene `script_id`, reemplaza las reglas por defecto (oleadas, cuenta regresiva, campamento). La HUD muestra el objetivo en curso y los diálogos.

Guiones escritos (15 de 15 misiones):

- **m03 Agua hirviendo** (`agua_hirviendo.gd`): tomar el Retiro con Liniers y Güemes, y sostener la Defensa del Cabildo frente a dos oleadas inglesas.
- **mayo ¿Dónde está el pueblo?** (`mayo.gd`): llenar la Plaza con el pueblo, ganar los tres cuarteles y vencer a los realistas en Suipacha.
- **m06 La Guerra Gaucha** (`guerra_gaucha.gd`): levantar el corral de los Infernales, emboscar la columna de Jujuy y sostener Salta frente a dos oleadas realistas.
- **caseros La puerta abierta** (`caseros.gd`): llevar a Urquiza a la plaza del Pronunciamiento, formar el Ejército Grande con cuartel y diez soldados, y vencer a Rosas en Caseros.
- **m09 Pan y carne** (`pan_y_carne.gd`): pasar el primer invierno galés con dos casas y comida, levantar el mástil y la capilla de Rawson y lograr la primera cosecha con una acequia; sin enemigos, como en el original.
- **curupayti Curupaytí** (`curupayti.gd`): avanzar con cuatro soldados hasta la trinchera paraguaya y replegarse con cuatro al campamento; la trinchera resiste.
- **m01 El estrecho** (`el_estrecho.gd`): levantar una cruz terminada, repelar el motín de los capitanes amotinados, pasar el invierno con una nueva oleada y salir al oeste hacia el estrecho; los aónikenk nunca son hostiles.
- **m02 Santa María del Buen Aire** (`santa_maria.gd`): juntar víveres con raciones cortas, repelar la oleada querandí a pie, resistir el asedio con flecheros de fuego y sostener el último ataque hasta la refundación de Garay.
- **m04 Tierra arrasada** (`tierra_arrasada.gd`): cargar la caravana del Éxodo con Belgrano, abrir el vado del Pasaje contra la vanguardia realista y llegar a Tucumán.
- **m05 San Lorenzo** (`san_lorenzo.gd`): 8 granaderos con San Martín y Cabral, sin base ni economía; columna realista de 6 hombres marcha desde lejos sobre el convento; si la toma, se pierde; la carga empieza cuando el jugador ordena atacar; a los 2,5 s de combate San Martín cae herido y hay 30 s para llevar a Cabral hasta él; Cabral lo salva a costa de su vida; luego se persigue a la columna y se gana al quebrarla.
- **m07 El cruce** (`el_cruce.gd`): preparar el Ejército de los Andes con bandera y mulas, cruzar la cordillera hasta la marca de Chile y vencer a Maroto en Chacabuco, protegiendo a San Martín y O'Higgins.
- **m08 Cadenas en el Paraná** (`obligado.gd`): montar tres baterías frente al río, aguantar el cañoneo con dos oleadas de infantería de marina y rechazar el desembarco final en la playa.
- **m10 La frontera** (`la_frontera.gd`): frenar el malón en el fortín, cavar tres tramos de la zanja de Alsina, marchar con Roca hasta el río Negro y plantar el mástil de la bandera.
- **m11 La fuga del Perito** (`la_fuga.gd`): juntar cinchas, palos y la lata para la balsa, llegar al Limay y bajar el río hasta el fortín de la Confluencia, sin que caiga Moreno.
- **m12 El granero del mundo** (`granero_mundo.gd`): sembrar cuatro chacras y un granero, cosechar trigo, levantar escuela y comité y llevar a los vecinos a votar antes de que los capangas desalojen la colonia.

El code review posterior de Opus 5.6 sobre el motor y los tres primeros guiones corrigió: caída de San Martín por evento y rescate bloqueante en m05, distancia inicial de la columna y convento marcado, cruz terminada en m01, victoria al cerrar el último paso, transiciones únicas por tick, rutas de derrota probadas, guardado real aislado en tests y rosters de guion verificados contra `players[].team`.

La segunda tanda de guiones (m03, mayo, m06, caseros, m09, curupayti) sumó los edificios de guion (`spawn_building`, cabildo en m03 y mayo), el registro de edificios requeridos en los tests, el reemplazo de las listas de entrenamiento por el elenco explícito de la misión y rutas reales de construcción/combate para m01, m05 y m07 sin teletransportes ni bajas forzadas; el resto de los guiones sigue recorriendo pasos con atajos de test. La revisión posterior de esta tanda corrigió: la retirada de Curupaytí solo cuenta soldados que pisaron la trinchera (y pierde si cae el campamento), el segundo cuartel de Mayo ya no coincide con la Plaza, los diálogos consecutivos se encolan en la HUD, el cuartel de m02 entrena solo su elenco de 1536, el cabildo se busca en un radio acotado y se verifican sus distancias a los marcadores, los aguantes de m03/m06/m08 muestran cuenta regresiva, m03 ya no mezcla granaderos ni highlanders del 71 en 1807 y usa la línea de Pedraza de la Defensa, y se ajustaron el texto de Salta y el objetivo de Caseros.

La revisión final sobre los 9 guiones corrigió además: `mastil` agregado a los edificios construibles de m07 y un guard que exige que cada edificio requerido por un guion esté en `player.build`; en m05, atacar antes de tiempo ya no traba la misión, los jinetes no disparan solos durante la espera y Cabral muere al rescatar a San Martín; los realistas de m07 aparecen del lado de Chile; los finales de guion ahora muestran también el texto original de la campaña; en m11 los víveres se alejan del área de aparición, Moreno y su gente suben a la balsa y los centinelas los persiguen desde atrás; en m08 las baterías deben estar cerca de la línea del río; en m10 el malón aparece fuera de la vista y espera antes de atacar, y el mástil tarda en plantarse; en m12 el marcador y los capangas usan la escuela real y se aclara que votan los vecinos naturalizados; se quitaron chacras sin función de los planes donde no producen; `win()` conserva el final original; y las pruebas cubren más rutas de derrota, el texto original y la validez del bando enemigo.
