********************************************************************
********************************************************************
*			      KNIZNICA PODPOGRAMOV A FUNKCII                   *
********************************************************************
********************************************************************
#INCLUDE "INCLUDE\KONSTANTY.H"
********************************************************************


FUNCTION OnShutdown()
********************************************************************
CLEAR EVENTS
ENDFUNC


FUNCTION FormIsObject()
********************************************************************
* Vráti .T. ak je aktívny formulár typu "O" a základná trieda je form

RETURN (TYPE("_screen.activeform") == "O" AND ;
	UPPER(_screen.ActiveForm.BaseClass) = "FORM")
ENDFUNC


FUNCTION Sifr()
********************************************************************
* Zašifruje reazec
* Vstup: reazec, ktorý chcem šifrova
* Výstup: zašifrovaný reazec

PARAM rt
dl=LEN(rt)
sf=''
sff=''
FOR i=1 TO dl
	sf=sf+STR(ASC(SUBSTR(rt,i,1))+i,3)
ENDFOR
DLL=LEN(sf)
FOR i=1 TO DLL
	IF SUBSTR(sf,i,1)=' '
		sff=sff+'0'
	ELSE
		sff=sff+SUBSTR(sf,i,1)
	ENDIF
ENDFOR
RETURN sff


FUNCTION DESIFR
********************************************************************
* Dešifruje reazec
* Vstup: reazec, ktorý chcem dešifrova
* Výstup: dešifrovaný reazec

PARAM rt
dl=LEN(rt)
sf=''
j=1
FOR i=1 TO dl STEP 3
	sf=sf+CHR(VAL(SUBSTR(rt,i,3))-j)
	j=j+1
ENDFOR
RETURN sf


FUNCTION PrepocetMenySk(tnID, tnMnozstvo)
********************************************************************
* Prepocet cudzej meny na SKK
* tnID - ID meny v tabulke
* tnMnozstvo - mnzostvo cudzej meny 
* Výstup- prepocitana hodnota
  
  SQLEXEC(oApp.nConnHandle, "SELECT dbo.fnPrepocetMenySk(" + ALLTRIM(STR(tnID)) + "," + ALLTRIM(STR(tnMnozstvo, 9, 2)) + ")")
  RETURN SqlResult.exp
  
FUNCTION PrepocetSkMena(tnID, tnMnozstvo, tlHore, tnKurz)
********************************************************************
* Prepocet SKK na cudzu menu
* tnID - ID meny v tabulke
* tnMnozstvo - mnzostvo cudzej meny 
* tlHore - .T. zaoruhlujem nahor, ak je .F. nadol
* tnKurz - kurz pre prevod
* Výstup: prepocitana hodnota

IF ISNULL(tnMnozstvo)
	RETURN 0
ENDIF

lnMnozstvo = 1 

IF TYPE('tnKurz') = 'L'
  IF tnID = IDMENY_EUR OR tnID = IDMENY_SKK
	lnDevizy = 1
  ELSE
	lcAlias = ALIAS()
  	SELECT vwKurzListok.devizy, vwKurzListok.mnozstvo;
	  FROM vwKurzListok ;
	  WHERE vwKurzListok.idmena = tnID AND datum IN (SELECT MIN(datum) FROM vwKurzListok WHERE idmena = tnID AND datum >= DATE()) ;
	INTO CURSOR DevTmp
	IF RECCOUNT() = 0
  	  USE
	  oApp.CloseTable('vwKurzListok')
	  IF !EMPTY(lcAlias)
	    SELECT &lcAlias
  	  ENDIF 	
	  RETURN 0
	ENDIF	
	lnMnozstvo = DevTmp.Mnozstvo
	lnDevizy = DevTmp.Devizy
	USE
    oApp.CloseTable('vwKurzListok')
	IF !EMPTY(lcAlias)
	  SELECT &lcAlias
	ENDIF
  ENDIF 	
ELSE
  *~ pevne definovany kurz
  lnDevizy = tnKurz
ENDIF 	

RETURN MRound(((lnMnozstvo * tnMnozstvo) / lnDevizy), tnID, tlHore) 


