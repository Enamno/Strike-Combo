# Combat Prototype

Juego 3D en tercera persona de combate táctico: combos limitados y gestión de **stamina**, **mana** y **postura**.

- **Motor:** Godot 4 (portable, autocontenido) · **Lenguaje:** GDScript
- **Docker:** solo para exportar y correr tests (sin interfaz gráfica)

## Inicio rápido

```powershell
.\tools\setup-godot.ps1     # descarga Godot en tools/godot (una sola vez)
.\tools\open-editor.ps1     # abre el proyecto en el editor
```

## Docker (exportar y tests)

```powershell
docker compose run --rm test             # corre game/tests/unit
docker compose run --rm export-windows   # genera builds/windows/
docker compose run --rm export-linux     # genera builds/linux/
```

## Estructura

```
proyect/
├── tools/                      Scripts de utilidad
│   ├── setup-godot.ps1         Descarga Godot portable
│   ├── open-editor.ps1         Abre el editor con el proyecto
│   └── godot/                  Godot + su configuración (ignorado por git)
├── docker-compose.yml          Servicios: test, export-windows, export-linux
├── docker/
│   ├── Dockerfile              Godot headless + plantillas de exportación
│   └── scripts/                export.sh, test.sh (corren dentro del contenedor)
└── game/                       Proyecto Godot
    ├── project.godot
    ├── assets/                 Recursos externos (sin lógica)
    │   ├── models/             Modelos 3D (.glb)
    │   ├── textures/           Una carpeta por textura: original + versión *_painted (origen y licencia en CREDITS.md)
    │   ├── materials/          Materiales del mapa hechos con esas texturas
    │   ├── environments/       Ambientes: cielo, luz ambiental y neblina (warm_afternoon)
    │   ├── audio/
    │   └── fonts/
    ├── data/                   Datos de balanceo (.tres) — se editan sin tocar código
    │   ├── stats/              StatsData: vida/stamina/mana/postura por personaje
    │   ├── armor/              ArmorData: casco, pechera, rodilleras, botas, capa
    │   ├── blocks/             BlockStats sin armas (las armas traen el suyo)
    │   ├── weapons/            WeaponData: un archivo por arma
    │   ├── attacks/            AttackData: un archivo por golpe del combo
    │   └── abilities/          AbilityData: un archivo por habilidad (4 activas + 1 pasiva por atributo)
    ├── scenes/
    │   └── levels/             Niveles: test_arena (combate), village (pueblo inicial, provisorio)
    ├── src/                    Código (.gd) y escenas (.tscn) de cada sistema
    │   ├── abilities/          AbilityData (costo, enfriamiento, emisión, arma requerida), AreaAbility (golpes en área), AbilityLibrary (catálogo), AbilityBalance (fórmula de eficiencia; ver docs/Spell Balance.xlsx)
    │   ├── core/
    │   │   ├── state_machine/  Máquina de estados genérica
    │   │   └── graphics/       GraphicsQuality (niveles y escalones), AutoQuality (cuándo bajar o subir para 60 FPS)
    │   ├── components/         Piezas reutilizables entre personajes
    │   │   ├── attributes/     Attributes (6 atributos → 24 estadísticas), StatFormulas (daño, reducciones)
    │   │   ├── stats/          StatsComponent, ResourcePool, PoolConfig, StatsData
    │   │   ├── abilities/      AbilityComponent: 4 activas (1-4) + 1 pasiva, enfriamientos y costos
    │   │   ├── combat/         Hitbox (hace daño), Hurtbox (recibe daño)
    │   │   └── equipment/      EquipmentComponent: equipa piezas y aplica sus efectos
    │   ├── debug/              Herramientas de desarrollo (EquipmentDebug: teclas F1–F6; texture_painter: genera las texturas *_painted; character_builder: arma cuerpos, armaduras y animaciones)
    │   ├── equipment/          EquipmentSlot, EquipmentData, HandItemData, ArmorData, BlockStats, EquipmentStats
    │   │   └── armor/          Visuales provisorios de cada armadura
    │   ├── entities/
    │   │   ├── character/      Character: base común de jugador y enemigos
    │   │   │   └── states/     Estados compartidos: Attack, Block, Dodge, Stagger, Dead, Cast (habilidades)
    │   │   ├── player/         Player, CameraRig
    │   │   │   └── states/     Move + versiones con input de Attack y Block
    │   │   ├── humanoid/       CharacterModel: cuerpo visible con ropa y animaciones; Mannequin: guía invisible que lleva armas y golpes
    │   │   ├── training_dummy/ Muñeco de práctica (se reinicia solo; ataque opcional para practicar el bloqueo)
    │   │   └── enemies/        Enemy (IA táctica)
    │   │       └── states/     Chase (perseguir/atacar), Recover (alejarse a recuperar), EnemyAttack
    │   ├── world/              Piezas del mapa
    │   │   ├── surfaces/       relief_surface: shader de suelos y muros con profundidad aparente (parallax)
    │   │   ├── vegetation/     GrassField: pasto 3D con viento (densidad ajustable)
    │   │   └── blockout/       BlockoutBuilding: edificio provisorio hueco con puerta y letrero
    │   ├── weapons/            Weapon, WeaponData, ShieldData, AttackData, AttackTimeline, ComboSequence
    │   │   ├── sword/          Espada (una mano)
    │   │   ├── greatsword/     Mandoble (dos manos)
    │   │   ├── shield/         Escudo de madera
    │   │   └── fist/           Puño (hitbox; se usa sin armas)
    │   └── ui/
    │       ├── hud/            HUD del jugador (barras, aviso de agotado, AbilityBar)
    │       ├── menus/          AbilityMenu (K), ComboMenu (J), CharacterMenu (C), GraphicsMenu (O: calidad gráfica)
    │       ├── components/     StatBar (barra reutilizable), AbilitySlotView (espacio de habilidad), ScaledTextLabel (valores escalados en naranja + globo con %)
    │       └── world/          UI en el mundo 3D: DamageNumber
    ├── export_presets.cfg      Presets de exportación (Windows, Linux)
    └── tests/
        ├── test_runner.gd      Ejecuta todos los tests
        ├── test_case.gd        Clase base con assert_eq, assert_true...
        ├── unit/               Un archivo test_*.gd por sistema
        └── smoke/              Escenas reales con input simulado
```

