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

 	//If ( AllTrim(FwCodEmp()) == "2010" .And. AllTrim(FwFilial()) == "2001" ) //Empresa Anapolis
	//GAP351 - Fontes com código da Empresa fixos	
	If !U_ZGENUSER( /*RetCodUsr()*/ ,"ANCTB102GR_X1" ,/*.T.*/, .t. )	
    	If Findfunction("U_CMVSAP09")
			_lRet := U_CMVSAP09(nOpc)
		EndIf
   	//Elseif ( AllTrim(FwCodEmp()) == "2020" .And. AllTrim(FwFilial()) == "2001" ) //Empresa Franco da Rocha | Caoa
	//GAP351 - Fontes com código da Empresa fixos	
	ElseIf !U_ZGENUSER( /*RetCodUsr()*/ ,"ANCTB102GR_X2" ,/*.T.*/, .t. )	
    	If Findfunction("U_ZSAPF009")
			_lRet := U_ZSAPF009(nOpc)   //Grava SZ7
		EndIf
   	EndIf

	RestArea(_aArea)

Return(_lRet)