FUNCTION MRound(tnSuma, tnIDmena, tlUp)
********************************************************************
* Tibor Kruty
* Zaokruhlenie hotovosti podla koeficienta (koef. urcuje na aku presnu sumu 
* 	zaokruhlujem a aku najmensiu mincu pouzivam)
* tnSuma - suma hotovosti
* tnID - ID meny v tabulke
* tlHore - .T. zaoruhlujem nahor, ak je .F. nadol
* Výstup: prepocitana hodnota

IF ISNULL(tnSuma)
	RETURN 0
ENDIF

STORE 1 TO lnDlzka, lnExponent
IF TYPE('tnKoefRound') = 'L'	&& ak nebol volany parameter tnKoefRound, tak nastavim default hodnotu
	tnKoefRound = 0
ENDIF 	

SELECT koefroundpod FROM vwMena WHERE vwMena.idmena = tnIDmena INTO CURSOR TmpKoef
lnKoef = TmpKoef.koefroundpod
USE

IF tnIDmena=4
  tnSuma = tnSuma * 30.126
  RETURN ROUND(tnSuma,1)
ENDIF
	
IF lnKoef < 0 .OR. tnSuma < 0
	RETURN 0
ENDIF
IF lnKoef = 0 .OR. tnSuma = 0
	RETURN tnSuma
ENDIF

IF (FLOOR(tnSuma) = tnSuma) .AND. (lnKoef = 1)
	RETURN tnSuma 
ENDIF	

IF lnKoef >= 1	&& ak je majmensia vydavana minca vadsia ako 1
	lcKoef = ALLTRIM(STR(lnKoef))
	lnDlzka = LEN(lcKoef)
	lnExponent = 10 ^ lnDlzka
	lnKoef = lnKoef / lnExponent
	tnSuma = tnSuma / lnExponent
ENDIF 	

lnCislo = FLOOR(tnSuma)

IF (lnCislo = tnSuma) .AND. (lnKoef < 1)
	RETURN tnSuma * lnExponent
ENDIF	

IF tlUp	&& zaokruhlenie smerom hore
	DO WHILE .T.
		lnCislo = lnCislo + lnKoef
		IF lnCislo >= tnSuma
			EXIT
		ENDIF 
	ENDDO 
ELSE 		&& zaokruhlenie smerom dole
	DO WHILE lnCislo < tnSuma
		lnCislo = lnCislo + lnKoef
	ENDDO
	lnCislo = lnCislo - lnKoef
ENDIF 
RETURN lnCislo * lnExponent

	
FUNCTION MMRound(tnSuma, tnMin)
********************************************************************
* Ján Dvorský
* Zaokruhlenie hotosti podla minimálnej hodnoty platidla meny
* tnSuma - suma hotovosti
* tnMin - minimálna hodnota platidla meny
* Výstup: prepocitana hodnota

IF ISNULL(tnSuma)
	RETURN 0
ENDIF

IF tnMin > 0
  lnUnits = 1 / tnMin
  
  RETURN ROUND(tnSuma * lnUnits, 0) / lnUnits

ELSE
  RETURN tnSuma

ENDIF
	
FUNCTION MERound(tnSuma)
********************************************************************
* Ján Dvorský
* Zaokruhlenie euro hotosti na 0,05 EUR
* tnSuma - suma hotovosti
* Výstup: prepocitana hodnota

  RETURN MMRound(tnSuma, 0.05)
	

PROCEDURE DisplayMess(tcRetazec)
********************************************************************
* zobrazi retazec na diplay

*~ nacitanie COMu z INI
lcBuffer = " " + CHR(0)
lcText = CHR(0) 

IF GetPrivStr("Defaults", "DisplayCom", "", @lcBuffer, LEN(lcBuffer), CURDIR() + INIFILE) > 0
	IF !EMPTY(ALLTRIM(lcBuffer))
		lnPort = VAL(lcBuffer)
	ELSE
		*~ nepodarilosa nacitat z INI suboru, koniec aplikacie
		MESSAGEBOX(INIFAILED, MB_OK + MB_ICONSTOP, ERRORTITLE)
        writelog(0,INIFAILED)
		CLEAR EVENTS
	ENDIF	
ELSE
	*~ nepodarilosa nacitat z INI suboru, koniec aplikacie
	MESSAGEBOX(INIFAILED, MB_OK + MB_ICONSTOP, ERRORTITLE)
	writelog(0,INIFAILED)
	CLEAR EVENTS
