#include "Protheus.ch"

// P.E. antes da contabilizacao 
User Function ANTCTBGRV()
Local _aArea    := GetArea()
local nOpc      := PARAMIXB[1]
Local _cGrpMot  := AllTrim(SuperGetMV("CMP_GRPMOT",,"2010022001"))
Local _cGrpPec  := AllTrim(SuperGetMV("CMP_GRPPEC",,"2010033001"))

    //If ( AllTrim(FwCodEmp()) == "2010" .And. AllTrim(FwFilial()) == "2001" ) //Empresa Anapolis
	If ( AllTrim(FWCodFil()) $ _cGrpMot ) //ANAPOLIS  GAP474	
    	If Findfunction("U_CMVSAP09")
			U_CMVSAP09(nOpc)
		EndIf
   	//ElseIf ( ( AllTrim(FwCodEmp()) == "2020" .And. AllTrim(FwFilial()) == "2001" ) ) //Empresa 02-Franco da Rocha
	ElseIf ( AllTrim(FWCodFil()) $ _cGrpPec ) //FRANCO DA ROCHA GAP474
    	If Findfunction("U_ZSAPF009")
			U_ZSAPF009(nOpc)  //Grava SZ7
		EndIf
   	EndIf

	RestArea(_aArea)
Return() 		
