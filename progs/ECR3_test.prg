* =====================================================================
* ECR3_test.prg - rychly test komunikacie s POS terminalom (ECR3)
*
* Predpoklady:
*   1) bezi simulátor: powershell -ExecutionPolicy Bypass -NoProfile -File Other\ECR3_sim.ps1
*      (alebo je dostupny realny terminal / PaySim)
*   2) projekt je prekompilovany (plib.prg obsahuje funkcie ECR3_*)
*
* POZNAMKA: test VZDY hovori s lokalnym simulatorom 127.0.0.1:1823 a docasne
* zapne Enabled a prejde vsetky tri rezimy PrintOn (both/receipt/terminal)
* iba v pamati - nemeni trp-eu.ini. Produkcne nastavenie v INI sa tym nemeni.
*
* Spustenie vo VFP9 (Command window, pracovny adresar = koren projektu):
*   DO progs\ECR3_test.prg
*
* Vypis ide na _SCREEN a do ECR3_test.txt a trp-eu.log. Nie je sucast
* projektu (.pjx) - je to samostatna pomocka, mozno ju kedykolvek zmazat.
* =====================================================================
SET TALK OFF
SET PROCEDURE TO PLIB.PRG ADDITIVE

LOCAL lcOut, llOk, lcRc1, lcRc2
lcOut = "=== ECR3 test ===" + CHR(13) + CHR(10)

ECR3_Init("127.0.0.1", 1823)
glE3Enabled = .T.
lcOut = lcOut + "Config: " + gcE3Host + ":" + TRANSFORM(gnE3Port) ;
    + " ver=" + gcE3Version + " mena=" + gcE3Currency + " lang=" + gcE3Language + CHR(13) + CHR(10)
lcOut = lcOut + "Enabled()=" + IIF(ECR3_Enabled(),"ANO","NIE") ;
    + " PrintOn()=" + ECR3_PrintOn() + CHR(13) + CHR(10)

lcOut = lcOut + CHR(13) + CHR(10) + "--- Rezimy PrintOn ---" + CHR(13) + CHR(10)
gcE3PrintOn = "both"
lcOut = lcOut + "both     : print=" + IIF('"print":true' $ ECR3_ReqSale(1.00,"1","1"),"true","CHYBA") ;
    + " Receipt()=" + IIF(ECR3_PrintOnReceipt(),"ANO","NIE") ;
    + " Terminal()=" + IIF(ECR3_PrintOnTerminal(),"ANO","NIE") ;
    + " Both()=" + IIF(ECR3_PrintOnBoth(),"ANO","NIE") + CHR(13) + CHR(10)
gcE3PrintOn = "terminal"
lcOut = lcOut + "terminal : print=" + IIF('"print":true' $ ECR3_ReqSale(1.00,"1","1"),"true","CHYBA") ;
    + " Receipt()=" + IIF(ECR3_PrintOnReceipt(),"ANO","NIE") ;
    + " Take()=" + TRANSFORM(LEN(ECR3_TakeReceiptText())) + " B" + CHR(13) + CHR(10)
gcE3PrintOn = "receipt"
lcOut = lcOut + "receipt  : print=" + IIF('"print":false' $ ECR3_ReqSale(1.00,"1","1"),"false","CHYBA") ;
    + " Terminal()=" + IIF(ECR3_PrintOnTerminal(),"ANO","NIE") + CHR(13) + CHR(10)
gcE3PrintOn = "both"
lcOut = lcOut + CHR(13) + CHR(10)

llOk = ECR3_Pay(9.15)
lcOut = lcOut + "Pay(9.15)    : odpoved=" + IIF(llOk,"ANO","NIE") ;
    + " schvalene=" + IIF(ECR3_IsApproved(),"ANO","NIE") ;
    + " kod=" + ECR3_ResultCode() ;
    + " auth=" + ECR3_AuthCode() ;
    + " PAN=" + ECR3_Pan() ;
    + " TID=" + ECR3_Terminal() ;
    + " total=" + TRANSFORM(ECR3_Total()) ;
    + " invoice=" + ECR3_Invoice() + CHR(13) + CHR(10)

llOk = ECR3_Pay(666.00)
lcOut = lcOut + "Pay(666.00)  : odpoved=" + IIF(llOk,"ANO","NIE") ;
    + " schvalene=" + IIF(ECR3_IsApproved(),"ANO","NIE") ;
    + " kod=" + ECR3_ResultCode() + CHR(13) + CHR(10)

llOk = ECR3_Void()
lcOut = lcOut + "Void()       : odpoved=" + IIF(llOk,"ANO","NIE") ;
    + " kod=" + ECR3_ResultCode() ;
    + " tx=" + ECR3_JGet("response.financial.transaction") + CHR(13) + CHR(10)