ENDIF	

nLen = LEN(tcRetazec)
IF nLen > 22 then
	lcText = CHR(24) + SUBSTR(tcRetazec, 1, 22)
ELSE
	lcText = CHR(24) + tcRetazec
ENDIF

oApp.frmMain.oleComm.PortOpen = .T.
oApp.frmMain.oleComm.Output = lcText 
Sleep(50) 
oApp.frmMain.oleComm.PortOpen = .F.


PROCEDURE ZobrazReport(tcZostava, tcTitle)
********************************************************************
* zobrazim zostavu v As top level forme
* tcZostava - nazov zobrazovanej zostavy

LOCAL lcWindow,lcWindowName

frmReport = CREATEOBJECT("form")
*frmReport.WindowState = 2
frmReport.Show()
frmReport.Name="frmReport"

lcWindow="wndReport"+SYS(2015)
lcWindowName="wndReportName"+SYS(2015)

DEFINE WINDOW (lcWindow) FROM 0,0 TO 26,78 NOMDI NOMINIMIZE;
       NOZOOM NOGROW SYSTEM CLOSE ;
       TITLE (tcTitle) NAME (tcZostava) IN ("frmReport")

oApp.cPreviewReport = tcZostava
REPORT FORM (tcZostava) PREVIEW WINDOW (lcWindow) NOWAIT
*RELE WINDOW (lcWindow) && smaž okno



PROCEDURE GetFieldIni(tcSekcia, tcPolozka, tnDlzka)
********************************************************************
* nacita retazec z INI suboru
* tcSekcia - sekcia INI suboru
* tcPolozka - poplozka sekcie INI suboru
* tcDlzka - dlzka retazca

*~ z INI suboru zistim potrebne konštanty
lcBuffer = SPACE(tnDlzka) + CHR(0)
IF GetPrivStr(ALLTRIM(tcSekcia), tcPolozka, "", @lcBuffer, LEN(lcBuffer), CURDIR() + INIFILE) > 0
	IF !EMPTY(ALLTRIM(lcBuffer))
		lcRetazec = ALLTRIM(LEFT(lcBuffer, tnDlzka))
		lcRetazec = LEFT(lcRetazec, LEN(lcRetazec) - 1) && musim odstranit posledny znak CHR(0)
	ELSE
		*~ nepodarilo sa nacitat z INI suboru
		MESSAGEBOX(INIFAILED + ' [porušená položka ' + tcPolozka + ']', MB_OK + MB_ICONSTOP, ERRORTITLE)
		writelog(0,INIFAILED + ' [porušená položka ' + tcPolozka + ']')
		RETURN .F.
	ENDIF	
ELSE
	*~ nepodarilo sa nacitat z INI suboru
	MESSAGEBOX(INIFAILED + ' [porušená položka ' + tcPolozka + ']', MB_OK + MB_ICONSTOP, ERRORTITLE)
    writelog(0,INIFAILED + ' [porušená položka ' + tcPolozka + ']')
	RETURN .F.
ENDIF
RETURN lcRetazec


FUNCTION MyDTOC(ttDatum)
********************************************************************
* prekonvertuje DateTime na retazec vo formate YYYY-MM-DD (pouz.: pri volani SQLEXEC)
* ttDatum - konvertovany datum


lcDatum = ALLTRIM(STR(YEAR(ttDatum))) + '-' + PADL(ALLTRIM(STR(MONTH(ttDatum))), 2, '0') + '-' + ;
	PADL(ALLTRIM(STR(DAY(ttDatum))), 2, '0') + ' ' + PADL(ALLTRIM(STR(HOUR(ttDatum))), 2, '0') + ':' + ;
	PADL(ALLTRIM(STR(MINUTE(ttDatum))), 2, '0') + ':' + PADL(ALLTRIM(STR(SEC(ttDatum))), 2, '0')

RETURN lcDatum

FUNCTION word2str(m.wordval)
********************************************************************
*~ pouzite pri synchronizacii casu a datumu 
* Function word2str.
* Parameters: 16-bit value.
* Returns: low-high format string for use in structures
* requiring a WORD value.

   PRIVATE i, m.retstr

   m.retstr = ""
   FOR i = 8 TO 0 STEP -8
      m.retstr = CHR(INT(m.wordval/(2^i))) + m.retstr
      m.wordval = MOD(m.wordval, (2^i))
   NEXT
   RETURN m.retstr 
      

