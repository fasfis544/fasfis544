# Meme Roll

Juego de Roblox desarrollado por **Fabricio Quiroga** (`fabruz5`). Coleccioná memes con la ruleta y competí en duelos de subastas: tenés un presupuesto limitado y gana quien arma el equipo con más puntos.

**[Jugar en Roblox](https://www.roblox.com/games/80084656987286/Meme-Roll)**

![Portada oficial de Meme Roll: un gato con lentes, monedas y el mural de memes](capturas/portada.png)

## Cómo se juega

- **Duelos 1 contra 1:** buscá un rival o practicá contra el bot. En cada una de las diez rondas podés pujar por el meme en juego o guardar tu presupuesto para después.
- **Ruleta y colección:** girá la ruleta para desbloquear memes de distintas rarezas. La Wiki y el mural del lobby muestran cuáles ya encontraste.
- **Monedas y mejoras:** recogé monedas por el mapa y aprovechá el evento ×5. La tienda permite conseguir mejoras y personalizar tu silla.

## Capturas del juego

| Lobby y mural de la colección | Duelo de práctica contra el bot |
| --- | --- |
| ![Avatar en el lobby frente al mural y los accesos a las mesas de duelo](capturas/lobby.png) | ![Ronda de subasta con el meme en juego, el saldo de ambos jugadores y los controles de puja](capturas/duelo.png) |
| **Meme desbloqueado en la ruleta** | **Evento de monedas ×5** |
| ![Pantalla de la ruleta que anuncia un meme mítico nuevo para la Wiki](capturas/ruleta.png) | ![Monedas con el multiplicador ×5 activo frente al mural](capturas/evento-x5.png) |

## Código y Roblox Studio

El juego usa **Roblox Studio**, **Luau** y **Script Sync**. El servidor procesa las pujas, el saldo y las recompensas; la interfaz muestra el estado de la partida y la colección. El saldo y los memes desbloqueados se guardan con `DataStoreService`.

| Carpeta | Ubicación en Studio | Qué contiene |
| --- | --- | --- |
| [`ReplicatedStorage/`](ReplicatedStorage/) | `ReplicatedStorage` | Catálogos, tipos, rarezas, probabilidades y componentes compartidos. |
| [`ServerScriptService/`](ServerScriptService/) | `ServerScriptService` | Emparejamiento, subastas, economía, recompensas y persistencia. |
| [`StarterPlayerScripts/`](StarterPlayerScripts/) | `StarterPlayer > StarterPlayerScripts` | Interfaz del lobby, duelos, ruleta, tiendas y controles. |

Para probar estos scripts en Studio, abrí el lugar original con permisos de edición, vinculá las tres carpetas a sus ubicaciones del Explorador con Script Sync y ejecutá **Probar**. El mapa y las instancias del lugar se mantienen en Roblox Studio; con los scripts solos no se puede abrir el juego desde una plantilla vacía.
