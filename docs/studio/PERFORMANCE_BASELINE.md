# Misure di riferimento

Macchina: MacBook Intel i5-1038NG7, Iris Plus, 16 GB, macOS 26.7.3, Godot 4.7.2 Compatibility.
Gli FPS si confrontano solo alla pari: vecchio e nuovo alternati, stessa ora, stessa risoluzione (`osserva_<zona>`).

## Bella Farnia, qualità Media, 1600×900, a corrente, 2/12/2026
«Prima» è il commit 8d36ceb (tre giri), «dopo» la slice finale (due giri), alternati. Il limite è 60 FPS.

| Punto | FPS prima | FPS dopo | Triangoli prima | Triangoli dopo |
|---|---|---|---|---|
| campo | 50,5 | 51,9 | 1.503.469 | 853.211 |
| riva | 46,9 | 46,5 | 856.449 | 580.859 |
| strada_25 | 46,4 | 46,8 | 667.003 | 425.321 |
| strada_60 | 60,4 | 60,3 | 273.576 | 273.680 |
| rimessa | 46,5 | 46,6 | 827.991 | 561.579 |
| radio | 46,5 | 45,3 | 825.718 | 558.914 |
| edicola | 49,2 | 47,7 | 817.077 | 549.557 |
| interno | 57,4 | 58,2 | 295.445 | 270.885 |

Caricamento e primi tre fotogrammi: prima 10,2 s, dopo circa 11,6 s (peggiorato di circa 1,5 s: M7-01).

## Qualità a Sabaudia (`t_qualita`, 960×540, a corrente)
56 / 52 / 41 FPS a Bassa / Media / Alta: i 60 / 53 / 41 del 24/11 erano a corrente. A batteria lo stesso codice dà 28 / 20 / 15.

## Nella stessa macchina a batteria
Media 24/23/22/31 FPS agli stessi punti (960×540): circa la metà. A batteria il Mac rallenta, non il gioco.

## Cosa costa (Media, strada_25, a batteria, 46 ms per fotogramma)
Ombre del sole 8,5 ms · erba 4 · SSAO 2,7 · lampade 2,7 · MSAA 1,5 · glow 0,6. Con un quarto dei pixel si passa solo da 23 a 28 FPS: il riempimento non è il limite principale (ipotesi: CPU e driver, non misurabile qui perché OpenGL su macOS non dà il tempo della GPU). I draw call pesano: dividere in celle centinaia di gruppi piccoli costava circa 2,5 ms.
