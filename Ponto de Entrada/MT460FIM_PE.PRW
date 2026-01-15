#INCLUDE "PROTHEUS.CH"
#INCLUDE "TOPCONN.CH"

/*
* Programa..............: mt460fim
* Author................: Edson Deluca
* Data..................: 08/11/2018
* Descrição / Objetivo..: Ponto de entrada atualizar as tabelas Floor Plan
* Doc. Origem...........: Contrato - GAP FIS46
* Solicitante...........: CAOA             
* USO...................:
* Observação............: Verificar se já não existe o PE
*/

User Function MT460FIM()

	Local aArea		:= GetArea()
	Local _cGrpMot  := AllTrim(SuperGetMV("CMP_GRPMOT",,"2010022001")) // GAP474 - ANAPOLIS
	Local _cGrpPec  := AllTrim(SuperGetMV("CMP_GRPPEC",,"2010033001")) // GAP474 - FRANCO DA ROCHA

	If findfunction("U_XMT460UPD")
		U_XMT460UPD()
	Endif

	If ( AllTrim(FWCodFil()) $ _cGrpMot) // GAP474 - ANAPOLIS
		If findfunction("U_CMVSAP24")
			U_CMVSAP24()
		Endif
	ElseIf ( AllTrim(FWCodFil()) $ _cGrpPec ) // GAP474 - FRANCO DA ROCHA
		If findfunction("U_ZSAPF024")
			U_ZSAPF024()
		Endif
	EndIf

	RestArea(aArea)

Return()
