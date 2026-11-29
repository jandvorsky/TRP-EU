_SCREEN.WINDOWSTATE = 2
#INCLUDE "INCLUDE\KONSTANTY.H"

*~ Deklaruje DLL, slúžiace pre èítanie/zápis do INI súborov
DECLARE INTEGER GetPrivateProfileString IN Win32API  AS GetPrivStr ;
  String cSection, String cKey, String cDefault, String @cBuffer, ;
  Integer nBufferSize, String cINIFile

DECLARE INTEGER WritePrivateProfileString IN Win32API AS WritePrivStr ;
  String cSection, String cKey, String cValue, String cINIFile

*~ Deklaruje DLL, slúžiace pre èítanie/zápis do systémových registrov
DECLARE Integer RegOpenKeyEx IN Win32API ;
  Integer nKey, String @cSubKey, Integer nReserved,;
  Integer nAccessMask, Integer @nResult

DECLARE Integer RegQueryValueEx IN Win32API ;
  Integer nKey, String cValueName, Integer nReserved,;
  Integer @nType, String @cBuffer, Integer @nBufferSize

DECLARE Integer RegCloseKey IN Win32API ;
  Integer nKey

*~ Deklaruje DLL pre Windows 3.1 API funkciu GetProfileString
DECLARE INTEGER GetProfileString IN Win32API AS GetProStr ;
  String cSection, String cKey, String cDefault, ;
  String @cBuffer, Integer nBufferSize

*~ Deklaracia pre pozastavenie vykonavania programu
Declare Sleep in win32api integer


CLEAR

*~ deaktivuje project manager
DEACTIVATE WINDOW "Project Manager"

PUBLIC oApp
oApp = NEWOBJECT("Pokladna","Main")
IF TYPE('oApp') = "O"
    oApp.Do()
ENDIF

*~ ak je DEBUGMODE a je deaktivovaný project manager, aktivuje ho
IF DEBUGMODE .AND. WEXIST("Project Manager")
	ACTIVATE WINDOW "Project Manager"
ENDIF	
	
CLEAR DLLS
RELEASE ALL EXTENDED
CLEAR ALL