PROCEDURE WriteLog(success,txtMessage)
********************************************************************
* Write txtMessage in  cash.log file* 

IF FILE('trp-eu.log')    
   gnLogFile = FOPEN('trp-eu.log',11) 
ELSE
   gnLogFile = FCREATE('trp-eu.log')  
ENDIF
IF gnLogFile >= 0        
   FSEEK(gnLogFile,0,2)
   IF success=1
     FPUTS(gnLogFile , ALLTRIM(STR(DAY(DATE())))+'.'+ALLTRIM(STR(MONTH(DATE())))+'.'+ALLTRIM(STR(YEAR(DATE())))+' '+TIME()+' Success: '+txtMessage+CHR(13))
   ELSE
     FPUTS(gnLogFile , ALLTRIM(STR(DAY(DATE())))+'.'+ALLTRIM(STR(MONTH(DATE())))+'.'+ALLTRIM(STR(YEAR(DATE())))+' '+TIME()+' Error  : '+txtMessage+CHR(13))     
   ENDIF     
ENDIF
=FCLOSE(gnLogFile )   

*------------------------------------------------------
* FUNCTION _StrToI2of5(tcString) * INTERLEAVED 2 OF 5
*------------------------------------------------------
* Converts a string to be printed with
*   True Type Font "PF Interleaved 2 of 5"
*   or "PF Interleaved 2 of 5 Wide"
*   or "PF Interleaved 2 of 5 Text"
*   Only numeric characters
* USE: _StrToI2of5('1234567890')
* RETURNS: Character
*------------------------------------------------------
FUNCTION _StrToI2of5(tcString)
  LOCAL lcStart, lcStop, lcRet, lcCheck, ;
    lcCar, lnLong, lnI, lnSum, lnAux
  lcStart = CHR(40)
  lcStop = CHR(41)
  lcRet = ALLTRIM(tcString)
  *--- Generate check digit
  lnLong = LEN(lcRet)
  lnSum = 0
  lnCount = 1
  FOR lnI = lnLong TO 1 STEP -1
    lnSum = lnSum + VAL(SUBSTR(lcRet,lnI,1)) * ;
      IIF(MOD(lnCount,2) = 0,1,3)
    lnCount = lnCount + 1
  ENDFOR
  lnAux = MOD(lnSum,10)
  lcRet = lcRet + ALLTRIM(STR(IIF(lnAux = 0,0,10 - lnAux)))
  lnLong = LEN(lcRet)
  *--- Length must be even
  IF MOD(lnLong,2) # 0
    lcRet = '0' + lcRet
    lnLong = LEN(lcRet)
  ENDIF
  *--- Convert a couple of digits to character
  lcCar = ''
  FOR lnI = 1 TO lnLong STEP 2
    IF VAL(SUBS(lcRet,lnI,2)) < 50
      lcCar = lcCar + CHR(VAL(SUBS(lcRet,lnI,2)) + 48)
    ELSE
      lcCar = lcCar + CHR(VAL(SUBS(lcRet,lnI,2)) + 142)
    ENDIF
  ENDFOR
  *--- Compose code
  lcRet = lcStart + lcCar + lcStop
  RETURN lcRet
ENDFUNC
*------------------------------------------------------

************************************************************************
* wwAPI :: Createprocess
****************************************
***  Function: Calls the CreateProcess API to run a Windows application
***    Assume: Gets around RUN limitations which has command line
***            length limits and problems with long filenames.
***            Can do everything EXCEPT REDIRECTION TO FILE!
***      Pass: lcExe - Name of the Exe
***            lcCommandLine - Any command line arguments
***    Return: .t. or .f.
************************************************************************
FUNCTION Createprocess(lcExe,lcCommandLine,lnShowWindow,llWaitForCompletion)
LOCAL hProcess, cProcessInfo, cStartupInfo

