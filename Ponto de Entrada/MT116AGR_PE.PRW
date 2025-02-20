
#include "protheus.ch"

User Function MT116AGR()

	Local aArea		:= GetArea()
	
<<<<<<< HEAD
	If U_ZGENUSER( /*RetCodUsr()*/ ,"MT116AGR" ,/*.T.*/, .T. ) // GAP351 - Fontes com código da Empresa fixos - ( ( AllTrim(FwCodEmp()) == "2020" .And. AllTrim(FwFilial()) == "2001" ) .Or. ( AllTrim(FwCodEmp()) == "9010" .And. AllTrim(FwFilial()) == "HAD1" ) ) //Empresa 02-Franco da Rocha | 90- HMB

=======
	//If ( ( AllTrim(FwCodEmp()) == "2020" .And. AllTrim(FwFilial()) == "2001" ) .Or. ( AllTrim(FwCodEmp()) == "9010" .And. AllTrim(FwFilial()) == "HAD1" ) ) //Empresa 02-Franco da Rocha | 90- HMB
	//GAP351 - Fontes com código da Empresa fixos	
	If U_ZGENUSER( /*RetCodUsr()*/ ,"MT116AGR_X2" ,/*.T.*/, .t. )	
>>>>>>> 0c119a002beb579ec9ad1e1a4315dd00824f929b
        If IsInCallStack("GFEA065IN")
            RecLock("SF1",.F.)
                SF1->F1_ORIGEM := "GFEA065"
            SF1->(MsUnLock())
        EndIf

    EndIf

    RestArea(aArea)

Return()
