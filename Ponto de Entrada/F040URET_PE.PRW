#Include "TOTVS.ch"
//------------------------------------------------------------------
/*/{Protheus.doc} F040URET
			Ponro de Entrada para Legendas do Contas a Receber
@author 	Wanderley M Silva
@since 		25/03/2023
@history 	27/01/2026	,Plinio Ribeiro	,Legenda Rastreabilidade do Reembolso (GAP516)
@version 	1.0
@type 		User function
/*/
//-------------------------------------------------------------------
User Function F040URET()

	Local aArea 	:= FwGetArea()
	Local aRet  	:= {}
	Local cRotina	:= cCadastro

	//PCCRFO - 27/01/2026 - Legenda Rastreabilidade do Reembolso (GAP516)
    If FWIsInCallStack("U_F0251620") .Or. FWIsInCallStack("U_F0251630")
		aLeg516 := ParamIXB[2]
		cRotina	:= "Contas a Pagar"
	EndIf

	If U_CheckWF()
		If cRotina = "Contas a Receber"
			aAdd(aRet, {"E1_XSTAPRO == 'P'", "PMSEDT2"})
			aAdd(aRet, {"E1_XSTAPRO == 'R'", "BR_CANCEL"})
		ElseIf cRotina = "Contas a Pagar"
			aAdd(aRet, {"E2_XSTAPRO == 'P'", "PMSEDT2"})
			aAdd(aRet, {"E2_XSTAPRO == 'R'", "BR_CANCEL"})
		EndIf
	EndIf

	FwRestArea(aArea)

Return aRet


