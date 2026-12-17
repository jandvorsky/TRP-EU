# ECR3 – komunikácia s POS terminálom (SONET / Payten)

Integrácia platobného terminálu do pokladnice TRP-EU podľa dokumentácie
`ECR3 Integration Documentation` / `TCP-IP Communication` (portál paytencz,
téma `9b367186-...`).

> **Pozor:** ide o protokol **ECR3**, nie starší ECR2 (STX/ETX/LRC).
> ECR3 je **JSON cez TCP/IP** – líši sa portom, rámcovaním aj dátami.

## 1. Protokol v skratke

| Vlastnosť | Hodnota |
|---|---|
| Transport | **TCP/IP** – pokladnica = klient, SONET Payment Application = server |
| Predvolený port | **1823** |
| Rámec | `<4-bajtová dĺžka (big-endian Integer)><UTF-8 JSON>` |
| Verzia protokolu | `"02"` (`header.version`) |
| JSON štruktúra | `{"header":{...},"request":{...}}` → `{"header":{...},"response":{...}}` |
| Povinné v `header` | `requestID` (unikátny), `version` |
| Voliteľné v `header` | `length`, `hash` (SHA-512, generuje Payment Application) |
| Objekty v `request` | `financial` (transakcia) **alebo** `status` (dotaz na stav) |
| Kódovanie | UTF-8 |

**Handshake neexistuje** – nie je ENQ/ACK/NAK ani LRC. Pošle sa dĺžka + JSON,
čaká sa na dĺžku + JSON odpovede. Odpovede môžu prísť v inom poradí – párovanie
podľa `header.requestID`.

### Podporované transakcie (`request.financial.transaction`)

| Hodnota | Význam |
|---|---|
| `sale` | platba kartou |
| `void` | **storno poslednej** transakcie (len posledná v dávke, bez PINu, plná suma, **rovnaký `ecr`**) |
| `refund` | **vrátenie tovaru** (nová transakcia, karta + heslo obsluhy, ľubovoľná suma) |
| `settlement` | uzávierka dávky |
| `reprint` | opätovná tlač účtenky |
| `preauthorization`, `void`+preauth, `preauth-completion` | predautorizácia (zatiaľ neimplementované) |

### Kľúčové polia

**Požiadavka (`request.financial`)**

```
amounts.base        Number   suma, 2 des. miesta
amounts.currencyCode String  ISO 4217 (EUR / CZK / USD)
id.ecr              String  1–8 číslic, UNIKÁTNE v rámci dávky (do settlementu).
                            Odporúča sa inkrementovať. Pri void VOID preauth
                            a preauth-completion MUSÍ byť rovnaké ako originál.
options.language    String  "sk" / "cs" / "en" (voliteľné)
options.print       Boolean true = terminál tlačí účtenku
transaction         String  pozri tabuľku vyššie
additionalData      Object  voliteľné, referenčné čísla R1/R2 (zatiaľ nepoužité)
```

**Odpoveď (`response.financial`)**

```
result.code                  "Approved" | "PartiallyApproved" | "PurchaseOnlyApproved"
                             "Failed" | "Cancelled" | "TryAgain" | "TransactionNotFound"
                             "FormatError" | "LogonRequired" | "SettlementRequired"
                             "TransNotAllowed" | "InvalidEntry" | "InvalidCard"
                             "UnsupportedCard"
result.message / messageEnglish / terminalResponse / hostResponse
amounts.base / total / currencyCode
dateTime                     yyMMddHHmmss
id.authorization             autorizačný kód
id.card.pan                  maskovaný PAN
id.card.name / cardInterface
id.terminal / merchant / batch / invoice / ecr / reference / sequenceNumber
texts.header[] / texts.footer[]   riadky účtenky
transaction
```

**Status info**: `{"request":{"status":{}}}` →
`response.status.code` = `idle` | `busy` | `processed` | `notAllowed` |
`notSupported` | `formatError` a `response.config.*` (verzia app, profileId,
sériové číslo, acquirerData).

### Povinné správanie podľa dokumentácie

* **Jedno TCP spojenie na transakciu**; viacero požiadaviek (napr. Status info)
  môže ísť v ňom, ale nie paralelne viac transakcií → odpoveď `busy`.
* Ak do **60 s** nepríde výsledok: volať `Status info` **3× v 30 s intervaloch**,
  potom fyzicky skontrolovať terminál alebo zrušiť transakciu.
* Payment Application **nemá automatické storno** pri strate odpovede →
  pokladnica **musí implementovať `void`**, inak hrozí duplicitná platba.
* `id.ecr` sa nesmie v rámci dávky opakovať (duplicitný → transakcia odmietnutá).
* Ak pokladnica tlačí vlastnú účtenku, musí obsahovať povinné údaje z odpovede
  (podrobnosti v dokumentácii SONET-u).

## 2. Čo som pridal do projektu

| Súbor | Zmena |
|---|---|
| `progs\plib.prg` | **pridané** funkcie `ECR3_*` na koniec (~49 KB, vrátane indikátora priebehu). Sú globálne vďaka existujúcemu `SET PROCEDURE TO PLIB.PRG` – **bez zásahu do binárnych `.vcx`**. |
| `progs\plib.prg.BAK` | záloha pôvodného `plib.prg` |
| `trp-eu.ini` | **pridaná** sekcia `[ECR3]` |
| `trp-eu.ini.BAK` | záloha pôvodného INI |
| `Other\ECR3-POS.md` | tento dokument |
| `Other\POS-indikacia-NAVRH.md` | realizácia indikácie priebehu v `frmPlatba`/`frmStorno` (farby, stavy, overenie) |
| `Other\ECR3_sim.ps1` | lokálny TCP simulátor terminálu (na testovanie bez hardvéru) |
| `progs\ECR3_test.prg` | testovací program pre VFP9 IDE |

