# MAKIPURA Box

Aplicación táctil infantil en Godot 4.7.2. Este repositorio es autocontenido: contiene `project.godot`, escenas, scripts, recursos y un instalador para Linux x86_64. La demo local funciona sin servidor, Docker ni navegador. El diseño parte de las [pantallas favoritas del proyecto Stitch](https://stitch.google.com/projects/10336029112284046600).

## Abrir

Lee [install.md](install.md) para instalar desde cero. Si ya tienes Godot 4.7.2:

```bash
godot --path .
```

La pantalla de entrada muestra emociones y permite abrir **Respirar**, **Baile**, **Moverme** con la ranita, **Juego**, **Mi rutina**, **Quiero decir**, **Pausa** y **Ayuda**. En modo demo, las elecciones se quedan en este equipo. Con `MAKIPURA_BOX_URL` se conecta al servidor local del piloto: recibe el inicio y control de sesión desde el panel del terapeuta y le envía las elecciones del niño.

Los eventos enviados tienen `schema_version: 1`, `session_id`, `event_id`, `timestamp_ms` y una acción. El Box conserva los eventos sin confirmar en `user://pending-events.json`, los reenvía tras reconectar o reiniciar y los borra al recibir `EVENT_ACK`. El servidor debe deduplicarlos por `event_id`. Las preferencias sensoriales de la sesión permiten apagar sonido, reducir animaciones y elegir dos ritmos de respiración.

## Pruebas del proyecto

```bash
godot --headless --path . --script res://tests/smoke.gd
godot --headless --path . --script res://tests/outbox_smoke.gd
```

El proyecto es un piloto con contenido de demostración. El uso con personas requiere revisión clínica, pruebas en pantalla táctil real, modo kiosk del sistema y un entorno seguro para los datos. Las ilustraciones de ranita, koala y zorro provienen del proyecto Stitch; Lexend se distribuye bajo la licencia incluida en `assets/OFL-Lexend.txt`.

## Baile guiado

Baile muestra un avatar en espejo con patrones de tres tiempos: un gesto en cada pulso. Incluye Brazos (derecho, izquierdo, ambos), Pecho y palmas (ambos arriba, pecho, aplauso), Boca (abrir, cerrar, sonreír), Cabeza (derecha, centro, izquierda) y Combinado (pecho, boca, cabeza). El pulso visual y sonoro se ajusta a 40 o 60 por minuto. Cada patrón puede repetirse continuamente o terminar después de una vuelta. Permite seleccionar pasos, reiniciar, silenciar, pausar y terminar. El avatar demuestra movimientos; no usa cámara ni evalúa su ejecución.

Prueba específica: `godot --headless --path . --script res://tests/dance_smoke.gd`.

## Llegada al box y agenda visual

La aplicación local abre «¡Hola! ¿Cómo te llamas?». Permite crear un perfil por nombre o elegir uno guardado; Agustín se incluye como ejemplo inicial. Después de elegir se prepara y activa ese perfil. El terapeuta puede elegir imágenes con palabras o solo palabras, reducir animaciones y seleccionar Baile, Moverme o Respirar para el primer paso. Al activar el perfil aparecen el saludo, la pregunta «¿Cómo estás?» y la agenda: movimiento, figuras y elección del niño. Se puede responder «No sé», «Prefiero no decir» o responder después; el sistema no infiere emociones.

Cada actividad completada vuelve a la agenda y marca el paso correspondiente. Consultar «Mi agenda», pausar o abrir «Quiero decir» conserva la actividad en curso. La demo no crea expedientes ni registra una evaluación clínica.

El servidor puede incluir `child_profile: {"id": "perfil", "name": "Nombre", "support_mode": "visual"}` en `START_SESSION` (`text` para solo palabras). Su activación remota abre directamente el saludo; `require_activation: true` muestra antes la preparación local. Cada elemento de `routine` admite `route`: `baile`, `moverme`, `respirar`, `game` o `choice`. Los servidores que no envían perfil conservan el inicio anterior. Se agregan los eventos `profile_activated`, `checkin_deferred` y `step_completed`; la finalización de una actividad no equivale a un logro clínico.

Verificación del recorrido: `godot --headless --path . --script res://tests/arrival_smoke.gd`.

## Perfiles locales y salida

Los nombres y las preferencias de apoyo visual, sonido, movimiento inicial y animaciones se guardan en `user://profiles.json`. Crear un nombre que ya existe vuelve a ese perfil. Cada entrada inicia una sesión nueva con identificador propio; no se restauran respuestas ni actividades de sesiones anteriores.

«Salir» está disponible desde la preparación, bienvenida, agenda y actividades, incluso durante una pausa. Detiene el contenido y vuelve al selector de perfiles dejando la aplicación abierta. En modo conectado deja el equipo esperando una nueva sesión del terapeuta. La cola de eventos pendientes conserva su funcionamiento y se emite `session_left` antes de limpiar la sesión.

Prueba de persistencia y cambio de usuario: `godot --headless --path . --script res://tests/profiles_smoke.gd`.