## Controles

| Tecla | Acción |
|---|---|
| WASD | Moverse (relativo a la cámara) |
| Mouse | Girar la cámara |
| Shift (mantener) | Correr (1,75 × caminar) |
| Shift (toque) | Evadir: paso rápido atrás, o de lado si te mueves con A/D. Sin invencibilidad; cuesta 4 de stamina por metro |
| Espacio | Saltar |
| Clic izquierdo | Atacar (con dos armas alterna manos) |
| Clic derecho (mantener) | Bloquear: frontal, cuesta stamina; sin stamina se rompe la guardia |
| 1 – 5 | *(prueba)* 1 Espada+Escudo · 2 Dos espadas · 3 Mandoble · 4 Sin armas · 5 Armadura |
| Ctrl | Esquivar con invencibilidad breve (sin dirección = paso atrás) |
| O | Opciones gráficas: Automática (60 FPS), Alta, Media, Baja |
| Esc | Liberar / capturar el mouse |

Las acciones se definen en `game/project.godot` (sección `[input]`) y se pueden editar en *Proyecto → Configuración del proyecto → Mapa de entrada*.

## Equipamiento

6 categorías: **Armas** (mano derecha + mano izquierda), **Casco**, **Pechera**, **Rodilleras**, **Botas**, **Capa**.
Todos los espacios son opcionales.

**Manos:**
- Arma de **una mano** (espada): en cualquier mano; se pueden llevar dos.
- Arma de **dos manos** (mandoble): ocupa ambas manos.
- **Escudo**: cuenta como arma, solo en la mano izquierda.
- **Clic izquierdo ataca**: con un arma, su combo; con dos armas, alterna manos (D, I, D, I, final D).
- **Sin armas: puños** (directo D, directo I, gancho D). Con solo escudo, golpea el puño derecho.
- **Clic derecho siempre bloquea**: se usa el mejor bloqueo entre ambas manos (escudo > armas > sin armas).

- **Armadura física:** 10 base + Fuerza. Daño final = `A² / (A + D)`, con `D = max(0, armadura − penetración)`.
- **Piezas de armadura:** cada una va asociada a un atributo (casco: Fuerza o Inteligencia, pechera:
  Constitución, rodilleras: Sabiduría, botas: Destreza, capa: Carisma) y da 1 punto neto, sorteado al
  obtenerla: ligera +1, media +2/−1, pesada +4/−3. Los positivos caen en hasta 3 stats del atributo;
  los negativos, en stats sin positivos.
- **Ataque:** daño físico (Fuerza) + bono del arma (espada +5, mandoble +12). Cada golpe cuesta esa misma cantidad de stamina al lanzarlo.
- **Bloqueo:** cuesta 1 de stamina por cada punto de daño absorbido.
  Solo se pierde al quedarse sin stamina; la postura baja no lo impide.
- **Combo aéreo:** todos los golpes salen hacia donde se dio el primero, hasta volver al suelo.
- **Postura:** baja con el daño recibido (tras armadura y bloqueo). Con postura, los golpes no te interrumpen.
  En 0 quedas **vulnerable**: cada golpe que no bloquees te provoca un **retroceso** (1,1 s sin acciones, empuje 0,5 m).
  Dejas de ser vulnerable al recuperar el 50 %.
- **Atributos:** cada personaje con un `Attributes` (data/attributes/) saca de ahí vida, stamina, maná, postura,
  sus regeneraciones, velocidad de movimiento y de ataque, y distancia de evasión.
- **Fuera de combate:** la vida y el maná solo se regeneran tras 5 s sin dar ni recibir daño.

## Convenciones

- Archivos y carpetas en `snake_case`; clases (`class_name`) en `PascalCase`.
- Cada escena va junto a su script: `player.tscn` + `player.gd`.
- Los números de balanceo van en `data/`, nunca escritos a mano en el código.
