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



* =====================================================================
* ECR3 - komunikacia s POS terminalom SONET/Payten (TCP/IP, JSON)
* Pridane: 29.11.2026 | Dokumentacia: Other\ECR3-POS.md
* Konfiguracia [ECR3]: Enabled, PrintOn (terminal|receipt|both), Host,
*           Port, Version, Currency, Language, TimeoutSec, Debug, LastEcr
* Indikacia priebehu: ECR3_SetIndicator/Repaint/OnProgress (pole sa
* vytvori za behu, netreba zasah do .vcx okrem volani v Do())
* Funkcie su globalne vdaka SET PROCEDURE TO PLIB.PRG (ziadna zmena .vcx)
* =====================================================================

* =====================================================================
* ecr3.prg - SONET / Payten ECR3, TCP/IP, ciste VFP9 (ws2_32.dll)
* Ramec: <4-bajtova big-endian dlzka><UTF-8 JSON>
* Dokumentacia: ECR3 Integration Documentation / TCP-IP Communication
* Verejne API: ECR3_Init, ECR3_Pay, ECR3_Refund, ECR3_Void, ECR3_Status,
*              ECR3_JGet, ECR3_IsApproved, ECR3_HasResponse, ECR3_Close
* =====================================================================

FUNCTION ECR3_Init
LPARAMETERS tcHost, tnPort
PUBLIC gnE3Sock, gcE3Host, gnE3Port, gcE3Version, gcE3Currency, gcE3Language, gcE3PrintOn, gnE3Timeout, glE3Declared, glE3Debug, gcE3LastJson, gnE3ReqId, gnE3Ecr
PUBLIC glE3Enabled, gcE3Receipt
PUBLIC glE3PendingVoid, gcE3LastPaymentEcr
PUBLIC goE3Form, gcE3Kontext
PUBLIC ARRAY gaE3J[500, 3]
PUBLIC gcE3Buf, gnE3Pos, gnE3JCount
gnE3Sock = 0
glE3Declared = .F.
gcE3LastJson = ""
gcE3Receipt = ""
glE3PendingVoid = .F.
gcE3LastPaymentEcr = ""
gnE3ReqId = 0
goE3Form = .NULL.
gcE3Kontext = "PLATBA"
gnE3Ecr = VAL(ECR3_IniGet("ECR3", "LastEcr", "0"))
gcE3Host = IIF(VARTYPE(tcHost) = "C" AND !EMPTY(tcHost), tcHost, ECR3_IniGet("ECR3", "Host", "127.0.0.1"))
gnE3Port = IIF(VARTYPE(tnPort) = "N" AND tnPort > 0, tnPort, VAL(ECR3_IniGet("ECR3", "Port", "1823")))
gcE3Version = ECR3_IniGet("ECR3", "Version", "02")
gcE3Currency = ECR3_IniGet("ECR3", "Currency", "EUR")
gcE3Language = ECR3_IniGet("ECR3", "Language", "sk")
*~ JEDEN prepinac: PrintOn = "terminal" | "receipt" | "both" (predvolene).
*~ Tlac POS potvrdenia je POVINNA - nikdy nie je "nikde".
*~ "both" = tlaci terminál AJ fiškalný bloèek; pouzije sa vzdy, ked klic
*~ chyba, je prazdny alebo ma neznamu hodnotu (bezpecny fallback).
gcE3PrintOn = LOWER(ALLTRIM(ECR3_IniGet("ECR3", "PrintOn", "both")))
IF !INLIST(gcE3PrintOn, "terminal", "receipt", "both")
    gcE3PrintOn = "both"
ENDIF
glE3Enabled = (UPPER(ALLTRIM(ECR3_IniGet("ECR3", "Enabled", "0"))) = "1")
gnE3Timeout = VAL(ECR3_IniGet("ECR3", "TimeoutSec", "60"))
glE3Debug = (UPPER(ALLTRIM(ECR3_IniGet("ECR3", "Debug", "1"))) = "1")
IF gnE3Timeout <= 0
    gnE3Timeout = 60
ENDIF
ECR3_Log(1, "init " + gcE3Host + ":" + TRANSFORM(gnE3Port) + " ver=" + gcE3Version ;
    + " enabled=" + IIF(glE3Enabled, "1", "0") ;
    + " printOn=" + gcE3PrintOn)
RETURN .T.
ENDFUNC

FUNCTION ECR3_IniGet
LPARAMETERS tcSection, tcKey, tcDefault
LOCAL lcBuf, lnRet, llFailed
lcBuf = SPACE(255) + CHR(0)
llFailed = .F.
TRY
    lnRet = GetPrivStr(tcSection, tcKey, tcDefault, @lcBuf, LEN(lcBuf), CURDIR() + "TRP-EU.ini")
CATCH
    llFailed = .T.
ENDTRY
IF llFailed OR lnRet <= 0
    RETURN tcDefault
ENDIF
RETURN LEFT(lcBuf, lnRet)
ENDFUNC

FUNCTION ECR3_Log
LPARAMETERS tlOk, tcMsg
LOCAL lcLine, lcPrefix
IF tlOk = 1
    lcPrefix = "Success: "
ELSE
    lcPrefix = "Error  : "
ENDIF
IF !glE3Debug AND tlOk = 1
    RETURN
