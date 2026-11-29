*~ Includované súbory
#INCLUDE "FOXPRO.H"

#DEFINE NAZOVAPP		"TRP-EU"
#DEFINE MAINWIND		"frmPokladna"
#DEFINE DEBUGMODE		.F.
#DEFINE FMENABLED		.F.
#DEFINE DISPLAYENABLED	.F.
#DEFINE INIFILE			"TRP-EU.ini"
#DEFINE SPLASHDELAY		3
#DEFINE AUTOR			"Ing. Ján Dvorskı"
#DEFINE ORGANIZACIA		""
#DEFINE COPYRIGHT		"Copyright ©  Ing. Ján Dvorskı 2026"
#DEFINE VERZIA			"Verzia: 7.0.9.10"
#DEFINE SUPPORTEMAIL	"jan.dvorsky@outlook.sk"
#DEFINE ZLEHESLO		3
#DEFINE MINDLZKAHESLA	5
#DEFINE SYNCHSEC		5

#DEFINE DISPLAYROWTIMEOUT		0.15
#DEFINE DISPLAYWAIT				5

*~ odkazy na ID v èíselníkoch
#DEFINE	IDMENY_USD			1	&& ID USD v èíselníku mien
#DEFINE	IDMENY_EUR			2	&& ID EUR v èíselníku mien
#DEFINE	IDMENY_CHF			3	&& ID CHF v èíselníku mien
#DEFINE	IDMENY_SKK			4	&& ID SKK v èíselníku mien
#DEFINE	IDMENY_JPY			6	&& ID JPY v èíselníku mien
#DEFINE	IDMENY_CZK			7	&& ID CZK v èíselníku mien
#DEFINE	IDMENY_CAD			11	&& ID CAD v èíselníku mien
#DEFINE	IDMENY_GBP			15	&& ID GBP v èíselníku mien

*~ id platidiel vo FM
#DEFINE FM_CASH_EUR     1
#DEFINE FM_POS			2
#DEFINE FM_CASH_GBP		3
#DEFINE FM_CASH_USD		4   && id USD pre platidlo vo FM
#DEFINE FM_CASH_CZK		5
#DEFINE FM_CASH_CHF     6
#DEFINE FM_CASH_CAD		7
#DEFINE FM_CASH_JPY		8
#DEFINE FM_CASH_SKK     9
#DEFINE FM_FOODVOUCHER	10
#DEFINE	FM_CHECK		11

*~ navratove hodnoty pre pracu s FM4000
#DEFINE FM_OK				0
#DEFINE FM_INPROGRESS		1000
#DEFINE FM_BADUSING			8000
#DEFINE FM_ERROR			9000
#DEFINE FM_ERRORPORT		9001
#DEFINE FM_ERRORCONNECT		9002
#DEFINE FM_ERRORPRINTER		9003
#DEFINE FM_ERRORPRINTRECEIPT	9004
#DEFINE FM_ERRORSTATUS		9005
#DEFINE FM_ERRORNEEDDC		9006
#DEFINE FM_ERRORDCEXISTS	9007
#DEFINE FM_ERRORPRINTERBUSY	9008
#DEFINE FM_ERRORDISPLAYBUSY	9009
#DEFINE FM_ERRORWAITONKEY	9010
#DEFINE FM_ERRORNEEDSERVICE	9011
#DEFINE FM_ERRORUNFINISHED	9012
#DEFINE FM_ERRORCONFIG		9013

*~ typ platby
#DEFINE FM_PLATBA_CASH		1
#DEFINE FM_PLATBA_POS		2
#DEFINE FM_PLATBA_VOUCHER	3

