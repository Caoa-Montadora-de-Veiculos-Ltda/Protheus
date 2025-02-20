#include "Protheus.ch"

// P.E. antes de deletar o titulo a pagar, para validacao 
User Function FA050B01()

	Local aArea		:= GetArea()
	Local _lRet		:= .T.

	//If ( AllTrim(FwCodEmp()) == "2010" .And. AllTrim(FwFilial()) == "2001" ) //Empresa Anapolis
	//GAP351 - Fontes com código da Empresa fixos	
	If U_ZGENUSER( /*RetCodUsr()*/ ,"FA050B01_X1" ,/*.T.*/, .t. )	
		If Findfunction("U_CMVSAP20")
			_lRet := U_CMVSAP20()
		EndIf
	//ElseIf ( AllTrim(FwCodEmp()) == "2020" .And. AllTrim(FwFilial()) == "2001" ) //Empresa Franco da Rocha | Caoa
	//GAP351 - Fontes com código da Empresa fixos	
	ElseIf U_ZGENUSER( /*RetCodUsr()*/ ,"FA050B01_X2" ,/*.T.*/, .t. )	
		If Findfunction("U_ZSAPF020")
			_lRet := U_ZSAPF020()
		EndIf
	EndIf

	RestArea(aArea)

Return(_lRet)