ENDIF
lcLine = ALLTRIM(STR(DAY(DATE()))) + "." + ALLTRIM(STR(MONTH(DATE()))) + "." + ALLTRIM(STR(YEAR(DATE())))
lcLine = lcLine + " " + TIME() + " " + lcPrefix + "ECR3 " + tcMsg
= STRTOFILE(lcLine + CHR(13) + CHR(10), "trp-eu.log", .T.)
RETURN
ENDFUNC

* ---------------------------------------------------------------------
* Winsock
* ---------------------------------------------------------------------
FUNCTION ECR3_Declare
IF glE3Declared
    RETURN .T.
ENDIF
DECLARE INTEGER WSAStartup IN ws2_32.dll INTEGER wVer, STRING @lpWsa
DECLARE INTEGER WSACleanup IN ws2_32.dll
DECLARE INTEGER socket IN ws2_32.dll INTEGER af, INTEGER typ, INTEGER proto
DECLARE INTEGER closesocket IN ws2_32.dll INTEGER s
DECLARE INTEGER connect IN ws2_32.dll INTEGER s, STRING @lpName, INTEGER nLen
DECLARE INTEGER send IN ws2_32.dll INTEGER s, STRING @lpBuf, INTEGER nLen, INTEGER nFlags
DECLARE INTEGER recv IN ws2_32.dll INTEGER s, STRING @lpBuf, INTEGER nLen, INTEGER nFlags
DECLARE INTEGER ioctlsocket IN ws2_32.dll INTEGER s, INTEGER cmd, INTEGER @argp
DECLARE INTEGER WSAGetLastError IN ws2_32.dll
DECLARE INTEGER Sleep IN kernel32.dll AS ECR3_Sleep INTEGER dwMs
glE3Declared = .T.
RETURN .T.
ENDFUNC

FUNCTION ECR3_DWordLE
LPARAMETERS tnV
RETURN CHR(MOD(tnV, 256)) + CHR(MOD(INT(tnV / 256), 256)) + CHR(MOD(INT(tnV / 65536), 256)) + CHR(MOD(INT(tnV / 16777216), 256))
ENDFUNC

FUNCTION ECR3_IpBytes
LPARAMETERS tcIP
LOCAL lnI, la, lc, lnP
DIMENSION la[4]
FOR lnI = 1 TO 4
    la[lnI] = 0
ENDFOR
lc = ALLTRIM(tcIP)
FOR lnI = 1 TO 4
    lnP = AT(".", lc)
    IF lnP = 0
        la[lnI] = VAL(lc)
        EXIT
    ENDIF
    la[lnI] = VAL(LEFT(lc, lnP - 1))
    lc = SUBSTR(lc, lnP + 1)
ENDFOR
RETURN CHR(la[1]) + CHR(la[2]) + CHR(la[3]) + CHR(la[4])
ENDFUNC

FUNCTION ECR3_SockAddr
LPARAMETERS tcIP, tnPort
RETURN CHR(2) + CHR(0) + CHR(INT(tnPort / 256)) + CHR(MOD(tnPort, 256)) + ECR3_IpBytes(tcIP) + REPLICATE(CHR(0), 8)
ENDFUNC

FUNCTION ECR3_Open
LOCAL lcWsa, lnRes, lcSa, lnSock
ECR3_Declare()
IF gnE3Sock > 0
    RETURN 0
ENDIF
lcWsa = REPLICATE(CHR(0), 512)
lnRes = WSAStartup(514, @lcWsa)
IF lnRes != 0
    ECR3_Log(0, "WSAStartup zlyhal " + TRANSFORM(lnRes))
    RETURN -1
ENDIF
lnSock = socket(2, 1, 6)
IF lnSock <= 0
    ECR3_Log(0, "socket() zlyhal WSA=" + TRANSFORM(WSAGetLastError()))
    WSACleanup()
    RETURN -2
ENDIF
lcSa = ECR3_SockAddr(gcE3Host, gnE3Port)
lnRes = connect(lnSock, @lcSa, 16)
IF lnRes != 0
    ECR3_Log(0, "connect " + gcE3Host + ":" + TRANSFORM(gnE3Port) + " zlyhal WSA=" + TRANSFORM(WSAGetLastError()))
    closesocket(lnSock)
    WSACleanup()
    RETURN -3
ENDIF
gnE3Sock = lnSock
ECR3_Log(1, "pripojene " + gcE3Host + ":" + TRANSFORM(gnE3Port))
RETURN 0
ENDFUNC

FUNCTION ECR3_Close
IF gnE3Sock > 0
    closesocket(gnE3Sock)
    gnE3Sock = 0
    WSACleanup()
    ECR3_Log(1, "odpojene")
ENDIF
RETURN .T.
ENDFUNC

FUNCTION ECR3_Len4
LPARAMETERS tnLen
RETURN CHR(MOD(INT(tnLen / 16777216), 256)) + CHR(MOD(INT(tnLen / 65536), 256)) + CHR(MOD(INT(tnLen / 256), 256)) + CHR(MOD(tnLen, 256))
ENDFUNC

FUNCTION ECR3_LenVal
LPARAMETERS tc4
RETURN ASC(SUBSTR(tc4, 1, 1)) * 16777216 + ASC(SUBSTR(tc4, 2, 1)) * 65536 + ASC(SUBSTR(tc4, 3, 1)) * 256 + ASC(SUBSTR(tc4, 4, 1))
ENDFUNC

