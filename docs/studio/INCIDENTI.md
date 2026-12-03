# Incidenti della macchina di sviluppo

## 3/12/2026, 14:50: sessione grafica di macOS riavviata («crash»)
**Fatti, dai rapporti di macOS e dai log:**
- 14:50:59: rapporto `WindowServer-2026-12-03-145059.ips`, terminazione `WATCHDOG` con «monitoring timed out for service: WindowServer». WindowServer non rispondeva da 5,56 s: macOS lo ha terminato e la sessione grafica è ripartita con tutte le applicazioni. **Il Mac non si è spento** (acceso da 3 giorni).
- In quel momento era in primo piano Godot (PID 55794, circa 800 MB), sul giro 2 di `osserva_bella_farnia` con il driver **ANGLE** (OpenGL ES su Metal) e il vsync spento. Il suo log si interrompe a metà, alla vista `strada_25`.
- 09:49: rapporto `Kernel_…gpuRestart`, riavvio della GPU per «Processing hang» attribuito a Godot. Coincide con la prova di Forward+/Vulkan rimasta appesa (`docs/studio/RENDERER.md`).
- Subito dopo il riavvio il carico medio era 134 a 5 minuti. È l'avvio di sistema: Spotlight, compilazione degli shader Metal, Siri.

**Causa probabile, non dimostrata:** Godot con un driver sperimentale (ANGLE/Metal, prima Vulkan) che satura l'Iris Plus fino a bloccare il compositore. Il primo giro con ANGLE era finito bene: il problema non si ripete a ogni avvio.

**Misure prese:**
1. ANGLE, Forward+ e Mobile fuori dalle prove automatiche. Si provano solo a mano, con un solo processo grafico.
2. Mai più di un Godot alla volta. Le prove dei worktree degli agenti si fanno in sequenza, non in parallelo.
3. Un solo agente pesante alla volta. Blender e Godot non vanno mai insieme.
4. Prima di misure e prove lunghe controllare il carico (`uptime`): niente misure con carico medio sopra 4.
5. Commit dopo ogni passo verificato.

**Misura persa:** il confronto OpenGL contro ANGLE non è valido. Due giri su tre (uno nativo, uno ANGLE) hanno un tetto fisso a 30 FPS, il terzo (nativo) ne fa 55: il tetto dipende dallo stato della macchina, lo stesso che il QA ha visto in `qualita`, non dal renderer.