DECLARE INTEGER CreateProcess IN kernel32 as _CreateProcess; 
    STRING   lpApplicationName,; 
    STRING   lpCommandLine,; 
    INTEGER  lpProcessAttributes,; 
    INTEGER  lpThreadAttributes,; 
    INTEGER  bInheritHandles,; 
    INTEGER  dwCreationFlags,; 
    INTEGER  lpEnvironment,; 
    STRING   lpCurrentDirectory,; 
    STRING   lpStartupInfo,; 
    STRING @ lpProcessInformation 

cProcessinfo = REPLICATE(CHR(0),128)
cStartupInfo = GetStartupInfo(lnShowWindow)

IF !EMPTY(lcCommandLine)
   lcCommandLine = ["] + lcExe + [" ]+ lcCommandLine
ELSE
   lcCommandLine = ""
ENDIF

lnResult =  _CreateProcess(lcExe,lcCommandLine,0,0,1,0,0,;
            SYS(5)+CURDIR(),cStartupInfo,@cProcessInfo)

lhProcess = CHARTOBIN( SUBSTR(cProcessInfo,1,4) )
IF llWaitForCompletion
   #DEFINE WAIT_TIMEOUT 0x00000102
   DECLARE INTEGER WaitForSingleObject IN kernel32.DLL ;
         INTEGER hHandle, INTEGER dwMilliseconds

   DO WHILE .T.
       *** Update every 100 milliseconds
       IF WaitForSingleObject(lhProcess, 100) != WAIT_TIMEOUT
          EXIT
        ELSE
           DOEVENTS
        ENDIF
   ENDDO
ENDIF

DECLARE INTEGER CloseHandle IN kernel32.DLL ;
        INTEGER hObject
CloseHandle(lhProcess)

RETURN IIF(lnResult=1,.t.,.f.)


FUNCTION getStartupInfo(lnShowWindow)
LOCAL lnFlags

* creates the STARTUP structure to specify main window
* properties if a new window is created for a new process

IF EMPTY(lnShowWindow)
  lnShowWindow = 1
ENDIF

*| typedef struct _STARTUPINFO {
*| DWORD cb; 4
*| LPTSTR lpReserved; 4
*| LPTSTR lpDesktop; 4
*| LPTSTR lpTitle; 4
*| DWORD dwX; 4
*| DWORD dwY; 4
*| DWORD dwXSize; 4
*| DWORD dwYSize; 4
*| DWORD dwXCountChars; 4
*| DWORD dwYCountChars; 4
*| DWORD dwFillAttribute; 4
*| DWORD dwFlags; 4
*| WORD wShowWindow; 2
*| WORD cbReserved2; 2
*| LPBYTE lpReserved2; 4
*| HANDLE hStdInput; 4
*| HANDLE hStdOutput; 4
*| HANDLE hStdError; 4
*| } STARTUPINFO, *LPSTARTUPINFO; total: 68 bytes

#DEFINE STARTF_USESTDHANDLES 0x0100
#DEFINE STARTF_USESHOWWINDOW 1
#DEFINE SW_HIDE 0
#DEFINE SW_SHOWMAXIMIZED 3
#DEFINE SW_SHOWNORMAL 1

lnFlags = STARTF_USESHOWWINDOW

RETURN binToChar(80) +;
    binToChar(0) + binToChar(0) + binToChar(0) +;
    binToChar(0) + binToChar(0) + binToChar(0) + binToChar(0) +;
    binToChar(0) + binToChar(0) + binToChar(0) +;
    binToChar(lnFlags) +;
    binToWordChar(lnShowWindow) +;
    binToWordChar(0) + binToChar(0) +;
    binToChar(0) + binToChar(0) + binToChar(0) + REPLICATE(CHR(0),30)

************************************************************************
FUNCTION CharToBin(lcBinString,llSigned)
****************************************
***  Function: Binary Numeric conversion routine. 
***            Converts DWORD or Unsigned Integer string
***            to Fox numeric integer value.
***      Pass: lcBinString -  String that contains the binary data 
***            llSigned    -  if .T. uses signed conversion
***                           otherwise value is unsigned (DWORD)
***    Return: Fox number
************************************************************************
LOCAL m.i, lnWord

lnWord = 0
FOR m.i = 1 TO LEN(lcBinString)
 lnWord = lnWord + (ASC(SUBSTR(lcBinString, m.i, 1)) * (2 ^ (8 * (m.i - 1))))
ENDFOR