FUNCTION ECR3_RecvN
LPARAMETERS tnN
LOCAL lcAll, lnNeed, lcPart, lnGot, lnAvail, lnStart, lnIo
lcAll = ""
lnStart = SECONDS()
DO WHILE LEN(lcAll) < tnN
    lnAvail = 0
    lnIo = ioctlsocket(gnE3Sock, 1074030207, @lnAvail)
    IF lnIo != 0
        RETURN ""
    ENDIF
    IF lnAvail > 0
        lnNeed = tnN - LEN(lcAll)
        IF lnNeed > lnAvail
            lnNeed = lnAvail
        ENDIF
        lcPart = REPLICATE(CHR(0), lnNeed)
        lnGot = recv(gnE3Sock, @lcPart, lnNeed, 0)
        IF lnGot <= 0
            ECR3_Log(0, "recv got=" + TRANSFORM(lnGot) + " wsa=" + TRANSFORM(WSAGetLastError()))
            RETURN ""
        ENDIF
        lcAll = lcAll + LEFT(lcPart, lnGot)
    ELSE
        IF (SECONDS() - lnStart) > gnE3Timeout
            ECR3_Log(0, "timeout po " + TRANSFORM(gnE3Timeout) + "s, mam " + TRANSFORM(LEN(lcAll)) + "/" + TRANSFORM(tnN))
            RETURN ""
        ENDIF
        ECR3_Sleep(20)
    ENDIF
ENDDO
RETURN lcAll
ENDFUNC

FUNCTION ECR3_Exchange
LPARAMETERS tcJson
LOCAL lcFrame, lnSent, lcHead, lnLen, lcBody
IF ECR3_Open() != 0
    gcE3LastJson = ""
    RETURN ""
ENDIF
lcFrame = ECR3_Len4(LEN(tcJson)) + tcJson
lnSent = send(gnE3Sock, @lcFrame, LEN(lcFrame), 0)
IF lnSent != LEN(lcFrame)
    ECR3_Log(0, "send() " + TRANSFORM(lnSent) + "/" + TRANSFORM(LEN(lcFrame)))
    ECR3_Close()
    gcE3LastJson = ""
    RETURN ""
ENDIF
*~ ciastka bola odoslana do POS -> zelena (progress hook, pozri ECR3_OnProgress)
ECR3_OnProgress("POS_ODOSLANE")
lcHead = ECR3_RecvN(4)
IF LEN(lcHead) != 4
    ECR3_Log(0, "timeout pri citani dlzky odpovede")
    ECR3_Close()
    gcE3LastJson = ""
    RETURN ""
ENDIF
lnLen = ECR3_LenVal(lcHead)
IF lnLen <= 0 OR lnLen > 1000000
    ECR3_Log(0, "neplatna dlzka odpovede " + TRANSFORM(lnLen))
    ECR3_Close()
    gcE3LastJson = ""
    RETURN ""
ENDIF
lcBody = ECR3_RecvN(lnLen)
ECR3_Close()
gcE3LastJson = lcBody
IF LEN(lcBody) != lnLen
    ECR3_Log(0, "ne uplna odpoved " + TRANSFORM(LEN(lcBody)) + "/" + TRANSFORM(lnLen))
    RETURN ""
ENDIF
RETURN lcBody
ENDFUNC

* ---------------------------------------------------------------------
* JSON - tvorba pozadaviek (vsetky hodnoty su ASCII)
* ---------------------------------------------------------------------
FUNCTION ECR3_Num
LPARAMETERS tnAmount
RETURN CHRTRAN(LTRIM(STR(tnAmount, 18, 2)), ",", ".")
ENDFUNC

FUNCTION ECR3_ReqId
gnE3ReqId = gnE3ReqId + 1
RETURN TRANSFORM(gnE3ReqId)
ENDFUNC

FUNCTION ECR3_NextEcr
LPARAMETERS tcExplicit
LOCAL lcEcr
IF VARTYPE(tcExplicit) = "C" AND !EMPTY(tcExplicit)
    RETURN LEFT(ALLTRIM(tcExplicit), 8)
ENDIF
gnE3Ecr = gnE3Ecr + 1
IF gnE3Ecr > 99999999
    gnE3Ecr = 1
ENDIF
lcEcr = TRANSFORM(gnE3Ecr)
TRY
    WritePrivStr("ECR3", "LastEcr", lcEcr, CURDIR() + "TRP-EU.ini")
CATCH
ENDTRY
RETURN lcEcr
ENDFUNC

FUNCTION ECR3_Header
LPARAMETERS tcReqId
RETURN '{"header":{"requestID":"' + tcReqId + '","version":"' + gcE3Version + '"},'
ENDFUNC

FUNCTION ECR3_Options
RETURN '"options":{"language":"' + gcE3Language + '","print":' + IIF(INLIST(gcE3PrintOn, "terminal", "both"), "true", "false") + '},'
ENDFUNC

FUNCTION ECR3_ReqSale
LPARAMETERS tnAmount, tcEcr, tcReqId
LOCAL lc
lc = ECR3_Header(tcReqId)
lc = lc + '"request":{"financial":{"amounts":{"base":' + ECR3_Num(tnAmount) + ',"currencyCode":"' + gcE3Currency + '"},'
lc = lc + '"id":{"ecr":"' + tcEcr + '"},'
lc = lc + ECR3_Options()
lc = lc + '"transaction":"sale"}}}'
RETURN lc
ENDFUNC

FUNCTION ECR3_ReqRefund
LPARAMETERS tnAmount, tcEcr, tcReqId
LOCAL lc
lc = ECR3_Header(tcReqId)
lc = lc + '"request":{"financial":{"amounts":{"base":' + ECR3_Num(tnAmount) + ',"currencyCode":"' + gcE3Currency + '"},'
lc = lc + '"id":{"ecr":"' + tcEcr + '"},'
lc = lc + ECR3_Options()
lc = lc + '"transaction":"refund"}}}'
RETURN lc
ENDFUNC

