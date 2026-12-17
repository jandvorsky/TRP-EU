# Indikácia priebehu platby cez POS vo formulároch `Platba` a `Storno`

> **Stav: REALIZOVANÉ (6.12.2026).** Helper `ECR3_SetIndicator()`,
> `ECR3_Repaint()`, `ECR3_OnProgress()` sú v `progs\plib.prg` a hook
> `ECR3_OnProgress("POS_ODOSLANE")` je v `ECR3_Exchange()`. **Pole `txtPosStav`
> sa vytvára automaticky za behu (`AddObject`) – vo VFP IDE netreba pridávať
> žiadny nový control.** Zostávajú iba vloženia volaní do `Do()` oboch foriem
> (Patch A v §5 `ECR3-POS.md` pre `frmPlatba`, Patch C pre `frmStorno`).
> Verzia v `include\konstanty.h` zostáva 7.1.0.0. Overené v reálnom VFP9 –
> viď §10. Tabuľka nižšie je mierne upravená oproti pôvodnému návrhu: pole sa
> už **nevytvára v IDE**, ale za behu, a `frmStorno` má vlastný kontext
> `VRATENIE` s vlastnými textmi.

## 1. Cieľ

Pri platbe kartou cez POS nemá obsluha počas čakania na terminál žiadnu spätnú
väzbu – `ECR3_Pay()` je **blokujúce** volanie (socket `send` + čakanie na
odpoveď, až `TimeoutSec=60`). Cieľom je viditeľný, ale **nevýrazný** stavový
prvok priamo vo `frmPlatba`, ktorý sa postupne mení podľa priebehu:

```
klik OK →  [ POS platba ]  →  [ POS platba ]  →  [ POS zaplatené ]
            šedá, nevýrazná   zelená           zelená
                                  ↘ [ Zamietnutá POS platba ]  žltá
                                  ↘ [ Chyba POS platby ]       červená
```

## 2. Stavový stroj (5 stavov + skrytý)

| # | Kód (`tcStav`) | Text poľa | Pozadie | Text | Kedy sa nastaví |
|---|---|---|---|---|---|
| 0 | `POS_PLATBA` | `POS platba` | `RGB(240,240,240)` svetlá šedá | `RGB(110,110,110)` šedá, **bez boldu** – *nevýrazne* | hneď po kliknutí na **OK**, len ak je platba cez POS potrebná (`ECR3_Enabled() AND chkKarta=1 AND txtKarta>0`), ešte **pred** volaním `ECR3_Pay()` |
| 1 | `POS_ODOSLANE` | `POS platba` | `RGB(198,239,206)` svetlá **zelená** | `RGB(0,96,0)` tmavá zelená, bold | po potvrdení, že čiastka bola **odoslaná do POS** (pozri §4 – hook po úspešnom `send()`) |
| 2 | `POS_ZAPLATENE` | `POS zaplatené` | zelená ako #1 | tmavá zelená, bold | `ECR3_IsApproved()` = `.T.` |
| 3 | `POS_ZAMIETNUTE` | `Zamietnutá POS platba` | `RGB(255,235,156)` svetlá **žltá** | `RGB(120,80,0)` tmavohnedá | odpoveď prišla, ale `result.code` je `Failed` / `Cancelled` / `TryAgain` / `TransactionNotFound` / `InvalidCard` … (všetko okrem schválených kódov) |
| 4 | `POS_CHYBA` | `Chyba POS platby` | `RGB(255,199,206)` svetlá **červená** | `RGB(140,0,0)` tmavočervená | žiadna odpoveď / timeout / výnimka (`ECR3_HasResponse() = .F.`) |
| — | `SKRYT` (prázdny kód) | `""` | — | — | pri `Init` formu, po `NovyBlok()` / `Release()`, a vždy keď POS nie je potrebný |

**`frmStorno` (kontext `VRATENIE`)** používa tie isté farby a kódy, ale vlastné
texty: `POS vrátenie` → `POS vrátené` / `Zamietnuté POS vrátenie` /
`Chyba POS vrátenia`. Kontext sa určuje tretím parametrom
`ECR3_SetIndicator(toForm, tcStav, "VRATENIE")`; predvolený kontext je `PLATBA`.
`goE3Form`/`gcE3Kontext` sú `PUBLIC` z `ECR3_Init()`, takže hook v
`ECR3_Exchange()` (`ECR3_OnProgress("POS_ODOSLANE")`) zmení šedú na zelenú
aj na storne bez ďalšieho zásahu.

