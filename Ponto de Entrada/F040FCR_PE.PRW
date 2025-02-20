#include "Protheus.ch"

// P.E. depois da inclusao do titulo a receber 
User Function F040FCR()

	Local aArea	   := GetArea()

	//If ( AllTrim(FwCodEmp()) == "2010" .And. AllTrim(FwFilial()) == "2001" ) //Empresa Anapolis
	//GAP351 - Fontes com código da Empresa fixos	
	If U_ZGENUSER( /*RetCodUsr()*/ ,"F040FCR_X1" ,/*.T.*/, .t. )	
		If Findfunction("U_CMVSAP15")
			U_CMVSAP15(3)
		EndIf
	//ElseIf ( AllTrim(FwCodEmp()) == "2020" .And. AllTrim(FwFilial()) == "2001" ) //Empresa Franco da Rocha | Caoa
	//GAP351 - Fontes com código da Empresa fixos	
	ElseIf U_ZGENUSER( /*RetCodUsr()*/ ,"F040FCR_X2" ,/*.T.*/, .t. )	
		If Findfunction("U_ZSAPF015")
			U_ZSAPF015(3)
		EndIf
	EndIf

	RestArea(aArea)

Return()