FUNCTION ECR3_ReqVoid
LPARAMETERS tcEcr, tcReqId
LOCAL lc
lc = ECR3_Header(tcReqId)
lc = lc + '"request":{"financial":{"id":{"ecr":"' + tcEcr + '"},'
lc = lc + ECR3_Options()
lc = lc + '"transaction":"void"}}}'
RETURN lc
ENDFUNC

FUNCTION ECR3_ReqStatus
LPARAMETERS tcReqId
RETURN ECR3_Header(tcReqId) + '"request":{"status":{}}}'
ENDFUNC

FUNCTION ECR3_ReqSettlement
LPARAMETERS tcReqId
LOCAL lc
lc = ECR3_Header(tcReqId)
lc = lc + '"request":{"financial":{' + ECR3_Options() + '"transaction":"settlement"}}}'
RETURN lc
ENDFUNC

* ---------------------------------------------------------------------
* JSON - minimalny parser do plochej mapy (bez externych zavislosti)
* ---------------------------------------------------------------------
FUNCTION ECR3_SkipWS
DO WHILE gnE3Pos <= LEN(gcE3Buf)
    IF INLIST(SUBSTR(gcE3Buf, gnE3Pos, 1), " ", CHR(9), CHR(10), CHR(13))
        gnE3Pos = gnE3Pos + 1
    ELSE
        EXIT
    ENDIF
ENDDO
RETURN
ENDFUNC

FUNCTION ECR3_Add
LPARAMETERS tcPath, tcVal, tcType
gnE3JCount = gnE3JCount + 1
IF gnE3JCount > ALEN(gaE3J, 1)
    RETURN
ENDIF
gaE3J[gnE3JCount, 1] = tcPath
gaE3J[gnE3JCount, 2] = tcVal
gaE3J[gnE3JCount, 3] = tcType
RETURN
ENDFUNC

FUNCTION ECR3_PStr
PRIVATE lcOut, lcC, lnCode
lcOut = ""
gnE3Pos = gnE3Pos + 1
DO WHILE gnE3Pos <= LEN(gcE3Buf)
    lcC = SUBSTR(gcE3Buf, gnE3Pos, 1)
    gnE3Pos = gnE3Pos + 1
    IF lcC = '"'
        RETURN lcOut
    ENDIF
    IF lcC = "\"
        lcC = SUBSTR(gcE3Buf, gnE3Pos, 1)
        gnE3Pos = gnE3Pos + 1
        DO CASE
        CASE lcC = "n"
            lcC = CHR(10)
        CASE lcC = "r"
            lcC = CHR(13)
        CASE lcC = "t"
            lcC = CHR(9)
        CASE lcC = "u"
            lnCode = ECR3_Hex4(SUBSTR(gcE3Buf, gnE3Pos, 4))
            gnE3Pos = gnE3Pos + 4
            lcC = IIF(lnCode < 256, CHR(lnCode), "?")
        ENDCASE
    ENDIF
    lcOut = lcOut + lcC
ENDDO
RETURN lcOut
ENDFUNC

FUNCTION ECR3_Hex4
LPARAMETERS tcHex
LOCAL lnI, lnV, lcC
lnV = 0
FOR lnI = 1 TO 4
    lcC = UPPER(SUBSTR(tcHex, lnI, 1))
    lnV = lnV * 16 + IIF(ISDIGIT(lcC), VAL(lcC), ASC(lcC) - 55)
ENDFOR
RETURN lnV
ENDFUNC

FUNCTION ECR3_PAtom
PRIVATE lcOut, lcC
lcOut = ""
DO WHILE gnE3Pos <= LEN(gcE3Buf)
    lcC = SUBSTR(gcE3Buf, gnE3Pos, 1)
    IF INLIST(lcC, ",", "}", "]", " ", CHR(9), CHR(10), CHR(13))
        EXIT
    ENDIF
    lcOut = lcOut + lcC
    gnE3Pos = gnE3Pos + 1
ENDDO
RETURN lcOut
ENDFUNC

FUNCTION ECR3_PObj
LPARAMETERS tcPath
PRIVATE lcKey, lcChild, lcC
gnE3Pos = gnE3Pos + 1
DO WHILE gnE3Pos <= LEN(gcE3Buf)
    ECR3_SkipWS()
    lcC = SUBSTR(gcE3Buf, gnE3Pos, 1)
    IF lcC = "}"
        gnE3Pos = gnE3Pos + 1
        EXIT
    ENDIF
    IF lcC != '"'
        RETURN
    ENDIF
    lcKey = ECR3_PStr()
    ECR3_SkipWS()
    IF SUBSTR(gcE3Buf, gnE3Pos, 1) != ":"
        RETURN
    ENDIF
    gnE3Pos = gnE3Pos + 1
    lcChild = IIF(EMPTY(tcPath), lcKey, tcPath + "." + lcKey)
    ECR3_PVal(lcChild)
    ECR3_SkipWS()
    lcC = SUBSTR(gcE3Buf, gnE3Pos, 1)
    IF lcC = ","
        gnE3Pos = gnE3Pos + 1
        LOOP
    ENDIF
    IF lcC = "}"
        gnE3Pos = gnE3Pos + 1
        EXIT
    ENDIF
    RETURN
ENDDO
RETURN
ENDFUNC