*~ konštanty pre tlaè bloku fiškálnym modulom
#DEFINE	FMBLOKFILE 		"fm\blok.txt"
#DEFINE	FMINFOFILE 		"info.txt"
#DEFINE	FMHLAVICKA 		CHR(27) + "b"
#DEFINE	FMSUMA 			CHR(27) + "k"
#DEFINE	FMDAN1 			CHR(27) + "1"
#DEFINE	FMDAN2 			CHR(27) + "2"
#DEFINE	FMDAN3 			CHR(27) + "3"
#DEFINE	FMDANZAP1		CHR(27) + "4"
#DEFINE	FMDANZAP2		CHR(27) + "5"
#DEFINE	FMDANZAP3		CHR(27) + "6"
#DEFINE	FMKONIEC 		CHR(27) + "e"
#DEFINE	FMUZAVIERDEN	CHR(27) + "d"
#DEFINE	FMUZAVIERPRIEB	CHR(27) + "x"
#DEFINE	FMUZAVIERMES	CHR(27) + "m"
#DEFINE	FMUZAVIERROC	CHR(27) + "y"
#DEFINE	FMUZAVIERDENK	CHR(27) + "D"
#DEFINE	FMUZAVIERMESK	CHR(27) + "M"
#DEFINE	FMUZAVIERROCK	CHR(27) + "Y"
#DEFINE	FMKOPIABLOK		CHR(27) + "c"
#DEFINE	FMNEDAN			CHR(27) + "n"
#DEFINE	FMOREZ			CHR(27) + "i"
#DEFINE	FMZASUVKA1		CHR(27) + 'F' + CHR(27) + 'p' + CHR(0) + CHR(20) + CHR(150) + CHR(3)
#DEFINE	FMZASUVKA2		CHR(27) + 'F' + CHR(27) + 'p' + CHR(1) + CHR(20) + CHR(150) + CHR(3)
*#DEFINE	FMZASUVKA2		CHR(27) + 'F' + CHR(27) + 'p' + CHR(0) + CHR(25) + CHR(10) + CHR(3)
#DEFINE CREDIT			"Credit card"
#DEFINE	EURZNAK			"EUR"
#DEFINE	CLEARDISP		CHR(12)
*~#DEFINE	HIDEDISPCURSOR	CHR(27) + "D"
#DEFINE	HIDEDISPCURSOR	CHR(31) + CHR(67) + CHR(0)

#DEFINE AERRORARRAY	7
#DEFINE CR			CHR(13)
#DEFINE FF			CHR(12)
#DEFINE LF			CHR(10)

*~ Windows Titles
#DEFINE ERRORTITLE          "Chyba"
#DEFINE MESSAGEBOXTITLE     "Upozornenie"