IF llSigned AND lnWord > 0x80000000
  lnWord = lnWord - 1 - 0xFFFFFFFF
ENDIF
RETURN lnWord

*  wwAPI :: CharToBin
************************************************************************
FUNCTION BinToChar(lnValue)
****************************************
***  Function: Creates a DWORD value from a number
***      Pass: lnValue - VFP numeric integer (unsigned)
***    Return: binary string
************************************************************************
Local byte(4)

If lnValue < 0
    lnValue = lnValue + 4294967296
EndIf
byte(1) = lnValue % 256
byte(2) = BitRShift(lnValue, 8) % 256
byte(3) = BitRShift(lnValue, 16) % 256
byte(4) = BitRShift(lnValue, 24) % 256
RETURN Chr(byte(1))+Chr(byte(2))+Chr(byte(3))+Chr(byte(4))

*  wwAPI :: BinToChar
************************************************************************
FUNCTION BinToWordChar(lnValue)
****************************************
***  Function: Creates a DWORD value from a number
***      Pass: lnValue - VFP numeric integer (unsigned)
***    Return: binary string
************************************************************************
RETURN Chr(MOD(m.lnValue,256)) + CHR(INT(m.lnValue/256))

FUNCTION getRegExp
****************************************
***  Function: Check validity of string 
***      Pass: p1 - checked sring
***            p2 - pattern
***    Return: true / false
************************************************************************
PARAMETERS p1,p2

oReg=CREATEOBJECT("VBScript.RegExp")
oReg.PATTERN = p2

RETURN oReg.Test(p1)

******vzorky
** getregexp(aa,"^[A-Z]{2} ?\d{4}") = 2 znaky  + 4miestne cislo: FR 1234
** getregexp(aa,"^[A-Z]{2} ?\d{3}") = 2 znaky  + 3miestne cislo (cisleny znak): OK 963
** getregexp(aa,"^[A-X]{3} ?\d{4}") = 3 znaky + 4miestne cislo:  BSC 5337
** getregexp(aa,"^\d{1}[A-Z]{1} ?\d{4}") = 2 znaky  + 4miestne cislo: 2U 5186 
** getregexp(aa,"^[A-Z]{1}\d{1} ?\d{4}") = 2 znaky  + 4miestne cislo: V5 1416
** getregexp(aa,"^[A-Z]{2} ?\d{3}") = 2 znaky  + 3miestne cislo (abecedny znak): 40 BBB