FUNCTION ECR3_PArr
LPARAMETERS tcPath
PRIVATE lnI, lcC, lcChild
gnE3Pos = gnE3Pos + 1
lnI = 0
DO WHILE gnE3Pos <= LEN(gcE3Buf)
    ECR3_SkipWS()
    lcC = SUBSTR(gcE3Buf, gnE3Pos, 1)
    IF lcC = "]"
        gnE3Pos = gnE3Pos + 1
        EXIT
    ENDIF
    lnI = lnI + 1
    lcChild = tcPath + "[" + TRANSFORM(lnI) + "]"
    ECR3_PVal(lcChild)
    ECR3_SkipWS()
    lcC = SUBSTR(gcE3Buf, gnE3Pos, 1)
    IF lcC = ","
        gnE3Pos = gnE3Pos + 1
        LOOP
    ENDIF
    IF lcC = "]"
        gnE3Pos = gnE3Pos + 1
        EXIT
    ENDIF
    RETURN
ENDDO
ECR3_Add(tcPath + ".count", TRANSFORM(lnI), "N")
RETURN
ENDFUNC

FUNCTION ECR3_PVal
LPARAMETERS tcPath
PRIVATE lcC, lcV
ECR3_SkipWS()
lcC = SUBSTR(gcE3Buf, gnE3Pos, 1)
DO CASE
CASE lcC = "{"
    ECR3_PObj(tcPath)
CASE lcC = "["
    ECR3_PArr(tcPath)
CASE lcC = '"'
    lcV = ECR3_PStr()
    ECR3_Add(tcPath, lcV, "S")
OTHERWISE
    lcV = ECR3_PAtom()
    ECR3_Add(tcPath, lcV, "N")
ENDCASE
RETURN
ENDFUNC

FUNCTION ECR3_JsonParse
LPARAMETERS tcJson
gcE3Buf = tcJson
gnE3Pos = 1
gnE3JCount = 0
ECR3_PVal("")
RETURN gnE3JCount
ENDFUNC

FUNCTION ECR3_JGet
LPARAMETERS tcPath
LOCAL lnI
FOR lnI = 1 TO gnE3JCount
    IF gaE3J[lnI, 1] == tcPath
        RETURN gaE3J[lnI, 2]
    ENDIF
ENDFOR
RETURN ""
ENDFUNC

* ---------------------------------------------------------------------
* Verejne API
* ---------------------------------------------------------------------
FUNCTION ECR3_Do
LPARAMETERS tcJson, tcLabel, tcEcr
LOCAL lcResp, lcTx, lcEcr
ECR3_EnsureInit()
gcE3Receipt = ""
*~ OK tlacidlo sa deaktivuje hned po kliku (goE3Form nastavi Do() pred Pay/Refund)
IF glE3Enabled
    ECR3_SetOkEnabled(.F.)
ENDIF
lcEcr = IIF(VARTYPE(tcEcr) = "C", tcEcr, "")
IF !glE3Enabled
    ECR3_JsonParse("")
    gcE3LastJson = ""
    glE3PendingVoid = .F.
    ECR3_Log(1, tcLabel + " preskocene - POS vypnuty v konfiguracii (Enabled=0)")
    RETURN .T.
ENDIF
lcResp = ECR3_Exchange(tcJson)
IF LEN(lcResp) = 0
    ECR3_JsonParse("")
    *~ bez odpovede je vysledok neisty (ECR3 nema automaticke storno) ->
    *~ nechame priznak, aby sa dalo ponuknut void poslednej platby
    IF INLIST(LEFT(UPPER(tcLabel), 4), "SALE", "REFU", "VOID")
        glE3PendingVoid = .T.
        gcE3LastPaymentEcr = IIF(!EMPTY(lcEcr), lcEcr, TRANSFORM(gnE3Ecr))
        ECR3_Log(0, "bez odpovede - platba moze byt autorizovana, ecr=" + gcE3LastPaymentEcr)
    ENDIF
    ECR3_SetOkEnabled(.T.)
    RETURN .F.
ENDIF
ECR3_JsonParse(lcResp)
ECR3_Log(1, tcLabel + " result=" + ECR3_JGet("response.financial.result.code") ;
      + " auth=" + ECR3_JGet("response.financial.id.authorization"))
lcTx = LOWER(ECR3_JGet("response.financial.transaction"))
DO CASE
CASE INLIST(lcTx, "sale", "refund")
    IF ECR3_IsApproved()
        glE3PendingVoid = .T.
        gcE3LastPaymentEcr = IIF(!EMPTY(lcEcr), lcEcr, ECR3_JGet("response.financial.id.ecr"))
    ELSE
        glE3PendingVoid = .F.
    ENDIF
CASE lcTx = "void" AND ECR3_IsApproved()
    glE3PendingVoid = .F.
ENDCASE
IF !ECR3_IsApproved()
    ECR3_SetOkEnabled(.T.)
ENDIF
*~ priprava potvrdenia pre fiškalný bloèek (len schválené finanèné transakcie)
IF ECR3_PrintOnReceipt() AND ECR3_IsApproved() AND INLIST(lcTx, "sale", "refund", "void")
    gcE3Receipt = ECR3_BuildReceiptText()
    ECR3_Log(1, "potvrdenie na blocek pripravene (" + TRANSFORM(LEN(gcE3Receipt)) + " B)")
ENDIF
RETURN .T.
ENDFUNC