*~ Messagebox Messages
#DEFINE CONNECTERROR		"Vznikla chyba pri pokuse o spojenie na server, kontaktujte správcu!"
#DEFINE FILENOTEXIST		"Súbor neexistuje: "
#DEFINE CANNOTQUIT          "Nemono uzatvori Visual FoxPro z aplikácie."
#DEFINE ENTERADDMODE		"V tabu¾ke nie sú iadne záznamy."
#DEFINE SAVECHANGES			"Chceš uloi vykonané zmeny?"
#DEFINE TABLERULEFAIL		"Došlo k porušeniu overovacieho pravidla záznamu!"
#DEFINE METHOD 	    	    "Metóda: "
#DEFINE LINENUM				"Riadok: "
#DEFINE INFSAVED 	  	    "Informácie uloené."
#DEFINE INSERTTRIGFAIL	  	"Insert trigger zlyhal!"
#DEFINE UPDATETRIGFAIL  	"Update trigger zlyhal!"
#DEFINE DELETETRIGFAIL  	"Delete trigger zlyhal!"
#DEFINE DELETEREC	        "Ste presvedèenı, e chcete zmaza tento záznam?"
#DEFINE ADDNEWREC	        "Toto je poslednı záznam. Chcete prida novı záznam?"
#DEFINE ZLYLOGIN			"Zadal si nesprávne meno alebo heslo!"
#DEFINE ZLEZADANEHESLO		"Nesprávne zadané heslo!"
#DEFINE KRATKEHESLO			"Dåka hesla musí by min. " + ALLT(STR(MINDLZKAHESLA)) + IIF(MINDLZKAHESLA=1," znak!",IIF(MINDLZKAHESLA>4," znakov!"," znaky!"))
#DEFINE HESLOZMENENE		"Heslo bolo zmenené."
#DEFINE CHYBAZMENAHESLA		"Vznikla chyba pri pokuse o zmenu hesla!"
#DEFINE UZIVATELBEZSKUPINY	"Zadanı pouívatel nie je zaradenı do iadnej skupiny!"
#DEFINE PRISTUPZAMIETNUTY	"Zadanı pouívatel nemá právo pouívat tento program!"
#DEFINE VELKYVYDAJ			"Vıdavok je prekroèenı!"
#DEFINE TOVARNEEXISTUJE		"Poloka neexistuje!"
#DEFINE ODSTRANTOVAR		"Chceš odstráni poloku?"
#DEFINE ZRUSENEZLAVY		"Existujúce z¾avy budú odstránené!"
#DEFINE INIFAILED			"Súbor INI je porušenı alebo chıba!"
#DEFINE	ZRUSITBLOK			"Chceš zruši rozpracovanı blok?"
#DEFINE	ZLAVAPREKROCENA		"Z¾ava je príliš vysoká!"
#DEFINE	JEDNAZLAVA			"Len jedna z¾ava moe by definovaná!"
#DEFINE	ZLAVAEXIST			"Storno nie je moné vykona, ak existuje na bloku z¾ava!"
#DEFINE	ZADAJMENU			"Zadaj menu a sumu!"
#DEFINE	UZAVIERKAOK			"Uzavierka bola vykonaná."
#DEFINE	ERRORFILE			"Vıstupnı súbor sa nedá otvori alebo vytvori!"
#DEFINE EXPORTFAILED		"Export prerušenı, cie¾ovı adresár exportu je porušenı!"
#DEFINE EXPORTTABLEFAILED	"Export prerušenı, cie¾ové súbory exportu nie je moné otvori!"
#DEFINE	EXPORTUJEM			"Exportujem..."
#DEFINE	EXPORTOK			"Export bol vykonanı"
#DEFINE	VELKASUMA			"Mnostvo alebo suma boli prekroèené!"
#DEFINE	UZAVIERKADEN		"Chceš vykona dennú uzavierku?"
#DEFINE	UZAVIERKAPRIEB		"Chceš vykona priebenú uzavierku?"
#DEFINE	UZAVIERKAMES		"Chceš vykona mesaènú uzavierku?"
#DEFINE	UZAVIERKAROK		"Chceš vykona roènú uzavierku?"
#DEFINE	ROZPRACBLOK			"Rozpracovanı blok bude zrušenı!"
#DEFINE DATANOTFOUND		"Nenájdenı iadny záznam!"
#DEFINE DATUMVACSI			"Rozsah dátumov je neplatnı!"
#DEFINE APPBEGIN			"Aplikácia je spustená!"
#DEFINE ROZPISHOTREP		"Platba plat.kartou"
#DEFINE ZAKAZNIKPOVINNY		"Zadaj priezvisko zákazníka!"
#DEFINE MENOZAKAZPOVINNE	"Zadaj meno zákazníka!"
#DEFINE CISLETUPOVINNE		"Zadaj èíslo letu!"
#DEFINE PASPOVINNY			"Zadaj èíslo pasu zákazníka!"
#DEFINE TOVARNOTFOUND		"H¾adanı tovar nenájdenı!"
#DEFINE PREPOCITAVAMUDAJE	"Naèítavam údaje..."
#DEFINE PREDAJNABEZCENNIKA	"Predajòa nemá zadefinované iadne ceny!"
#DEFINE ZADAJINYDATUM		"Dátum nesmie by väèší ako dnešnı!"
#DEFINE ZADAJINYDATUMCAS	"Dátum a èas nesmie by väèší ako aktuálny!"
#DEFINE MENSISTAV			"Poadované mnostvo tovaru sa v predajni nenachádza!"
#DEFINE MENSISTAV2			"Poadované mnostvo bonusového tovaru sa v predajni nenachádza!"
#DEFINE STORNONOTDESTROY 	"Pre zrušenie storna musíš zruši všetky poloky bloku!"
#DEFINE STORNONOTEXIST		"Zadanı stornovanı blok je neplatnı!"
#DEFINE STORNOBLOKPOVINNE	"Zadaj èíslo stornovaného bloku!"
#DEFINE STORNOBLOKPOVINNE2	"Zadaj por.èíslo bloèku predchádzajúcej DÚ a por.èíslo bloèku nasledujúcej DÚ stornovaného bloku!"
#DEFINE ZADAJKURZ			"Zadaj kurz zahraniènej meny!"
#DEFINE BLOKNESPRAC			"Zaslanı blok systém nespracoval!"
#DEFINE KONTAKT				"Kontaktujte HW-SW podporu!"
#DEFINE	CRLF				CHR(10)+CHR(13)
#DEFINE NENAPLNKURZLISTOK	"Kurzovı lístok na dnešnı deò nie je naplnenı!"
#DEFINE POVINNEPOLOZKY  	"Všetky povinné poloky musia by definované!"
#DEFINE RIADULOZENY	 	 	"Riadok bol uloenı!"
#DEFINE RIADNEULOZENY 	 	"Pri vkladaní riadku vznikla chyba!"
#DEFINE POUZIPRIDAT 	 	"Pri vıbere konkrétnej hodnoty po kadom vybratí poui <Prida>!"
#DEFINE CISLOLETUERROR		"Neplatné oznaèenie èísla letu!"
#DEFINE DELETEREC	        "Ste presvedèenı, e chcete zmaza tento záznam?"