Modul je **čisté VFP9** – používa len `DECLARE` do `ws2_32.dll` / `kernel32.dll`
(Win32 API), žiadnu novú DLL, žiadne OCX, žiadnu licenciu `mscomm32.ocx`,
žiadny .NET, žiadny JSON parser z tretej strany (má vlastný, ~120 riadkov).

## 3. Konfigurácia – `[ECR3]` v `trp-eu.ini`

```ini
[ECR3]
; IP adresa platobneho terminalu - PRED NASADENIM zmente na realnu
Host=127.0.0.1
; predvoleny port SONET Payment Application
Port=1823
; verzia protokolu - NEMENTE bez dohody so SONET-om
Version=02
; ISO 4217; ina mena vyzaduje konfiguraciu terminalu
Currency=EUR
Language=sk
; POVOLENIE POUZITIA POS: 1 = terminal sa pouziva,
; 0 = VYPNUTE - pokladnica bezi v povodnom rucnom rezime (chkKarta + txtKarta),
;     ziaden socket sa neotvara, ECR3_Pay/Refund/Void/Status/Settlement sa preskocia
Enabled=0
; KDE sa POVINNE tlaci POS potvrdenie (nikdy nie "nikde"):
;   terminal = len platobny terminal, options.print=true, blocek ostava cisty
;   receipt  = len fiškalný bloček eKasa, options.print=false,
;             ECR3_TakeReceiptText() sa prida do lcFooter
;   both     = OBE zariadenia; BEZPECny default - plati aj ked klic chyba,
;             je prazdny alebo ma neznamu hodnotu
PrintOn=both
; timeout cakania na odpoved (sekundy)
TimeoutSec=60
; 1 = zapisovat aj uspesne volania do trp-eu.log
Debug=1
; interne: posledne id.ecr (inkrementuje sa automaticky)
LastEcr=0
```

