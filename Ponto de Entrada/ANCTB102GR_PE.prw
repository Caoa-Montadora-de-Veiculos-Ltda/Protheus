#Include "Totvs.ch"
#Include "Protheus.ch"

// P.E. antes da contabilizacao
User Function ANCTB102GR()
Local _lRet	   := .T.
Local _aArea   := GetArea()
local nOpc     := PARAMIXB[1]
//Local aParam    := ParamIxb
//local dDatalanc := PARAMIXB[2]
//local cLote     := PARAMIXB[3]
//Local cSubLote  := PARAMIXB[4]
//Local cDoc      := PARAMIXB[5]
Local _cGrpMot  := AllTrim(SuperGetMV("CMP_GRPMOT",,"2010022001"))
Local _cGrpPec  := AllTrim(SuperGetMV("CMP_GRPPEC",,"2010033001"))

 	//If ( AllTrim(FwCodEmp()) == "2010" .And. AllTrim(FwFilial()) == "2001" ) //Empresa Anapolis
	If ( AllTrim(FWCodFil()) $ _cGrpMot ) //ANAPOLIS  GAP474	
    	If Findfunction("U_CMVSAP09")
			_lRet := U_CMVSAP09(nOpc)
		EndIf
   	//Elseif ( AllTrim(FwCodEmp()) == "2020" .And. AllTrim(FwFilial()) == "2001" ) //Empresa Franco da Rocha | Caoa
	ElseIf ( AllTrim(FWCodFil()) $ _cGrpPec ) //FRANCO DA ROCHA GAP474
    	If Findfunction("U_ZSAPF009")
			_lRet := U_ZSAPF009(nOpc)   //Grava SZ7
		EndIf
   	EndIf

	RestArea(_aArea)

Return(_lRet)