#DEFINE	FMFILENOTEXIST		"Riadiaci súbor fiskálneho modulu neexistuje!"
#DEFINE	FMERRORCISBLOK		"Èíslo bloku nesúhlasí s èíslom bloku fiskálneho modulu!"
#DEFINE FMERRORCISBLOK2		"Zaslanı blok fiskálny modul nespracoval!"
#DEFINE	FMPRNOFF			"Tlaèiareò je vypnutá!"

#DEFINE	FMVSTUPCISBLOK		"Bol bloèek korektne vytlaèenı s èíslom bloèku "

#DEFINE	TICTEKREADFAIL		"Palubnú vstupenku sa nepodarilo preèíta. Skús to znovu."
#DEFINE	DESTINNOTEXIST		"Preèítaná destinácia sa v systéme nenachádza."
#DEFINE NOTLICENCED			"Program nie je licencovnı." + CHR(13) + "Kontaktujte dodávate¾a."

#DEFINE FMBADUSING			"Chyba pouitia rozhrania fiškálnej tlaèiarne!"
#DEFINE FMINITPORTFAIL		"Nepodarilo sa inicializova port s pripojenou fiškálnou tlaèiaròou!"
#DEFINE FMCOMERROR			"Chyba pri komunikácií s fiškálnou tlaèiaròou!"
#DEFINE FMCLOSINGFAILED     "Chyba pri vykonávaní uzávierky!"
#DEFINE FMDCEXISTS			"Denná uzávierka u bola vykonaná!"
#DEFINE FMERRORPRINTER		"Chyba fiškálnej tlaèiarne!"
#DEFINE FMPRINTRECEIPT		"Chyba pri tlaèení bloèku!"
#DEFINE FMSTATUS			"Chyba stavu fiškálnej tlaèiarne!"
#DEFINE FMNEEDDC			"Treba vykona dennú uzávierku!"
#DEFINE FMPRINTERBUSY		"Fiškálna tlaèiareò je zaneprázdnená!"
#DEFINE FMDISPLAYBUSY		"Displej fiškálnej tlaèiarne je zaneprázdnenı!"
#DEFINE FMNEEDSERVICE 		"Fiškálna tlaèiareò vyaduje servisnı zásah!"
#DEFINE FMWAITONKEY			"Fiškálna tlaèiareò èaká na potvrdenie vo¾by!"
#define FMUNFINISHED		"Fiškálna tlaèiareò nedokonèila predchádzajúcu operáciu!"
#DEFINE FMCONFIGERROR 		"Chyba konfigurácie fiškálnej tlaèiarne!"
#DEFINE FMUNKNOWNERROR 		"Neznáma chyba fiškálnej tlaèiarne!"