> **Tlač POS potvrdenia je POVINNÁ**, preto existuje **jediný** prepínač
> `PrintOn` = **kde** sa tlačí. Nikdy nie je možné „nikde"; pôvodné dva
> booleany `Print` a `PrintOnReceipt` boli zrušené ako nadbytočné.
>
> **`both` je bezpečný default** – platí aj vtedy, keď kľúč `PrintOn` chýba,
> je prázdny alebo má neznámu hodnotu („nie je definované zariadenie pre
> tlač"). Vtedy sa tlačí na **obe** zariadenia, aby sa potvrdenie určite
> nestratilo. Neznáma hodnota sa ticho nahradí `both`.
>
> Predvolene je **POS vypnutý** (`Enabled=0`), lebo `Host` zatiaľ smeruje na
> lokálny simulátor – zapnutie bez reálnej IP by platby zablokovalo. Až po
> nastavení `Host` a otestovaní dajte `Enabled=1`; `PrintOn` potom určuje
> miesto tlače.

| `PrintOn` | `options.print` v ECR3 | Čo sa stane |
|---|---|---|
| **`both`** (predvolené, fallback) | `true` | **obe zariadenia**: terminál vytlačí svoju účtenku **a** `ECR3_BuildReceiptText()` pripraví potvrdenie, ktoré **Patch B** vloží do `lcFooter` fiškálneho bločku |
| `receipt` | `false` | len fiškálny bloček; terminál netlačí, `ECR3_TakeReceiptText()` vráti potvrdenie |
| `terminal` | `true` | len terminál; `ECR3_PrintOnReceipt()` = `.F.`, `ECR3_TakeReceiptText()` vráti `""`, `lcFooter` zostáva čistý |

> **Pozor na komentáre v INI:** `GetPrivateProfileString()` berie `;` ako
> komentár **len na začiatku riadku** – nikdy nedávajte `;` za hodnotu, inak
> sa stane súčasťou hodnoty.

Číta sa cez existujúci `GetPrivStr()` z `main.prg`, zapisuje cez `WritePrivStr()`.
Chýbajúce kľúče → bezpečné predvolené hodnoty (bez `MESSAGEBOX`).
Konfigurácia sa načíta **automaticky pri prvom volaní** ktorejkoľvek `ECR3_*()`
funkcie – nie je potrebný žiadny zásah do `main.prg` ani `main.vcx`.

## 4. API (všetko globálne cez `SET PROCEDURE TO PLIB.PRG`)

| Funkcia | Popis |
|---|---|
| `ECR3_Init([cHost[, nPort]])` | načítanie konfigurácie. **Volá sa automaticky** pri prvom použití, nie je nutné ju volať pri štarte. |
| `ECR3_Pay(nSuma[, cEcr])` | `sale`. Vráti `.T.` = odpoveď prišla (nie = schválené!). |
| `ECR3_Refund(nSuma[, cEcr])` | `refund` – vrátenie tovaru. |
| `ECR3_Void([cEcr])` | `void` – storno poslednej platby. Bez parametra použije posledný `ecr`. |
| `ECR3_Status()` | `status` – dotaz na stav terminálu. |
| `ECR3_Settlement()` | `settlement` – uzávierka. |
| `ECR3_IsApproved()` | `.T.` pre `Approved` / `PartiallyApproved` / `PurchaseOnlyApproved`. |
| `ECR3_HasResponse()` | `.T.` ak prišla nejaká odpoveď (rozlíši „zamietnuté" od „bez spojenia"). |
| `ECR3_ResultCode()` | `result.code` |
| `ECR3_Message()` | `result.message` |
| `ECR3_AuthCode()` | autorizačný kód |
| `ECR3_Pan()` | maskovaný PAN |
| `ECR3_Terminal()` | ID terminálu |
| `ECR3_Invoice()` | číslo účtenky |
| `ECR3_Total()` | skutočne povolená suma (`amounts.total`) |
| `ECR3_StatusText()` | `response.status.code` (`idle`/`busy`/…) |
| `ECR3_JGet(cCesta)` | ľubovoľné JSON pole, napr. `ECR3_JGet("response.financial.id.batch")`, `ECR3_JGet("response.financial.texts.header[1]")` |
| `ECR3_Close()` | zatvorí socket (modul ho zatvára sám po každej transakcii) |
| `ECR3_Enabled()` | `.T.` ak `[ECR3] Enabled=1`. **Primárny gate pre formulár `Platba`** |
| `ECR3_PrintOn()` | vráti aktuálne miesto povinnej tlače: `"both"` / `"receipt"` / `"terminal"` |
| `ECR3_PrintOnReceipt()` | `.T.` pre `receipt` **aj** `both` (potvrdenie ide na fiškálny bloček) |
| `ECR3_PrintOnTerminal()` | `.T.` pre `terminal` **aj** `both` (tlačí aj terminál) |
| `ECR3_PrintOnBoth()` | `.T.` ak `PrintOn=both` – obe zariadenia, bezpečný default aj pri chýbajúcom kľúči |
| `ECR3_WasSkipped()` | `.T.` ak je POS vypnutý (transakcia sa preskočila, terminál sa nekontaktoval) |
| `ECR3_TakeReceiptText()` | vráti naformátované **potvrdenie o platbe** pre `lcFooter` a **vynuluje ho** – t. j. vytlačí sa presne raz, na najbližšom bločku, nie na storne ani na ďalšom doklade |
| `ECR3_BuildReceiptText()` | interné: zostaví text z odpovede (`result.code`, suma, PAN, typ karty, auth kód, terminál, doklad, batch, ecr, dátum + `texts.header[]`/`texts.footer[]` od terminálu) |

**Správanie pri `Enabled=0`:** `ECR3_Pay()` a ostatné API **neotvoria socket**,
vrátia `.T.` („pokračuj bez autorizácie"), `ECR3_WasSkipped()` = `.T.`,
`ECR3_IsApproved()` = `.T.`, `ECR3_HasResponse()` = `.F.`,
`ECR3_TakeReceiptText()` = `""`. Predaj teda prebehne pôvodným spôsobom
(čiarka `chkKarta`, suma v `txtKarta`, `goEKasa.AddPaymentToReceipt(..., FM_POS)`).

### API pre storno poslednej platby

| Funkcia | Popis |
|---|---|
| `ECR3_HasPendingVoid()` | `.T.` ak existuje schválená `sale`/`refund` (alebo neistý výsledok bez odpovede), ktorú možno stornovať |
| `ECR3_LastPaymentEcr()` | `id.ecr` tejto poslednej platby – presne ten sa pošle vo `void` |
| `ECR3_ClearPendingVoid()` | vynuluje príznak – volať na **začiatku** `frmPlatba.Do()` aj `frmStorno.Do()` |
| `ECR3_VoidLastPayment()` | vykoná `void` poslednej platby, vráti `.T.` len pri schválení; pri úspechu príznak zmaže, pri neúspechu ho ponechá na opakovanie |
| `ECR3_OfferVoidOnPrintFailure([lSilent])` | celá obsluha chyby tlače: otázka ÁNO/NIE → `void` → výsledkové okno + log; zahodí pripravené potvrdenie na bloček. `lSilent=.T.` vynechá dialógy |
| `ECR3_Do(cJson, cLabel[, cEcr])` | interné: po schválení `sale`/`refund` nastaví príznak a zapamätá `ecr`; po schválenom `void` ho zmaže; pri strate odpovede ho tiež nechá `.T.` (neistý výsledok) |

`ECR3_Status()` a `ECR3_Settlement()` príznak **nemenia**. Výsledok `void` je
tiež finančná transakcia, takže pri `PrintOn=receipt` alebo `both` pripraví
vlastné potvrdenie – Patch A2/C2 ho však hneď zahodí, aby sa neobjavilo na
ďalšom bločku. Iba pri `PrintOn=terminal` sa potvrdenie na bloček nikdy
nepripravuje.

### API pre indikáciu priebehu (6.12.2026)

| Funkcia | Popis |
|---|---|
| `ECR3_SetIndicator(toForm, cStav[, cKontext])` | nastaví text/farby poľa `txtPosStav` na formulári. Ak pole neexistuje, **vytvorí ho za behu** (`AddObject`) – do `.vcx` sa nič nepridáva. `cStav`: `POS_PLATBA`, `POS_ODOSLANE`, `POS_ZAPLATENE`, `POS_ZAMIETNUTE`, `POS_CHYBA`, `SKRYT`. `cKontext`: `PLATBA` (default) alebo `VRATENIE` (texty „vrátenie"). |
| `ECR3_Repaint(toForm)` | `toForm.Refresh()` + `INKEY(0.05)` – vynúti prekreslenie **pred** blokujúcim `recv()`, inak VFP zliali všetky stavy do jedného. |
| `ECR3_OnProgress(cKod)` | progress hook volaný z `ECR3_Exchange()` hneď po úspešnom `send()` s `POS_ODOSLANE`. Použije `goE3Form`/`gcE3Kontext`; ak nie sú nastavené, je to no-op. |
| `ECR3_SetOkEnabled(lEnabled)` | (7.12.2026) nastaví `cntOK.Enabled` na formulári v `goE3Form` – bez formulára je to no-op. `ECR3_Do()` ho volá s `.F.` pri štarte transakcie (`Enabled=1`) a s `.T.` pri zamietnutí/strate odpovede; pri úspechu tlačidlo zostáva `.F.` a `Do()` pokračuje v pôvodnej tlači bločku. Patch A/C to robia tiež priamo – ide o poistku, ak by sa do IDE dostala staršia verzia patchu. |
| `goE3Form`, `gcE3Kontext` | `PUBLIC` premenné z `ECR3_Init()`; `Do()` ich nastaví na `Thisform`/`PLATBA` resp. `VRATENIE` a po transakcii `goE3Form = .NULL.`. |

Validácia v reálnom VFP9 (`09.00.0000.7423`): produkčný `plib.prg` v CP1250
sa skompiloval cez `SET PROCEDURE TO`; odskúšaných bolo **12 kombinácií**
(5 stavov + `SKRYT` × `frmPlatba`/`frmStorno`), vrátane adaptívneho
umiestnenia (`frmPlatba` `Top=360/Left=127`, `frmStorno` `Top=318/Left=9`),
farieb a `OnProgress`. Poznámky: vo VFP **nie je `;` oddeľovač príkazov** a
`RETURN` vo vnútri `CATCH` je zakázané (`ErrorNo 2060`) – obe sú v module
opravené; diakritika je v súbore v CP1250 (nie UTF-8). Nový
`ECR3_SetOkEnabled()` bol overený na formulári s kontajnerom `cntOK`:
`.F.` → `.T.` a pri `goE3Form = .NULL.` je volanie bezpečné (no-op).
Podrobnosti v `Other\POS-indikacia-NAVRH.md`.

Všetky volania logujú do `trp-eu.log` (formát zhodný s `WriteLog()`),
vrátane odoslaného JSON a výsledku.

## 5. Naviazanie do formulára `Platba` (JEDINÁ zmena v UI)

Autorizácia musí prebehnúť **pred fiskálnou tlačou** aj pred SQL commitom.
V metóde **`frmPlatba.Do()`** (`libs\myforms.vcx`, SCCTEXT text
`libs\myforms.vca` okolo riadku **7628**) vložte tesne **pred**
`IF oApp.lFMEnabled` (riadok 7629):

```foxpro
*~ ECR3 - zaciatok noveho pokusu: zrus priznak, skry pole
ECR3_ClearPendingVoid()
ECR3_SetIndicator(Thisform, "SKRYT")
IF ECR3_Enabled() AND This.chkKarta.Value = 1 AND This.txtKarta.Value > 0
    *~ pole sa vytvori samo (AddObject) - netreba ho pridavat v IDE
    goE3Form = Thisform
    gcE3Kontext = "PLATBA"
    ECR3_SetIndicator(Thisform, "POS_PLATBA", "PLATBA")   && seda, nevýrazna
    ECR3_Repaint(Thisform)                               && inak VFP neprekresli
    Thisform.cntok.Enabled = .F.                         && zabrani dvojitemu OK

    IF !ECR3_Pay(This.txtKarta.Value) OR !ECR3_IsApproved()
        IF ECR3_HasResponse() AND !ECR3_IsApproved()
            ECR3_SetIndicator(Thisform, "POS_ZAMIETNUTE", "PLATBA")   && zlta
        ELSE
            ECR3_SetIndicator(Thisform, "POS_CHYBA", "PLATBA")        && cervena
        ENDIF
        ECR3_Repaint(Thisform)
        goE3Form = .NULL.
        IF ECR3_HasResponse()
            MESSAGEBOX("Platba kartou zamietnuta: " + ECR3_ResultCode() + " " + ECR3_Message(), ;
                MB_OK + MB_ICONSTOP, ERRORTITLE)
        ELSE
            MESSAGEBOX("Komunikacia s POS terminalom zlyhala. Skontrolujte stav terminalu " + ;
                "a pripadne vykonajte storno poslednej transakcie.", ;
                MB_OK + MB_ICONSTOP, ERRORTITLE)
        ENDIF
        *~ neuspesna platba -> OK znovu aktivne, obsluha moze opakovat pokus
        Thisform.cntok.Enabled = .T.
        RETURN .F.
    ENDIF
    ECR3_SetIndicator(Thisform, "POS_ZAPLATENE", "PLATBA")  && zelena + novy text
    ECR3_Repaint(Thisform)
    goE3Form = .NULL.
    WriteLog(1, "ECR3 platba schvalena auth=" + ECR3_AuthCode() + ;
        " PAN=" + ECR3_Pan() + " TID=" + ECR3_Terminal() + ;
        " invoice=" + ECR3_Invoice())
ENDIF
```

> **Ako to funguje:** `ECR3_SetIndicator` si `txtPosStav` **vytvorí sám za behu**
> (`PEMSTATUS` → `AddObject("TextBox")`) – vo VFP IDE teda **nepridávate žiadny
> nový control**. Postupnosť: šedá `POS platba` → po úspešnom `send()` zavolá
> `ECR3_Exchange()` hook `ECR3_OnProgress("POS_ODOSLANE")` = **zelená** (aj počas
> čakania na terminál) → schválenie = `POS zaplatené`. Zamietnutie = žltá,
> chyba = červená. Presné texty, farby a umiestnenie sú v `Other\POS-indikacia-NAVRH.md`.

> **Dôležité (legacy VFP):** `.vcx`/`.vct` sú binárne tabuľky, `.vca` je len
> ich SCCTEXT textový export pre VSS. Tento patch preto **aplikujte vo VFP9 IDE**
> v Class/Form designer-i do metódy `frmPlatba.Do()`, nie úpravou `.vca`.
> Následne projekt prekompilujte (`BUILD EXE` / recompile `trp-eu.pjx`) – zmena
> v `plib.prg` sa prejaví až po prekompilovaní. `goE3Form` / `gcE3Kontext`
> deklaruje ako `PUBLIC` už `ECR3_Init()` v `plib.prg` – v `main.prg` nič
> nepridávate.

**Prečo práve tam:** pôvodný tok je validácie (`:7571-7626`) →
`oApp.frmMain.TlacBlok(1)` (`:7634`, eKasa tlač) → `zapisblocek()`
(`:7670`, `INSERT INTO Blok_hlav` + COMMIT). Po zamietnutí platby nesmie
vzniknúť fiskálny doklad ani DB záznam, preto `RETURN .F.` ešte pred `:7629`.

### Stav tlačidla OK počas platby (doplnené 7.12.2026)

| Okamih | `Thisform.cntok.Enabled` | ďalší krok |
|---|---|---|
| Klik na OK – vstup do POS časti `Do()` | `.F.` (hneď pred `ECR3_Pay()`) | zabráni dvojitému kliku počas čakania na terminál |
| Čakanie na odpoveď terminálu | `.F.` | indikátor prechádza šedá → zelená (`ECR3_OnProgress`) |
| **Platba schválená** | zostáva `.F.` | `Do()` **pokračuje** pôvodným tokom: `IF oApp.lFMEnabled` → `TlacBlok(1)` → `zapisblocek()` (žiaden `RETURN` v POS vetve) |
| **Platba zamietnutá / bez odpovede** | `.T.` (priamo pred `RETURN .F.`) | zobrazí sa chyba a obsluha môže opakovať klik na OK |
| Chyba tlače **po** schválení | zostáva `.F.` | Patch A2 ponúkne `void`; OK sa **zámerne neaktivuje**, aby nedošlo k druhej platbe |

> Poznámka: pôvodný kód už v `IF oApp.lFMEnabled` (`myforms.vca:7632`) nastavuje
> `thisform.cntok.Enabled = .F.` pred `TlacBlok(1)`. Patch A ho len predsúva pred
> autorizáciu a pri neúspechu vracia späť na `.T.`; pri úspechu sa pôvodný kód
> vykoná bez zmeny.

### Patch A2 – pri chybe tlače ponúknuť storno poslednej platby

ECR3 **nemá automatické storno** – ak po úspešnej autorizácii zlyhá fiskálna
tlač, karta je zaťažená, ale doklad neexistuje. Vo vetve neúspešnej tlače vo
`frmPlatba.Do()` (`myforms.vca:7634-7638`) nahraďte `RETURN .F.` za:

```foxpro
IF !oApp.frmMain.TlacBlok(1)
    WriteLog(0,'Cannot make create blok')
    *~ ECR3 - ponukne ÁNO/NIE a pripadne vykona void poslednej platby
    = ECR3_OfferVoidOnPrintFailure()
    RETURN .F.
ENDIF
```

`ECR3_OfferVoidOnPrintFailure()` zobrazí otázku, pri **Áno** zavolá
`void` s `ecr` poslednej autorizovanej platby, zapíše výsledok do logu a
informuje obsluhu; pri **Nie** len zaloguje, že je nutná ručná kontrola
terminálu. Zároveň zahodí pripravené potvrdenie na bloček, aby sa nevytlačilo
na ďalšom doklade. Voliteľný parameter `.T.` vynechá dialógy (pre testy /
prípadné automatické storno): `ECR3_OfferVoidOnPrintFailure(.T.)`.

> „Posledná platba" je posledná **schválená `sale` alebo `refund`** v dávke
> (ECR3 umožňuje `void` oboch). Príznak je **len v pamäti** a `Patch A` ho
> pri každom novom pokuse o predaj vynuluje – preto sa pri chybe tlače
> hotovostného predaja neponúka storno nejakej starej platby. Po páde
> aplikácie medzi autorizáciou a tlačou je potrebné storno urobiť ručne
> (servisné `ECR3_Void()` / `ECR3_VoidLastPayment()` po reštarte nefunguje,
> lebo `ecr` sa neperzistuje).

### Patch B – potvrdenie o platbe na bločku fiškálnej tlačiarne

V metóde **`frmPokladna.TlacBlok()`** (`libs\myforms.vcx`, SCCTEXT
`libs\myforms.vca`) vložte tesne **pred**
`res = goEKasa.PrintReceipt(1, lcFooter)` (riadok **4579**). Patch sa aplikuje
**vždy** – vykoná sa pre **`PrintOn=both`** (predvolené) aj `PrintOn=receipt`;
iba pri `PrintOn=terminal` je `ECR3_PrintOnReceipt()` = `.F.`, takže sa
nevykoná a `lcFooter` zostane čistý:

```foxpro
*~ ECR3 - pridanie potvrdenia o platbe kartou na blocek eKasa
*~ len pre platbu (tnZnamPlatby = 1), nie pre storno; text sa vyda jednorazovo
IF ECR3_PrintOnReceipt() AND tnZnamPlatby = 1
    lcFooter = lcFooter + ECR3_TakeReceiptText()
ENDIF
```

`lcFooter` sa v `TlacBlok()` skladá z riadkov `CR + LF`
(`konstanty.h:102-104`) a odovzdáva sa ako 2. parameter `PrintReceipt`.
`ECR3_TakeReceiptText()` vráti pripravený blok (viď ukážku v §6) a hneď ho
vynuluje – preto sa potvrdenie **nevytlačí na storne ani na ďalšom bločku**.
Pri `PrintOn=receipt` aj `both` vráti potvrdenie; pri `PrintOn=terminal` (alebo
pri vypnutom POS) vráti prázdny reťazec, takže `lcFooter` zostáva bez zmeny
a potvrdenie vytlačí terminál. V režime `both` sa teda tlačí **na oboch**
zariadeniach – terminál cez `options.print=true` a bloček cez tento Patch.

> **Fiškálna zodpovednosť:** pri `PrintOn=receipt` alebo `both` tlačí
> účtenku aj pokladnica, a podľa dokumentácie SONET-u musí obsahovať povinné
> údaje z odpovede. `ECR3_BuildReceiptText()` dáva výsledok, sumu, maskovaný
> PAN, typ karty, autorizačný kód, ID terminálu, číslo dokladu, batch, `ecr`,
> dátum a `texts.header[]`/`texts.footer[]` od terminálu. **Presný rozsah
> povinných polí a zarovnanie (šírka pásky) treba odsúhlasiť so SONET-om pri
> certifikácii** – ide o fiškálny doklad, nie o informačný výpis.
>
> Poznámka k implementácii: `lcFooter` sa inicializuje ako
> `CR + LF + CHR(0)` (`:3816`) a existujúci kód už dnes pridáva ďalšie riadky
> **za** tento `CHR(0)`. Náš patch sa teda správa rovnako ako zvyšok
> `TlacBlok()`. Odporúčam raz overiť výsledný bloček na reálnej tlačiarni.

### Patch C – `refund` vo formulári `Storno` (`frmStorno`)

Formulár **`frmStorno`** (caption *„Platba storna"*, `libs\myforms.vcx`,
SCCTEXT `myforms.vca:13498`) má v `Init` (`:13603-13612`) `txtKarta` s čiastkou
vrátenia kartou a v `Do()` (`:13642`) volá `oApp.frmMain.TlacBlok(-1)`
(`:13654`), ktorý ju cez `goEKasa.AddPaymentToReceipt(-txtKarta, FM_POS)` zapíše
na storno bloček (`:4134`).

Vložte tesne **pred** `IF oApp.lFMEnabled` (`myforms.vca:13653`):

```foxpro
*~ ECR3 - zaciatok noveho storna: zrus priznak, skry pole
ECR3_ClearPendingVoid()
ECR3_SetIndicator(Thisform, "SKRYT", "VRATENIE")
IF ECR3_Enabled() AND This.txtKarta.Value > 0
    goE3Form = Thisform
    gcE3Kontext = "VRATENIE"
    ECR3_SetIndicator(Thisform, "POS_PLATBA", "VRATENIE")   && "POS vrátenie", seda
    ECR3_Repaint(Thisform)
    Thisform.cntok.Enabled = .F.

    IF !ECR3_Refund(This.txtKarta.Value) OR !ECR3_IsApproved()
        IF ECR3_HasResponse() AND !ECR3_IsApproved()
            ECR3_SetIndicator(Thisform, "POS_ZAMIETNUTE", "VRATENIE")  && zlta
        ELSE
            ECR3_SetIndicator(Thisform, "POS_CHYBA", "VRATENIE")       && cervena
        ENDIF
        ECR3_Repaint(Thisform)
        goE3Form = .NULL.
        IF ECR3_HasResponse()
            MESSAGEBOX("Vratenie kartou zamietnute: " + ECR3_ResultCode() + " " + ECR3_Message(), ;
                MB_OK + MB_ICONSTOP, ERRORTITLE)
        ELSE
            MESSAGEBOX("Komunikacia s POS terminalom zlyhala pri vrateni. " + ;
                "Skontrolujte stav terminalu.", MB_OK + MB_ICONSTOP, ERRORTITLE)
        ENDIF
        *~ neuspesne vratenie -> OK znovu aktivne, obsluha moze opakovat pokus
        Thisform.cntok.Enabled = .T.
        RETURN .F.
    ENDIF
    ECR3_SetIndicator(Thisform, "POS_ZAPLATENE", "VRATENIE")  && "POS vrátené", zelena
    ECR3_Repaint(Thisform)
    goE3Form = .NULL.
    WriteLog(1, "ECR3 refund schvaleny auth=" + ECR3_AuthCode() + ;
        " PAN=" + ECR3_Pan() + " TID=" + ECR3_Terminal())
ENDIF
```

Gate je `This.txtKarta.Value > 0` – to je presne čiastka, ktorú `TlacBlok(-1)`
posiela do eKasa ako `-txtKarta, FM_POS`. Ak je storno čisto hotovostné,
`txtKarta` je 0 a terminál sa nekontaktuje.

**Rovnaká indikácia ako vo `frmPlatba`** – líši sa len `tcKontext = "VRATENIE"`,
takže texty sú `POS vrátenie` → `POS vrátené` / `Zamietnuté POS vrátenie` /
`Chyba POS vrátenia`. Pole sa aj tu vytvorí samo za behu; `frmStorno` je užší
(243 × 400), preto sa `txtPosStav` adaptívne umiestni na `Top=318, Left=9`
(oproti `360/127` na `frmPlatba`). Hook `ECR3_OnProgress()` po `send()` zmení
šedú na zelenú aj tu. Ak by ste chceli na storne radšej **identické** texty
ako na platbe (`POS platba`/`POS zaplatené`), stačí vynechať tretí parameter
`ECR3_SetIndicator()` – predvolený kontext je `PLATBA`. Farby/adaptívne
umiestnenie zostanú.

> **Poznámka k Patch B:** `frmStorno` volá `TlacBlok(-1)`, kým Patch B je
> podmienený `tnZnamPlatby = 1` (len platba, nie storno). Potvrdenie na storno
> bločku sa teda **nevkladá**. Ak ho budete chcieť aj tam, rozšírte podmienku na
> `INLIST(tnZnamPlatby, 1, -1)`. Zatiaľ je takto zámerne – storno bloček rieši
> eKasa cez `AddPaymentToReceipt(-txtKarta, FM_POS)`; viď §7.

### Patch C2 – chyba tlače aj vo `frmStorno`

Rovnaký dôvod ako v Patch A2: po schválenom `refund` musí byť možné ho pri
zlyhaní tlače zrušiť (`void` umožňuje zrušiť aj schválený refund). Vo vetve
`:13654-13658`:

```foxpro
IF !oApp.frmMain.TlacBlok(-1)
    WriteLog(1,'frmstorno return false')
    *~ ECR3 - ponukne storno poslednej transakcie (refundu) na terminali
    = ECR3_OfferVoidOnPrintFailure()
    RETURN .F.
ENDIF
```

### Storno / vrátenie – prehľad

| Situácia | Volanie | Miesto |
|---|---|---|
| Vrátenie tovaru (karta, heslo obsluhy, ľubovoľná suma) | `ECR3_Refund(nSuma)` | **Patch C** – `frmStorno.Do()` |
| Zrušenie bezprostredne poslednej `sale`/`refund` (bez karty, plná suma, rovnaký `ecr`) | `ECR3_Void()` / `ECR3_VoidLastPayment()` | **Patch A2 / C2** – chyba tlače |
| Strata odpovede / neistý výsledok | `ECR3_Status()` (3× po 30 s) → `ECR3_VoidLastPayment()` | servisný zásah, pozri §7 |

Všetko vždy **pred** fiskálnou tlačou a pred SQL `BEGIN TRANSACTION` /
`INSERT INTO Blok_hlav`, aby nevznikol doklad bez platby ani platba bez dokladu.

## 6. Testovanie

**Oficiálne:** SONET odporúča **PaySim** (Android app, simuluje schválené,
zamietnuté, zrušené, oneskorené aj „bez odpovede", podporuje TCP/IP).
Finálna certifikácia musí prebehnúť na reálnom termináli so SONET-om.

**Lokálne (bez Androidu):**

```powershell
# 1) spustite simulátor (druhé okno, nechajte bežať)
powershell -ExecutionPolicy Bypass -NoProfile -File Other\ECR3_sim.ps1 -Port 1823

# 2) vo VFP9 (Command window, pracovný adresár = koreň projektu)
DO progs\ECR3_test.prg
```

`ECR3_sim.ps1` odpovedá podľa ECR3: suma **666.00** → `Failed`, ostatné →
`Approved`; podporuje `sale`, `void`, `refund`, `status`, `settlement`.

### Overené v reálnom VFP9 (29.11.2026)

| Test | Výsledok |
|---|---|
| 4-bajtové rámovanie (`Len4(200)` → `0,0,0,200`, `Len4(123456)`) | ✅ |
| JSON požiadavky `sale`/`refund`/`void`/`status`/`settlement` | ✅ sedia s dokumentáciou |
| Vlastný JSON parser na ukážke z dokumentácie (16 polí, polia, `result.code`, auth, PAN) | ✅ |
| `Pay(9.15)` cez TCP | `Approved`, auth `133989`, PAN, TID, total `9.15`, receipt riadky ✅ |
| `Pay(666.00)` cez TCP | `Failed` ✅ |
| `Void('1001')` cez TCP | `Approved`, `tx=void`, **`ecr=1001`** (rovnaký ako originál) ✅ |
| `Refund(158.20)` cez TCP | `Approved`, `tx=refund` ✅ |
| `Status()` cez TCP | `idle`, `applicationVersion=5.0.12` ✅ |
| `Settlement()` cez TCP | `tx=settlement` ✅ |
| `PrintOn=both` (default) → `print:true`, `Receipt()`, `Terminal()`, `Both()` | `ANO` / `ANO` / `ANO` / `ANO` ✅ |
| `PrintOn=both` → `Pay(12.34)` → `ECR3_TakeReceiptText()` | 237 B potvrdenie + terminál tlačí ✅ |
| `PrintOn=terminal` → `print:true`, `Receipt()` = `NIE`, `Take()` = `0 B` | `ANO` / `NIE` / `0 B` (bloček bez zmeny) ✅ |
| `PrintOn=receipt` → `print:false`, `Terminal()` = `NIE` | `ANO` / `NIE` ✅ |
| `PrintOn=neznamy` → `ECR3_Init()` → `ECR3_PrintOn()` | **`both`** (bezpečný fallback) ✅ |
| 2. volanie `ECR3_TakeReceiptText()` | `0 B` – jednorazové, už sa neopakuje ✅ |
| `Enabled=0` → `ECR3_Pay(1.00)` | `skipped=ANO`, `IsApproved=ANO`, `HasResponse=NIE`, potvrdenie `0 B` a **simulátor nedostal žiadny request** (žiadny socket) ✅ |
| `ECR3_ClearPendingVoid()` | `HasPendingVoid=NIE` ✅ |
| `ECR3_Pay(25.00)` | `HasPendingVoid=ANO`, zapamätaný `ecr=4` ✅ |
| `ECR3_Status()` po platbe | príznak **zostáva `ANO`** (status ho nesmie zmazať) ✅ |
| `ECR3_OfferVoidOnPrintFailure(.T.)` | `ANO`, `HasPendingVoid=NIE`, terminál dostal `void` s **`ecr=4`** (presne pôvodná platba) ✅ |
| `ECR3_Refund(5.00)` | `HasPendingVoid=ANO` – refund je tiež stornovateľný ✅ |
| `ECR3_VoidLastPayment()` | `ANO`, `HasPendingVoid=NIE`, terminál dostal `void` s `ecr=5` ✅ |

Simulátor potvrdil postupnosť requestov `[8] sale ecr=4` → `[10] void ecr=4`
→ `[11] refund ecr=5` → `[12] void ecr=5`.

Ukážka vygenerovaného potvrdenia (riadky sú `CR+LF`):

```
--- PLATBA KARTOU ---
Vysledok: Approved
Suma: 12.34 EUR
Karta: ************9606
Typ: VISA
Autorizacia: 133989
Terminal: 55555573
Doklad: 790700
Batch: 000010
ECR: 1
Datum: 241112134347
SONET test profile
Line 2
Thank you
```

## 7. Známe obmedzenia / odporúčania

* **Zatiaľ bez zmeny DB schémy.** Výsledok sa ukladá len do `trp-eu.log` a je
  dostupný cez `ECR3_*()` gettery. Ak chcete ukladať auth kód / PAN / invoice
  do `Blok_hlav`, treba DDL (napr. `ALTER TABLE Blok_hlav ADD ECR3_AuthCode
  varchar(8), ECR3_Pan varchar(19), ECR3_Terminal varchar(24),
  ECR3_Invoice varchar(6), ECR3_Result varchar(32)`) – **nespúšťal som ho**.
* **UTF-8 diakritika** v `result.message` / `texts.*`: VFP pracuje v CP1250,
  takže slovenské znaky v texte odpovede môžu byť zobrazené skreslene. Kódy,
  sumy, PAN, ID a kľúče sú ASCII – rozhodovacia logika je tým ovplyvnená nie je.
  Ak budete texty tlačiť, doplňte konverziu UTF-8 → CP1250 (Win32
  `MultiByteToWideChar` + `WideCharToMultiByte`).
* **Príznak „posledná platba na storno" je len v pamäti.** Ak aplikácia spadne
  medzi autorizáciou a fiskálnou tlačou, po reštarte sa `ecr` neobnoví a storno
  treba urobiť ručne na termináli alebo cez servisné `ECR3_Void(cEcr)`.
  Do produkcie je možné `PendingVoid`/`LastPaymentEcr` perzistovať do `[ECR3]`
  cez `WritePrivStr()` – zatiaľ nie je implementované, aby sa zabránilo ponuke
  storna starej platby pri nesúvisiacom budúcom predaji.
* **Status-info retry (3× po 30 s)** zatiaľ nie je automaticky v `ECR3_Do()`;
  `TimeoutSec=60` + chyba sa vráti ako `.F.` s `ECR3_HasResponse() = .F.`.
  Do produkcie doplňte volanie `ECR3_Status()` podľa kapitoly 1.
* `header.hash` / `header.length` sú voliteľné – modul ich neposiela (dokumentácia
  ich nevyžaduje).
* Neuvažuje sa s `additionalData` (variabilný/špecifický symbol), `preauthorization`,
  `reprint`, DCC, meal cards, cashback, tip – tie sú v dokumentácii, ale neboli
  v rozsahu tejto úlohy.
* **Tlač POS potvrdenia je povinná** – konfigurácia má preto len **jeden**
  prepínač `PrintOn` (miesto tlače), nie dva booleany. Nie je možné nastaviť
  „netlačiť nikde". **`PrintOn=both` je bezpečný default** (aj pri chýbajúcom /
  prázdnom / neznámom kľúči), kedy sa tlačí na terminál **aj** na fiškálny
  bloček, aby sa potvrdenie určite nestratilo – zákazník však dostane dva
  doklady. Fiškálny bloček nesie povinné údaje z odpovede pri `receipt` aj
  `both` (viď Patch B); pri `terminal` túto povinnosť plní iba terminál.
* Projekt je od 29.11.2026 **git repozitár** (`.git` v koreni, baseline commit
  `a4db1cd` = verzia 7.0.9.10 pred POS). `.BAK` súbory sú preto už len lokálne
  poistné kópie a git ich ignoruje; história zdrojov je v gite. Legacy
  `mssccprj.scc` (Visual SourceSafe) je tiež ignorovaný.
