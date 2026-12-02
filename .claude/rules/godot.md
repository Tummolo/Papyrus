# Regole per godot/
- Renderer Compatibility: niente nebbia volumetrica, SSR, decal. Verificare sulla documentazione della 4.7 prima di usare un effetto.
- `--check-only` su ogni script toccato prima di lanciare prove.
- Valori presi da Dictionary/Array: tipo esplicito (`var x: float = d["x"]`).
- MultiMesh per ciò che si ripete; ombre solo dove si leggono; SphereMesh sempre con segmenti ridotti.
- Non modificare `godot/` mentre una serie di prove sta girando.