FUNCTION ECR3_Pay
LPARAMETERS tnAmount, tcEcr
LOCAL lcEcr, lcReq
ECR3_EnsureInit()
lcEcr = ECR3_NextEcr(tcEcr)
lcReq = ECR3_ReqId()
RETURN ECR3_Do(ECR3_ReqSale(tnAmount, lcEcr, lcReq), "SALE " + lcEcr, lcEcr)
ENDFUNC

FUNCTION ECR3_Refund
LPARAMETERS tnAmount, tcEcr
LOCAL lcEcr, lcReq
ECR3_EnsureInit()
lcEcr = ECR3_NextEcr(tcEcr)
lcReq = ECR3_ReqId()
RETURN ECR3_Do(ECR3_ReqRefund(tnAmount, lcEcr, lcReq), "REFUND " + lcEcr, lcEcr)
ENDFUNC

FUNCTION ECR3_Void
LPARAMETERS tcEcr
LOCAL lcEcr, lcReq
ECR3_EnsureInit()
lcEcr = IIF(VARTYPE(tcEcr) = "C" AND !EMPTY(tcEcr), LEFT(ALLTRIM(tcEcr), 8), TRANSFORM(gnE3Ecr))
lcReq = ECR3_ReqId()
RETURN ECR3_Do(ECR3_ReqVoid(lcEcr, lcReq), "VOID " + lcEcr, lcEcr)
ENDFUNC

FUNCTION ECR3_Status
LOCAL lcReq
ECR3_EnsureInit()
lcReq = ECR3_ReqId()
RETURN ECR3_Do(ECR3_ReqStatus(lcReq), "STATUS")
ENDFUNC

FUNCTION ECR3_Settlement
LOCAL lcReq
ECR3_EnsureInit()
lcReq = ECR3_ReqId()
RETURN ECR3_Do(ECR3_ReqSettlement(lcReq), "SETTLEMENT")
ENDFUNC

* ---------------------------------------------------------------------
* Konfiguracne prepinace
* ---------------------------------------------------------------------
FUNCTION ECR3_EnsureInit
IF VARTYPE(gcE3Version) != "C"
    ECR3_Init()
ENDIF
RETURN .T.
ENDFUNC

FUNCTION ECR3_Enabled
ECR3_EnsureInit()
RETURN glE3Enabled
ENDFUNC

FUNCTION ECR3_PrintOn
ECR3_EnsureInit()
RETURN gcE3PrintOn
ENDFUNC

FUNCTION ECR3_PrintOnReceipt
ECR3_EnsureInit()
RETURN INLIST(gcE3PrintOn, "receipt", "both")
ENDFUNC

FUNCTION ECR3_PrintOnTerminal
ECR3_EnsureInit()
RETURN INLIST(gcE3PrintOn, "terminal", "both")
ENDFUNC

FUNCTION ECR3_PrintOnBoth
ECR3_EnsureInit()
RETURN (gcE3PrintOn = "both")
ENDFUNC

FUNCTION ECR3_WasSkipped
RETURN (VARTYPE(glE3Enabled) = "L" AND !glE3Enabled)
ENDFUNC

* ---------------------------------------------------------------------
* Potvrdenie o platbe pre fiškalný bloèek (eKasa PrintReceipt footer)
* Formát riadkov zodpovedá lcFooter v TlacBlok(): CHR(13)+CHR(10) = CR+LF.
* Vypíše sa jednorazovo cez ECR3_TakeReceiptText(), aby sa neopakovalo
* na storne ani na ïalšom bloèku.
* ---------------------------------------------------------------------
FUNCTION ECR3_BuildReceiptText
LOCAL lc, lnI, lnCnt, lcLn, lcTx
lc = ""
lc = lc + "--- PLATBA KARTOU ---" + CHR(13) + CHR(10)
lc = lc + "Vysledok: " + LEFT(ECR3_ResultCode(), 24) + CHR(13) + CHR(10)
lc = lc + "Suma: " + ALLTRIM(ECR3_JGet("response.financial.amounts.total")) ;
    + " " + ECR3_JGet("response.financial.amounts.currencyCode") + CHR(13) + CHR(10)
lc = lc + "Karta: " + ECR3_Pan() + CHR(13) + CHR(10)
lcTx = ECR3_JGet("response.financial.id.card.name")
IF !EMPTY(lcTx)
    lc = lc + "Typ: " + LEFT(lcTx, 24) + CHR(13) + CHR(10)
ENDIF
lc = lc + "Autorizacia: " + ECR3_AuthCode() + CHR(13) + CHR(10)
lc = lc + "Terminal: " + ECR3_Terminal() + CHR(13) + CHR(10)
lc = lc + "Doklad: " + ECR3_Invoice() + CHR(13) + CHR(10)
lc = lc + "Batch: " + ECR3_JGet("response.financial.id.batch") + CHR(13) + CHR(10)
lc = lc + "ECR: " + ECR3_JGet("response.financial.id.ecr") + CHR(13) + CHR(10)
lc = lc + "Datum: " + ECR3_JGet("response.financial.dateTime") + CHR(13) + CHR(10)
*~ texty dodane terminalom (hlavicka + pata úètenky)
lnCnt = VAL(ECR3_JGet("response.financial.texts.header.count"))
FOR lnI = 1 TO lnCnt
    lcLn = ECR3_JGet("response.financial.texts.header[" + TRANSFORM(lnI) + "]")
    IF !EMPTY(lcLn)
        lc = lc + LEFT(lcLn, 40) + CHR(13) + CHR(10)
    ENDIF
