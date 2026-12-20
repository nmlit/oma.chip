# oma.chip

Fristående radioplugin för Omarchy 4.6 som spelar **Ericade Radio** (`https://radio.ericade.net/sc/stream/1/`, demoscene & chiptune) med ett klick i baren.

## Funktioner

- **Ikon:** Inverterad klassisk 11×8 Space Invaders-krabba (1978) på transparent bakgrund — vit i viloläge, röd när strömmen spelar.
- **Tooltip:** Visar `Ericade` i viloläge och aktuell låt från strömmens ICY-metadata medan den spelar.
- **Fristående:** Körs i en egen `systemd --user`-enhet (`oma-chip.service`). Stoppar eller påverkar aldrig andra radioplugins.
- **HTTPS med automatisk engångsreserv:** Använder `https://` som standard och faller automatiskt tillbaka på `http://` en gång om spelaren misslyckas inom `OMA_CHIP_FALLBACK_WITHIN` sekunder (default 20 s). Använder aldrig `--tls-verify=no`.

## Installation

```bash
omarchy plugin add https://github.com/nmlit/oma.chip.git --enable
```

## Uppdatering

```bash
omarchy plugin update oma.chip --yes && omarchy-restart-shell
```

## Styrning via IPC

```bash
omarchy-shell -q oma.chip toggle
omarchy-shell -q oma.chip play
omarchy-shell -q oma.chip stop
```

## Miljövariabler

- `OMA_CHIP_URL` – ström-URL (standard: `https://radio.ericade.net/sc/stream/1/`)
- `OMA_CHIP_FALLBACK_URL` – reserv-URL (standard: `http://`-varianten av `OMA_CHIP_URL`, tom stänger av reserv)
- `OMA_CHIP_FALLBACK_WITHIN` – antal sekunder inom vilka ett startfel utlöser reserv-URL:en (standard: `20`)
