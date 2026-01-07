#include "Protheus.ch"

// P.E. antes de alterar o titulo a receber, para validacao  
User Function FA040ALT()
Local aArea		:= GetArea()
Local _lRet		:= .T.
Local _cGrpMot  := AllTrim(SuperGetMV("CMP_GRPMOT",,"2010022001"))
Local _cGrpPec  := AllTrim(SuperGetMV("CMP_GRPPEC",,"2010033001"))

	//If ( AllTrim(FwCodEmp()) == "2010" .And. AllTrim(FwFilial()) == "2001" ) //Empresa Anapolis
	If ( AllTrim(FWCodFil()) $ _cGrpMot ) //ANAPOLIS  GAP474	
		If Findfunction("U_CMVSAP15")
			U_CMVSAP15(4)
		EndIf
	//ElseIf ( AllTrim(FwCodEmp()) == "2020" .And. AllTrim(FwFilial()) == "2001" ) //Empresa Franco da Rocha | Caoa
	ElseIf ( AllTrim(FWCodFil()) $ _cGrpPec ) //FRANCO DA ROCHA GAP474
		If Findfunction("U_ZSAPF015")
			U_ZSAPF015(4)
		EndIf
	EndIf

	RestArea(aArea)

Return(_lRet)

