*-- This procedure will activate the application.
*-- Depending on the design of your application,
*   on the framework you are using, etc, you may need
*   to rewrite this procedure.

LPARAMETERS tnChannel, tcAction, tcItem,;
            txData, tcFormat, tnAdvise

IF tcAction = "INITIATE"
	*-- Show the application on top
	oApp.frmMain.AlwaysOnTop = .T.
	oApp.frmMain.windowstate = 0	&& normal
	oApp.frmMain.AlwaysOnTop = .F.
ENDIF
RETURN .T.