> Farby sú svetlé odtiene (tint), aby text zostal čitateľný aj na tlačiarni
> aj na monitore s nižším jasom. Ak sa má farbiť skôr *text* než pozadie,
> stačí v `ECR3_SetIndicator()` prehodiť `lnBack`/`lnFore`.

## 3. Umiestnenie vo formulári (**bez zásahu do `.vcx`**)

`frmPlatba` (`libs\myforms.vcx`, SCCTEXT `libs\myforms.vca:7099`):
rozmery **475 × 435**. Existujúce prvky:

| Prvok | Top | Left | Poznámka |
|---|---|---|---|
| `chkKarta` | 349 | 24 | prepínač platby kartou |
| `txtKarta` | 348 | 181 | suma kartou |
| `cntOK` | **388** | 127 | `Width=220, Height=43`, obsahuje `cmdOK` |
| `txtPosStav` *(nový)* | **360** | **127** | **Width=220, Height=23** |

**Nič nepridávate do VFP IDE.** `ECR3_SetIndicator()` zistí `PEMSTATUS(toForm,
"txtPosStav", 5)` a pri prvom volaní pole **sám vytvorí** cez
`toForm.AddObject("txtPosStav", "TextBox")` s týmito vlastnosťami
(overené v reálnom VFP9, §10):

```
Enabled       = .F.          && len na zobrazenie, neberie focus
BorderStyle   = 1            && Fixed Single -> vyzerá ako pole
Alignment     = 2            && na stred
FontSize      = 10
Visible       = .F.          && kym nie je platba potrebna
```

Umiestnenie je **adaptívne podľa šírky formulára** (`toForm.Width >= 400`):