FUNCTION HandleFM4000Error(errorCode)
DO CASE 
	CASE errorCode = FM_INPROGRESS
		MESSAGEBOX(FMPRINTERBUSY + ' (' + ALLTRIM(STR(errorCode)) + ')', mb_OK, MESSAGEBOXTITLE)
		WriteLog(0,FMPRINTERBUSY + ' (' + ALLTRIM(STR(errorCode)) + ')')
			
	CASE errorCode = FM_BADUSING
		MESSAGEBOX(FMBADUSING + ' (' + ALLTRIM(STR(errorCode)) + ')' , mb_OK, MESSAGEBOXTITLE)
		WriteLog(0,FMBADUSING + ' (' + ALLTRIM(STR(errorCode)) + ')')	
		
	CASE errorCode = FM_ERROR	
		MESSAGEBOX(FMERRORPRINTER + ' (' + ALLTRIM(STR(errorCode)) + ')' , mb_OK, MESSAGEBOXTITLE)
		WriteLog(0,FMERRORPRINTER + ' (' + ALLTRIM(STR(errorCode)) + ')')
		
	CASE errorCode = FM_ERRORPORT	
		MESSAGEBOX(FMINITPORTFAIL + ' (' + ALLTRIM(STR(errorCode)) + ')', mb_OK, MESSAGEBOXTITLE)
		WriteLog(0,FMINITPORTFAIL + ' (' + ALLTRIM(STR(errorCode)) + ')')
		
	CASE errorCode = FM_ERRORCONNECT
		MESSAGEBOX(FMCOMERROR + ' (' + ALLTRIM(STR(errorCode)) + ')' , mb_OK, MESSAGEBOXTITLE)
		WriteLog(0,FMCOMERROR + ' (' + ALLTRIM(STR(errorCode)) + ')')
			
	CASE errorCode = FM_ERRORPRINTER	
		MESSAGEBOX(FMERRORPRINTER + ' (' + ALLTRIM(STR(errorCode)) + ')', mb_OK, MESSAGEBOXTITLE)
		WriteLog(0,FMERRORPRINTER + ' (' + ALLTRIM(STR(errorCode)) + ')')
		
	CASE errorCode = FM_ERRORPRINTRECEIPT	
		MESSAGEBOX(FMPRINTRECEIPT + ' (' + ALLTRIM(STR(errorCode)) + ')', mb_OK, MESSAGEBOXTITLE)
		WriteLog(0,FMPRINTRECEIPT + ' (' + ALLTRIM(STR(errorCode)) + ')')
		
	CASE errorCode = FM_ERRORSTATUS		
		MESSAGEBOX(FMSTATUS + ' (' + ALLTRIM(STR(errorCode)) + ')', mb_OK, MESSAGEBOXTITLE)
		WriteLog(0,FMSTATUS + ' (' + ALLTRIM(STR(errorCode)) + ')')
		
	CASE errorCode = FM_ERRORWAITONKEY
		MESSAGEBOX(FMWAITONKEY + ' (' + ALLTRIM(STR(errorCode)) + ')', mb_OK, MESSAGEBOXTITLE)
		WriteLog(0,FMWAITONKEY + ' (' + ALLTRIM(STR(errorCode)) + ')')
		
	CASE errorCode = FM_ERRORNEEDDC	
		MESSAGEBOX(FMNEEDDC + ' (' + ALLTRIM(STR(errorCode)) + ')', mb_OK, MESSAGEBOXTITLE)
		WriteLog(0,FMNEEDDC + ' (' + ALLTRIM(STR(errorCode)) + ')')
		
	CASE errorCode = FM_ERRORDCEXISTS	
		MESSAGEBOX(FMDCEXISTS + ' (' + ALLTRIM(STR(errorCode)) + ')', mb_OK, MESSAGEBOXTITLE)
		WriteLog(0,FMDCEXISTS + ' (' + ALLTRIM(STR(errorCode)) + ')')
		
	CASE errorCode = FM_ERRORPRINTERBUSY
		MESSAGEBOX(FMPRINTERBUSY + ' (' + ALLTRIM(STR(errorCode)) + ')', mb_OK, MESSAGEBOXTITLE)
		WriteLog(0,FMPRINTERBUSY + ' (' + ALLTRIM(STR(errorCode)) + ')')
			
	CASE errorCode = FM_ERRORDISPLAYBUSY	
		MESSAGEBOX(FMDISPLAYBUSY + ' (' + ALLTRIM(STR(errorCode)) + ')', mb_OK, MESSAGEBOXTITLE)
		WriteLog(0,FMDISPLAYBUSY + ' (' + ALLTRIM(STR(errorCode)) + ')')
	
	CASE errorCode = FM_ERRORNEEDSERVICE	
		MESSAGEBOX(FMNEEDSERVICE + ' (' + ALLTRIM(STR(errorCode)) + ')', mb_OK, MESSAGEBOXTITLE)
		WriteLog(0,FMNEEDSERVICE + ' (' + ALLTRIM(STR(errorCode)) + ')')
		
	CASE errorCode = FM_ERRORUNFINISHED
		MESSAGEBOX(FMUNFINISHED + ' (' + ALLTRIM(STR(errorCode)) + ')', mb_OK, MESSAGEBOXTITLE)
		WriteLog(0,FMUNFINISHED + ' (' + ALLTRIM(STR(errorCode)) + ')')
		
	CASE errorCode = FM_ERRORCONFIG		
		MESSAGEBOX(FMCONFIGERROR + ' (' + ALLTRIM(STR(errorCode)) + ')', mb_OK, MESSAGEBOXTITLE)
		WriteLog(0,FMCONFIGERROR + ' (' + ALLTRIM(STR(errorCode)) + ')')
		
	OTHERWISE 
		MESSAGEBOX(FMUNKNOWNERROR + ' (' + ALLTRIM(STR(errorCode)) + ')', mb_OK, MESSAGEBOXTITLE)
		WriteLog(0,FMUNKNOWNERROR + ' (' + ALLTRIM(STR(errorCode)) + ')')
ENDCASE

RETURN errorCode


