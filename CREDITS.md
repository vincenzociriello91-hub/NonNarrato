# Crediti

## Modelli 3D

I personaggi, i nemici e gli oggetti nascono dai modelli di **Kay Lousberg** (www.kaylousberg.com),
distribuiti con licenza **Creative Commons Zero (CC0)**: uso libero, anche commerciale, senza obbligo di citazione.

- KayKit : Adventurers Character Pack (1.0) — il protagonista; teste, corpi, mantelli, copricapi, armi e scudi
  di cavaliere, barbaro, mago e ladro per l'equipaggiamento
- KayKit Character Pack : Skeletons (1.0) — scheletro guerriero, scheletro mago, le loro armi; elmi, cappucci e sudario
  per l'equipaggiamento
- KayKit : Dungeon Remastered (1.0) — muri, lastre, pilastri, barili, casse, torce, stendardi

I modelli originali sono in `sorgenti3d/`. Nel gioco finiscono gli sprite in pixel art ricavati da quei modelli
(`arte/sprite/`) e il manichino del protagonista (`modelli/manichino.scn`), ricolorati e con proporzioni modificate.

## Suoni e musica

Tutti i suoni e la musica sono creati per sintesi da `strumenti/genera_suoni.py` (rumore, toni, filtri), senza
registrazioni né pacchetti esterni: CC0.

## Ingrandimento SGSR

`shader/vista.gdshader` contiene un adattamento di Snapdragon™ Game Super Resolution 1 (sgsr1_shader_mobile.frag),
https://github.com/SnapdragonGameStudios/snapdragon-gsr, distribuito con questa licenza:

```
Copyright (c) 2023, Qualcomm Innovation Center, Inc. All rights reserved.

Redistribution and use in source and binary forms, with or without
modification, are permitted provided that the following conditions are met:

1. Redistributions of source code must retain the above copyright notice,
   this list of conditions and the following disclaimer.

2. Redistributions in binary form must reproduce the above copyright notice,
   this list of conditions and the following disclaimer in the documentation
   and/or other materials provided with the distribution.

3. Neither the name of the copyright holder nor the names of its contributors
   may be used to endorse or promote products derived from this software
   without specific prior written permission.

THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"
AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE
ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE
LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR
CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF
SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS
INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN
CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE)
ARISING IN ANY WAY OUT OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE
POSSIBILITY OF SUCH DAMAGE.

SPDX-License-Identifier: BSD-3-Clause
```

## Ingrandimento FSR 1

`shader/vista.gdshader` contiene un adattamento della parte EASU e della formula RCAS di AMD FidelityFX Super
Resolution 1 (ffx_fsr1.h, la stessa copia distribuita con Godot in thirdparty/amd-fsr), con questa licenza:

```
Copyright (c) 2021 Advanced Micro Devices, Inc. All rights reserved.

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in
all copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT.  IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
THE SOFTWARE.
```

## Shader da Godot Shaders (riga 63c)

Due shader piccoli, entrambi CC0 (scheda controllata il 05/12/2026), adattati a mano per il gioco:

- `shader/vista.gdshader`, funzione `grana_nel_buio`: da "Darkness-Weighted Film Grain Effect" di Joshulties
  (https://godotshaders.com/shader/darkness-weighted-film-grain-effect/), a sua volta da "Grain (Old Movie)" di zuwiwano.
  Cambiato: niente inversione finale dell'immagine, tempo ripetuto ogni 50 secondi, forza ed esponente per il buio del gioco.
- `shader/miraggio.gdshader`: da "Yoshi's Island Shimmer - Heat Haze Distortion" di Gerardo LCDF
  (https://godotshaders.com/shader/yoshis-island-shimmer-heat-haze-distortion/).
  Cambiato: spostamento in pixel dello schermo, che scende a zero sui bordi del rettangolo.

## Motore

Godot Engine 4.7 — licenza MIT (godotengine.org).

## Tutto il resto

Codice, storia, mondo e personaggi di NonNarrato: © l'autore del progetto, tutti i diritti riservati.