ENDFOR
lnCnt = VAL(ECR3_JGet("response.financial.texts.footer.count"))
FOR lnI = 1 TO lnCnt
    lcLn = ECR3_JGet("response.financial.texts.footer[" + TRANSFORM(lnI) + "]")
    IF !EMPTY(lcLn)
        lc = lc + LEFT(lcLn, 40) + CHR(13) + CHR(10)
    ENDIF
ENDFOR
RETURN lc
ENDFUNC

FUNCTION ECR3_TakeReceiptText
LOCAL lc
IF !ECR3_PrintOnReceipt()
    RETURN ""
ENDIF
lc = gcE3Receipt
gcE3Receipt = ""
RETURN lc
ENDFUNC

* ---------------------------------------------------------------------
* Sledovanie poslednej autorizovanej platby - podklad pre VOID.
* ECR3 nema automaticke storno: ak po autorizacii zlyha fiskalna tlac,
* pokladnica musi vediet ponuknut zrusenie poslednej transakcie.
* void je mozny pre schvaleny sale AJ refund (len posledny v davke).
* ---------------------------------------------------------------------
FUNCTION ECR3_HasPendingVoid
ECR3_EnsureInit()
RETURN glE3PendingVoid
ENDFUNC

FUNCTION ECR3_ClearPendingVoid
ECR3_EnsureInit()
glE3PendingVoid = .F.
gcE3LastPaymentEcr = ""
RETURN .T.
ENDFUNC

FUNCTION ECR3_LastPaymentEcr
ECR3_EnsureInit()
RETURN gcE3LastPaymentEcr
ENDFUNC

FUNCTION ECR3_VoidLastPayment
LOCAL llOk
IF !ECR3_Enabled() OR !ECR3_HasPendingVoid()
    RETURN .F.
ENDIF
llOk = ECR3_Void(gcE3LastPaymentEcr)
IF llOk AND ECR3_IsApproved()
    RETURN .T.
ENDIF
RETURN .F.
ENDFUNC

*~ Volane z frmPlatba.Do() / frmStorno.Do() vo vetve chyby TlacBlok().
*~ tlSilent = .T. vynecha MESSAGEBOX (pre testy / pripadne automaticke storno).
FUNCTION ECR3_OfferVoidOnPrintFailure
LPARAMETERS tlSilent
LOCAL lnAnswer, llOk, lcEcr
ECR3_EnsureInit()
= ECR3_TakeReceiptText()
lcEcr = gcE3LastPaymentEcr
IF !glE3Enabled OR !glE3PendingVoid
    RETURN .F.
ENDIF
IF tlSilent != .T.
    lnAnswer = MESSAGEBOX("Tlac fiškalneho bloku zlyhala, platba kartou vsak uz bola autorizovana." ;
        + CHR(13) + CHR(10) + "Chcete stornovat poslednu platbu na POS terminali?", ;
        MB_YESNO + MB_ICONQUESTION + MB_DEFBUTTON1, ERRORTITLE)
    IF lnAnswer != 6
        ECR3_Log(0, "void po chybe tlace odmietnuty obsluhou - nutna rucna kontrola terminalu")
        RETURN .F.
    ENDIF
ENDIF
llOk = ECR3_VoidLastPayment()
IF tlSilent != .T.
    IF llOk
        MESSAGEBOX("Posledna platba na terminali bola stornovana.", ;
            MB_OK + MB_ICONINFORMATION, ERRORTITLE)
    ELSE
        MESSAGEBOX("Storno sa nepodarilo: " + ECR3_ResultCode() + " " + ECR3_Message() ;
            + CHR(13) + CHR(10) + "Skontrolujte stav terminalu rucne!", ;
            MB_OK + MB_ICONSTOP, ERRORTITLE)
    ENDIF
ENDIF
IF llOk
    ECR3_Log(1, "void po chybe tlace OK ecr=" + lcEcr)
ELSE
    ECR3_Log(0, "void po chybe tlace ZLYHAL ecr=" + lcEcr + " kod=" + ECR3_ResultCode())
ENDIF
RETURN llOk
ENDFUNC

FUNCTION ECR3_ResultCode
RETURN ECR3_JGet("response.financial.result.code")
ENDFUNC

FUNCTION ECR3_StatusText
RETURN ECR3_JGet("response.status.code")
ENDFUNC

FUNCTION ECR3_IsApproved
IF ECR3_WasSkipped()
    RETURN .T.
ENDIF
RETURN INLIST(UPPER(ECR3_ResultCode()), "APPROVED", "PARTIALLYAPPROVED", "PURCHASEONLYAPPROVED")
ENDFUNC

FUNCTION ECR3_HasResponse
RETURN LEN(gcE3LastJson) > 0
ENDFUNC

FUNCTION ECR3_AuthCode
RETURN ECR3_JGet("response.financial.id.authorization")
ENDFUNC

FUNCTION ECR3_Pan
RETURN ECR3_JGet("response.financial.id.card.pan")
ENDFUNC

FUNCTION ECR3_Terminal
RETURN ECR3_JGet("response.financial.id.terminal")
ENDFUNC

FUNCTION ECR3_Invoice
RETURN ECR3_JGet("response.financial.id.invoice")
ENDFUNC

FUNCTION ECR3_Total
RETURN VAL(CHRTRAN(ECR3_JGet("response.financial.amounts.total"), ",", "."))
ENDFUNC

FUNCTION ECR3_Message
RETURN ECR3_JGet("response.financial.result.message")
ENDFUNC

