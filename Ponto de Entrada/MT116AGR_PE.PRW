
#include "protheus.ch"

User Function MT116AGR()

	Local aArea		:= GetArea()
    Local _cGrpPec  := AllTrim(SuperGetMV("CMP_GRPPEC",,"2010033001")) // GAP474 - FRANCO DA ROCHA
	
	If ( AllTrim(FWCodFil()) $ _cGrpPec ) // GAP474 - FRANCO DA ROCHA

        If IsInCallStack("GFEA065IN")
            RecLock("SF1",.F.)
                SF1->F1_ORIGEM := "GFEA065"
            SF1->(MsUnLock())
        EndIf

    EndIf

    RestArea(aArea)

Return()