llOk = ECR3_Refund(158.20)
lcOut = lcOut + "Refund(158.2): odpoved=" + IIF(llOk,"ANO","NIE") ;
    + " kod=" + ECR3_ResultCode() ;
    + " tx=" + ECR3_JGet("response.financial.transaction") + CHR(13) + CHR(10)

llOk = ECR3_Status()
lcOut = lcOut + "Status()     : odpoved=" + IIF(llOk,"ANO","NIE") ;
    + " stav=" + ECR3_StatusText() ;
    + " app=" + ECR3_JGet("response.config.applicationVersion") + CHR(13) + CHR(10)

llOk = ECR3_Settlement()
lcOut = lcOut + "Settlement() : odpoved=" + IIF(llOk,"ANO","NIE") ;
    + " tx=" + ECR3_JGet("response.financial.transaction") + CHR(13) + CHR(10)

lcOut = lcOut + CHR(13) + CHR(10) + "--- Potvrdenie na blocek ---" + CHR(13) + CHR(10)
llOk = ECR3_Pay(12.34)
lcRc1 = ECR3_TakeReceiptText()
lcRc2 = ECR3_TakeReceiptText()
lcOut = lcOut + "Pay(12.34)   : odpoved=" + IIF(llOk,"ANO","NIE") + CHR(13) + CHR(10)
lcOut = lcOut + "ReceiptText  : 1. volanie " + TRANSFORM(LEN(lcRc1)) + " B" ;
    + ", 2. volanie " + TRANSFORM(LEN(lcRc2)) + " B (jednorazovo)" + CHR(13) + CHR(10)
lcOut = lcOut + STRTRAN(LEFT(lcRc1, 300), CHR(13) + CHR(10), " | ") + CHR(13) + CHR(10)

lcOut = lcOut + CHR(13) + CHR(10) + "--- Storno poslednej platby (chyba tlace) ---" + CHR(13) + CHR(10)
ECR3_ClearPendingVoid()
lcOut = lcOut + "ClearPending()   : HasPendingVoid=" + IIF(ECR3_HasPendingVoid(),"ANO","NIE") + CHR(13) + CHR(10)
llOk = ECR3_Pay(25.00)
lcOut = lcOut + "Pay(25.00)       : HasPendingVoid=" + IIF(ECR3_HasPendingVoid(),"ANO","NIE") ;
    + " ecr=" + ECR3_LastPaymentEcr() + CHR(13) + CHR(10)
llOk = ECR3_Status()
lcOut = lcOut + "Status()         : HasPendingVoid=" + IIF(ECR3_HasPendingVoid(),"ANO","NIE") + CHR(13) + CHR(10)
llOk = ECR3_OfferVoidOnPrintFailure(.T.)
lcOut = lcOut + "OfferVoid(tichy) : " + IIF(llOk,"ANO","NIE") ;
    + " HasPendingVoid=" + IIF(ECR3_HasPendingVoid(),"ANO","NIE") ;
    + " tx=" + ECR3_JGet("response.financial.transaction") + CHR(13) + CHR(10)
llOk = ECR3_Refund(5.00)
lcOut = lcOut + "Refund(5.00)     : HasPendingVoid=" + IIF(ECR3_HasPendingVoid(),"ANO","NIE") + CHR(13) + CHR(10)
llOk = ECR3_VoidLastPayment()
lcOut = lcOut + "VoidLastPayment(): " + IIF(llOk,"ANO","NIE") ;
    + " HasPendingVoid=" + IIF(ECR3_HasPendingVoid(),"ANO","NIE") + CHR(13) + CHR(10)

lcOut = lcOut + CHR(13) + CHR(10) + "--- Vypnuty POS (Enabled=0) ---" + CHR(13) + CHR(10)
glE3Enabled = .F.
gcE3LastJson = ""
llOk = ECR3_Pay(1.00)
lcOut = lcOut + "Pay(1.00)    : vysledok=" + IIF(llOk,"ANO","NIE") ;
    + " skipped=" + IIF(ECR3_WasSkipped(),"ANO","NIE") ;
    + " IsApproved=" + IIF(ECR3_IsApproved(),"ANO","NIE") ;
    + " HasResponse=" + IIF(ECR3_HasResponse(),"ANO","NIE") ;
    + " Receipt=" + TRANSFORM(LEN(ECR3_TakeReceiptText())) + " B (ziadny socket)" + CHR(13) + CHR(10)
glE3Enabled = .T.

ECR3_Close()
? lcOut
= STRTOFILE(lcOut, "ECR3_test.txt")
MESSAGEBOX("ECR3 test dokonceny. Vysledok je na _SCREEN a v ECR3_test.txt", 64, "ECR3")
RETURN