| Formulár | Rozmery | `Top` | `Left` | `Width` | Kontext |
|---|---|---|---|---|---|
| `frmPlatba` | 475 × 435 | 360 | 127 | 220 | `PLATBA` |
| `frmStorno` (caption *„Platba storna"*, `myforms.vca:13498`) | 243 × 400 | 318 | 9 | 223 | `VRATENIE` |

> Prečo **TextBox** a nie Label: disabled TextBox má `BorderStyle`, zarovnanie aj
> `Disabled*Color`, takže „pole" je vizuálne jednoznačné. `Enabled=.F.` je
> dôležité – indikátor nesmie odobrať focus z `cmdOK` počas platby.
> `frmStorno` má rovnaké pole (vytvorené tým istým helperom), len s textami
> pre vrátenie – pozri §2 poznámku pod tabuľkou.

## 4. Ako zachytiť „potvrdenie zaslania čiastky" (stav 1)

ECR3 nemá samostatný ACK pre „prijaté". Najbližšia hranica je **úspešný
`send()`** v `ECR3_Exchange()` (`progs\plib.prg`). Je tam už doplnený ľahký
**progress hook** – funkcia `ECR3_OnProgress(tcKod)` v tom istom `plib.prg`,
ktorú `ECR3_Exchange()` volá hneď po úspešnom `send()`
(žiadne `TYPE()` ani kontrola existencie nie je potrebná – funkcia je vždy
prítomná v procedure library):

```foxpro
*~ do ECR3_Exchange() za kontrolu lnSent
ECR3_OnProgress("POS_ODOSLANE")
```

a v tom istom súbore:

```foxpro
FUNCTION ECR3_OnProgress
LPARAMETERS tcKod
*~ Predvolene no-op; frmPlatba / frmStorno si nastavia goE3Form (pozri §5).
IF VARTYPE(goE3Form) = "O"
    ECR3_SetIndicator(goE3Form, tcKod)
ENDIF
RETURN .T.
ENDFUNC
```

> Alternatíva bez hooku: nastaviť zelenú hneď po `ECR3_Pay()` v `Do()`.
> Nevýhoda: počas blokujúceho `recv()` VFP okno neprekreslí, takže by sa
> šedá → zelená → výsledok zliali do jedného kroku. Hook po `send()` + vynútené
> prekreslenie (§5) dá obsluhe reálny „posun" ešte počas čakania.

## 5. Helper (hotový, v `progs\plib.prg`)

```foxpro
ECR3_SetIndicator(toForm, tcStav, tcKontext)   && tretí parameter voliteľný
ECR3_Repaint(toForm)                            && Refresh() + INKEY(0.05)
ECR3_OnProgress(tcKod)                          && volá sa z ECR3_Exchange()
ECR3_SetOkEnabled(lEnabled)                     && cntOK.Enabled na goE3Form (7.12.2026)
```

* `tcStav` – kód z tabuľky v §2 (`POS_PLATBA`, `POS_ODOSLANE`, … alebo `SKRYT`).
* `tcKontext` – `PLATBA` (predvolené) alebo `VRATENIE`; mení len texty na
  „vrátenie" (pozri §2).
* Ak `PEMSTATUS(toForm, "txtPosStav", 5)` je `.F.`, helper pole **sám vytvorí**
  cez `toForm.AddObject("txtPosStav", "TextBox")` a nastaví
  `Enabled=.F., BorderStyle=1, Alignment=2, FontSize=10, Visible=.F.` spolu s
  adaptívnym umiestnením podľa `toForm.Width` (§3). Preto sa do `.vcx`
  nepridáva nič.
* Všetky príkazy sú na samostatných riadkoch – vo VFP nie je `;` oddeľovačom,
  ale pokračovaním riadku (pôvodný návrh mal v tomto chybu, už opravené).

`goE3Form` a `gcE3Kontext` sú `PUBLIC` z `ECR3_Init()` v `plib.prg`; v `Do()`
sa iba nastavia na `Thisform` / `PLATBA` resp. `VRATENIE` a po platbe sa
`goE3Form` vynuluje. Je to jediná väzba medzi protokolovou vrstvou a UI;
samotná `ECR3_SetIndicator()` je čistá a testovateľná bez terminálu.

## 6. Zapojenie do `frmPlatba.Do()` (Patch A – rozšírenie existujúceho)

V `libs\myforms.vcx` → `frmPlatba.Do()` (`myforms.vca:7628`), tesne **pred**
`IF oApp.lFMEnabled`. Finálne znenie **Patch A** je v `Other\ECR3-POS.md` §5
(tam je aj celý pôvodný blok s `MESSAGEBOX` a `RETURN .F.`). Postupnosť volaní:

```foxpro
ECR3_ClearPendingVoid()
ECR3_SetIndicator(Thisform, "SKRYT")
IF ECR3_Enabled() AND This.chkKarta.Value = 1 AND This.txtKarta.Value > 0
    goE3Form = Thisform
    gcE3Kontext = "PLATBA"
    ECR3_SetIndicator(Thisform, "POS_PLATBA", "PLATBA")   && šedá, nevýrazná
    ECR3_Repaint(Thisform)                               && !! inak sa neprekreslí
    Thisform.cntok.Enabled = .F.                 && OK deaktivovane hned po kliku
    *~ ... ECR3_Pay() - po uspesnom send() hook prepise na zelenu ...
    *~ zamietnutie -> POS_ZAMIETNUTE (zlta), chyba -> POS_CHYBA (cervena)
    *~ NEUSPECH    -> Thisform.cntok.Enabled = .T. && pred RETURN .F., mozno opakovat
    *~ USPECH      -> POS_ZAPLATENE (zelena + novy text), OK zostava .F.
    *~                 a Do() pokracuje povodnou tlacou bloceku (TlacBlok/zapisblocek)
    ECR3_Repaint(Thisform)
    goE3Form = .NULL.
ENDIF
```

**Poradie farieb je kľúčové:**
`POS_PLATBA` (šedá) → hook `POS_ODOSLANE` (zelená, po `send()`) →
`POS_ZAPLATENE` (zelená + nový text). Pri zamietnutí/chybe sa zelená prepíše na
žltú/červenú, aby bol konečný stav vždy jednoznačný.

`goE3Form`/`gcE3Kontext` už **nemusíte deklarovať** – sú `PUBLIC` z
`ECR3_Init()` v `plib.prg`. Do `main.prg` ani do `Do()` sa `PUBLIC` nevkladá.

### Úprava `ECR3_Exchange()` v `plib.prg`

```foxpro
lnSent = send(gnE3Sock, @lcFrame, LEN(lcFrame), 0)
IF lnSent != LEN(lcFrame)
    ...
ENDIF
ECR3_OnProgress("POS_ODOSLANE")      && <<< NOVE
lcHead = ECR3_RecvN(4)
```

## 7. Čistenie / okrajové stavy

| Situácia | Správanie |
|---|---|
| POS nie je potrebný (`Enabled=0`, hotovosť, `txtKarta=0`) | pole zostáva `Visible=.F.`; nič sa nezobrazí |
| `frmPlatba.Init()` | `ECR3_SetIndicator(This, "SKRYT")` |
| `This.Release()` / `oApp.frmMain.NovyBlok()` | `ECR3_SetIndicator(Thisform, "SKRYT")`; `goE3Form = .NULL.` |
| Chyba fiskálnej tlače po schválenej platbe | indikátor zostáva **zelený `POS zaplatené`** a `ECR3_OfferVoidOnPrintFailure()` rieši `void`; pri úspešnom storne prepíšeme na `POS_ZAMIETNUTE`/informáciu o storne podľa odsúhlasenia |
| `frmStorno` (`refund`, Patch C) | rovnaké volania s `Thisform`, ale s kontextom `VRATENIE`: `POS vrátenie` → `POS vrátené` / `Zamietnuté POS vrátenie` / `Chyba POS vrátenia` (rozhodnuté, pozri §8) |
| Viacero rýchlych kliknutí na OK | `cntOK.Enabled = .F.` je v Patch A **pred** `ECR3_Pay()` (riedi sa už pri kliku); po zamietnutí/chybe sa pred `RETURN .F.` znovu nastaví `.T.`, po úspechu zostáva `.F.` a kód pokračuje do pôvodnej tlače bločku (`:7632` a ďalej) |
| Dlhšie čakanie | zelená + `POS platba` je statická; voliteľne doplniť `WAIT ... WINDOW NOWAIT` s počítadlom sekúnd, alebo `ECR3_Status()` po 60 s (už v dokumentácii §7) |

## 8. Rozhodnutia (pôvodné otázky)

1. **Indikátor aj vo `frmStorno`** – áno, s vlastným kontextom `VRATENIE`
   a textami `POS vrátenie` / `POS vrátené` / `Zamietnuté POS vrátenie` /
   `Chyba POS vrátenia` (Patch C v `ECR3-POS.md` §5).
2. **Po úspechu pole zostáva viditeľné** do konca `Do()` (bez časovača) – obsluha
   vidí výsledok aj po `MESSAGEBOX`e; po schválení ešte prebieha fiskálna tlač
   a SQL zápis, čiže prirodzene zostane viditeľné ~1–3 s.
3. **Zelená aj pri `PartiallyApproved` / `PurchaseOnlyApproved`** – áno,
   `ECR3_IsApproved()` ich už zahŕňa; sumu indikátor neduplikuje (tlačí ju
   `PrintOn=both`/`receipt` na bločku).
4. **Farba = pozadie (tint) + tmavý text** – podľa tabuľky v §2; v kóde stačí
   vymeniť `lnBack`/`lnFore`.
5. **Zaradenie do commitu 7.1.0.0** – áno, spolu s ostatnými POS zmenami;
   tento dokument je súčasťou stage-u. (`main.prg` sa nemení.)

## 9. Zhrnutie zmien

| Súbor | Zmena |
|---|---|
| `libs\myforms.vcx` (+ `.vct/.vca` cez IDE) | **žiadny nový control** – pole `txtPosStav` sa vytvorí za behu; iba úprava `Do()` (Patch A / C) |
| `progs\plib.prg` | +`ECR3_SetIndicator()`, +`ECR3_Repaint()`, +`ECR3_OnProgress()`, 1 riadok v `ECR3_Exchange()` |
| `progs\main.prg` | **bez zmeny** (`PUBLIC goE3Form`/`gcE3Kontext` sú v `ECR3_Init()`) |
| `Other\ECR3-POS.md` | finálne Patch A / Patch C + API helperov |

**Bez zásahu do DB, bez novej DLL/OCX, bez zmeny protokolu ECR3.** Všetko sú
lokálne UI farby/texty; pri `Enabled=0` je indikátor neviditeľný a správanie
aplikácie zostáva pôvodné.

## 10. Konštrukty overené v reálnom VFP9 (6.12.2026)

Aby implementácia nestála na neoverených predpokladoch, odskúšané headless VFP9
(`09.00.0000.7423`):

| Konštrukt | Výsledok |
|---|---|
| `PEMSTATUS(lo, "txtPosStav", 5)` | `.T.` pre existujúci, `.F.` pre neexistujúci prvok ✅ |
| `= INKEY(0.05)` | vráti `0` po ~0,07 s a spracuje správy Windows ✅ |
| `RGB(198,239,206)` / `RGB(255,235,156)` / `RGB(255,199,206)` | platné farebné čísla ✅ |
| `PEMSTATUS(CREATEOBJECT("TextBox"), "DisabledBackColor", 5)` | `.T.` ✅ |
| `... "DisabledForeColor"`, `"BorderStyle"`, `"Alignment"` | `.T.` ✅ |

T. j. kontrola existencie poľa, vynútené prekreslenie aj farby disabled
TextBoxu sú v tejto verzii VFP k dispozícii; nie je potrebná žiadna externá
knižnica. Samotný `ECR3_SetIndicator()` je testovateľný aj bez terminálu
(stačí odkaz na ľubovoľný formulár s `txtPosStav`).