#DEFINE KUPZLAVYTITLE		"Kupónová z¾ava."
#DEFINE KUPZLAVANIZKASUMA	"Na uplatnenie z¾avy je nutné zvıši cenu nákupu." 
#DEFINE	KUPZLAVAPRIDATTOVAR "Prajete si prida ïalší tovar?"
#DEFINE KUPZLAVAVRATITKUP	"Vráti kupón zákazníkovi."
#DEFINE KUPZLAVAPRIDANA		"Bola pridaná z¾ava."
#DEFINE ZLAVAAPLIKOVANA		"Bola aplikovaná z¾ava "
#DEFINE SELDEST				"Vyberte správnu destináciu."
#DEFINE SETDEST				"Zadajte destináciu!"
#DEFINE DESTNOTSET			"Nepodarilo sa nastavi zvolenú destiáciu."
#DEFINE WRONGCUSTDATA		"Údaje o zákazníkovi boli zle naèítané."
#DEFINE	READDATAAGAIN		"Skúste naèíta letenku znova."
	
*~ Názvy VFP toolbarov
#DEFINE TB_FORMDESIGNER_LOC  "Form Designer"
#DEFINE TB_STANDARD_LOC      "Standard"
#DEFINE TB_LAYOUT_LOC        "Layout"
#DEFINE TB_QUERY_LOC		 "Query Designer"
#DEFINE TB_VIEWDESIGNER_LOC  "View Designer"
#DEFINE TB_COLORPALETTE_LOC  "Color Palette"
#DEFINE TB_FORMCONTROLS_LOC  "Form Controls"
#DEFINE TB_DATADESIGNER_LOC  "Database Designer"
#DEFINE TB_REPODESIGNER_LOC  "Report Designer"
#DEFINE TB_REPOCONTROLS_LOC  "Report Controls"
#DEFINE TB_PRINTPREVIEW_LOC  "Print Preview"
#DEFINE WIN_COMMAND_LOC		 "Command"			&& Command Window

*~ Konštanty identifikujúce, ktorı trigger zlyhal, pou. pre AERROR() polke 5
#DEFINE INSERTTRIG  1
#DEFINE UPDATETRIG  2
#DEFINE DELETETRIG  3

*~ Konštanty pouité vo formulári indikujúce status tabu¾ky
#DEFINE FILE_OK		0
#DEFINE FILE_BOF	1
#DEFINE FILE_EOF	2
#DEFINE FILE_CANCEL	3

*~ Konštanty pouité na èítanie systémovıch registrov
#DEFINE HKEY_LOCAL_MACHINE      -2147483646  
#DEFINE KEY_SHARED_TOOLS_LOCATION  "Software\Microsoft\Shared Tools Location"
#DEFINE KEY_NTCURRENTVERSION    "Software\Microsoft\Windows NT\CurrentVersion"
#DEFINE KEY_WIN4CURRENTVERSION    "Software\Microsoft\Windows\CurrentVersion"
#DEFINE KEY_QUERY_VALUE        1
#DEFINE ERROR_SUCCESS        0


*~ Typy poloziek v blocku
#DEFINE FM_ITEM_TYPE_PAY				0
#DEFINE FM_ITEM_TYPE_RETURN				1
#DEFINE FM_ITEM_TYPE_DISCOUNT			2
#DEFINE FM_ITEM_TYPE_NEGATIVE			3
#DEFINE FM_ITEM_TYPE_CANCEL				4
#DEFINE FM_ITEM_TYPE_DISCOUNT_RETURN	5

*~ DPH
#DEFINE FM_VAT_NONE	0
#DEFINE FM_VAT_0	1
#DEFINE FM_VAT_1	2
#DEFINE FM_VAT_2	3
#DEFINE FM_VAT_3	4
#DEFINE FM_VAT_o1	5
#DEFINE FM_VAT_o2	6
#DEFINE FM_VAT_o3	7
#DEFINE FM_VAT_RP	8
#DEFINE FM_VAT_RPR	9
#DEFINE FM_VAT_I	10
#DEFINE FM_VAT_IR	11