* =====================================================================
* Indikacia priebehu platby cez POS
* Pole txtPosStav sa vytvori AUTOMATICKY za behu (AddObject) - NIE JE
* potrebny ziadny zasah do binarnych .vcx / VFP IDE okrem volani v Do().
* tcStav:    POS_PLATBA | POS_ODOSLANE | POS_ZAPLATENE | POS_ZAMIETNUTE |
*            POS_CHYBA | SKRYT (prazdne)
* tcKontext: "PLATBA" (predvolene) | "VRATENIE"  (pre frmStorno)
* =====================================================================
FUNCTION ECR3_SetIndicator
LPARAMETERS toForm, tcStav, tcKontext
LOCAL lcK, lcText, lnBack, lnFore, llVisible, llBold, lnTop, lnLeft, lnWidth
IF VARTYPE(toForm) != "O"
    RETURN .F.
ENDIF
lcK = IIF(VARTYPE(tcKontext) = "C" AND UPPER(ALLTRIM(tcKontext)) = "VRATENIE", "V", "P")
IF !PEMSTATUS(toForm, "txtPosStav", 5)
    *~ adaptivne umiestnenie podla sirky formu:
    *~   frmPlatba 475x435 -> Top 360, Left 127, Width 220
    *~   frmStorno  243x400 -> Top 318, Left   9, Width 223
    lnTop   = IIF(toForm.Width >= 400, 360, 318)
    lnLeft  = IIF(toForm.Width >= 400, 127, 9)
    lnWidth = IIF(toForm.Width >= 400, 220, 223)
    toForm.AddObject("txtPosStav", "TextBox")
    IF !PEMSTATUS(toForm, "txtPosStav", 5)
        RETURN .F.
    ENDIF
    WITH toForm.txtPosStav
        .Top        = lnTop
        .Left       = lnLeft
        .Width      = lnWidth
        .Height     = 23
        .Enabled    = .F.
        .BorderStyle = 1
        .Alignment  = 2
        .FontSize   = 10
        .Visible    = .F.
    ENDWITH
ENDIF

DO CASE
CASE tcStav = "POS_PLATBA"
    lcText = IIF(lcK = "V", "POS vrátenie", "POS platba")
    lnBack = RGB(240,240,240)
    lnFore = RGB(110,110,110)
    llVisible = .T.
    llBold = .F.
CASE tcStav = "POS_ODOSLANE"
    lcText = IIF(lcK = "V", "POS vrátenie", "POS platba")
    lnBack = RGB(198,239,206)
    lnFore = RGB(0,96,0)
    llVisible = .T.
    llBold = .T.
CASE tcStav = "POS_ZAPLATENE"
    lcText = IIF(lcK = "V", "POS vrátené", "POS zaplatené")
    lnBack = RGB(198,239,206)
    lnFore = RGB(0,96,0)
    llVisible = .T.
    llBold = .T.
CASE tcStav = "POS_ZAMIETNUTE"
    lcText = IIF(lcK = "V", "Zamietnuté POS vrátenie", "Zamietnutá POS platba")
    lnBack = RGB(255,235,156)
    lnFore = RGB(120,80,0)
    llVisible = .T.
    llBold = .T.
CASE tcStav = "POS_CHYBA"
    lcText = IIF(lcK = "V", "Chyba POS vrátenia", "Chyba POS platby")
    lnBack = RGB(255,199,206)
    lnFore = RGB(140,0,0)
    llVisible = .T.
    llBold = .T.
OTHERWISE
    lcText = ""
    lnBack = RGB(240,240,240)
    lnFore = RGB(0,0,0)
    llVisible = .F.
    llBold = .F.
ENDCASE

WITH toForm.txtPosStav
    .Value             = lcText
    .BackColor         = lnBack
    .ForeColor         = lnFore
    .DisabledBackColor = lnBack
    .DisabledForeColor = lnFore
    .FontBold          = llBold
    .Visible           = llVisible
ENDWITH
RETURN .T.
ENDFUNC

*~ Vynutenie prekreslenia pred blokujucim socketom (VFP inak neprekresli)
FUNCTION ECR3_Repaint
LPARAMETERS toForm
IF VARTYPE(toForm) = "O"
    toForm.Refresh()
ENDIF
= INKEY(0.05)
RETURN .T.
ENDFUNC

*~ Progress hook volany z ECR3_Exchange() po uspesnom send().
*~ goE3Form a gcE3Kontext nastavi Do() pred volanim ECR3_Pay/Refund/Void.
FUNCTION ECR3_OnProgress
LPARAMETERS tcKod
IF VARTYPE(goE3Form) = "O"
    ECR3_SetIndicator(goE3Form, tcKod, IIF(VARTYPE(gcE3Kontext) = "C", gcE3Kontext, "PLATBA"))
    ECR3_Repaint(goE3Form)
ENDIF
RETURN .T.
ENDFUNC

*~ Aktivacia/deaktivacia tlacidla OK na formulari, ktory spustil POS transakciu.
*~ Pouziva goE3Form (nastavuje ho Patch A/C); bez formu je to no-op.
FUNCTION ECR3_SetOkEnabled
LPARAMETERS tlEnabled
IF VARTYPE(tlEnabled) != "L"
    tlEnabled = .T.
ENDIF
IF VARTYPE(goE3Form) = "O" AND PEMSTATUS(goE3Form, "cntOK", 5)
    goE3Form.cntOK.Enabled = tlEnabled
ENDIF
RETURN tlEnabled
ENDFUNC
