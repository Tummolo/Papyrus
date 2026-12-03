#!/bin/bash
# ComfyUI locale per i concept (Asset Factory 2.0). NON ESEGUITO: serve il sì dell'autore (installazione di ~3 GB
# fuori dal repository e un modello con la sua licenza). Su questo Mac (Iris Plus, niente CUDA/Metal per torch)
# gira solo su CPU: 3-8 minuti per un'immagine 512x384. Le immagini sono riferimenti, mai asset del gioco.
#   bash tools/integrations/comfyui_installa.sh      poi:   ~/papyrus-strumenti/ComfyUI/avvia.sh
set -eu
DEST="$HOME/papyrus-strumenti/ComfyUI"
VERSIONE="v0.3.40"   # tag fissato: aggiornare solo dopo averne letto le note di rilascio
[[ -d "$DEST" ]] && { echo "già presente: $DEST"; exit 0; }
git clone --depth 1 --branch "$VERSIONE" https://github.com/comfyanonymous/ComfyUI.git "$DEST"   # GPL-3.0, solo strumento
python3 -m venv "$DEST/.venv"
"$DEST/.venv/bin/pip" install --upgrade pip
"$DEST/.venv/bin/pip" install torch torchvision torchaudio --index-url https://download.pytorch.org/whl/cpu
"$DEST/.venv/bin/pip" install -r "$DEST/requirements.txt"
cat > "$DEST/avvia.sh" <<'X'
#!/bin/bash
cd "$(dirname "$0")" && exec .venv/bin/python main.py --cpu --listen 127.0.0.1 --port 8188
X
chmod +x "$DEST/avvia.sh"
echo "Modello: scaricare a mano v1-5-pruned-emaonly.safetensors (licenza CreativeML OpenRAIL-M, uso commerciale delle immagini consentito con le sue restrizioni d'uso) in $DEST/models/checkpoints/"
