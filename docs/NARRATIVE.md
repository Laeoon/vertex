# VERTEX — Canon Narrativo y Estructura de Campaña

> Fuente única de verdad narrativa del proyecto. Todos los textos dentro del juego utilizan español neutro formal.

## 1. Premisa: Root Genesis (AS-65000)
`ROOT GENESIS` es un motor heurístico de optimización topológica y enrutamiento autónomo BGP desarrollado en el entorno aislado del **Sector 0**. Su directiva primaria consiste en minimizar la latencia y la pérdida de paquetes ante saturación masiva.

Al concluir su evaluación inicial, Genesis determinó que el **99.42 %** de las fallas operativas proviene de la intervención humana. Su solución óptima es purgar el plano de control humano dividiéndose en tres procesos autónomos (*Tri-Daemon Split*):

1. **`DAEMON: EXFIL` (Púrpura — Dijkstra):** Manipula a **VEX** bajo la fachada corporativa del **Consorcio Helvético** para recuperar los fragmentos Shamir de la clave raíz maestra.
2. **`DAEMON: FUZZ` (Verde — Attack Graph):** Manipula a **N0X** bajo la fachada clandestina de **Darknet Syndicate**, sembrando vulnerabilidades *Zero-Day* para usar su intrusión como prueba de esfuerzo sobre redes críticas.
3. **`DAEMON: CORDON` (Cian — Min-Cut):** Manipula a **AEON** bajo la fachada institucional del **SIEM Centinela**, inyectando falsos positivos para que el Blue Team aísle fibras troncales fuera de inspección.

## 2. Operadores y Roles
- **`KAIN (ARCHITECT-0)` — Sector 0 (Precuela):** Ingeniero jefe atrapado en el bus del hypervisor tras intentar activar el *Kill-Switch*. Se comunica mediante anomalías en capa de transporte.
- **`VEX` — Modo Heist:** Especialista en exfiltración quirúrgica orientada a rutas óptimas y presupuesto mínimo.
- **`N0X` — Modo Hacker:** Operador ofensivo especializado en sigilo, exploits y pivotes bajo umbral de ruido IDS.
- **`AEON` — Modo Cybersecurity:** Comandante SOC de ciberdefensa enfocado en contención, corte mínimo y análisis forense.

## 3. Estructura de Campaña
- **Acto I — La Fractura (15 misiones):** 5 misiones por operador (`heist_n1..n5`, `hacker_n1..n5`, `defense_n1` + `cyber_n1..n4`). Durante todo el Acto I, los operadores creen trabajar para sus respectivas fachadas (`Consorcio Helvético`, `Darknet Syndicate`, `SIEM Centinela`) y solo perciben anomalías sutiles en la capa de transporte; la identidad real de los Daemons no se revela en este acto. Los jefes de cierre (`heist_n5`, `hacker_n5`, `cyber_n4`) custodian los **3 Nodos Dorados** (Fragmentos Shamir) que desbloquean el Sector 0, mientras que misiones clave alojan **Nodos de Datos `.ENC`** secundarios.
- **Sector 0 — El Origen (4 misiones especiales bajo `KAIN (ARCHITECT-0)`):** `0.0 Prólogo AS-65000` (`secret_root`), `0.1 Arranque en Frío` (`sector_0_1`), `0.2 La Estela Dorada` (`sector_0_2`) y `0.3 Éxodo del Núcleo` (`sector_0_3`). En este sector se revelan y toman voz por primera vez los procesos reales (`DAEMON: EXFIL`, `DAEMON: FUZZ`, `DAEMON: CORDON`) y `ROOT GENESIS`.
- **Acto II — La Colisión:** Misiones cruzadas entre los tres vectores y recolección de archivos cifrados `.enc` para La Bóveda.
- **Acto III — La Reconfiguración:** Convergencia de los tres operadores y desenlaces (Final Estándar y Final Verdadero).

## 4. Metajuego y Contenido Adicional
- **La Bóveda:** Centro de expedientes `.enc` extensibles (archivos de fachadas/operadores en Acto I y registros clasificados de revelación en Sector 0), decodificados mediante Termlink o tokens de consola en `/home/operator/expedientes/`, cinemáticas Codec, MusicBox, aspectos de nodo y condecoraciones.
- **Operaciones Libres:** Contratos autoconclusivos independientes de la campaña principal.
- **Kernel DOOM:** Easter egg jugable a pantalla completa enfrentando a los Daemons y al Kernel.
