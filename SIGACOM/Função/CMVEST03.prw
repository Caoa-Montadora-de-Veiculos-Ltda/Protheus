#include 'totvs.ch'
#include 'parmtype.ch'

/*/{Protheus.doc} CMVEST03
rotina chamada pelo ponto de entrada SD1100I
@type function
@version 1.00
@author Indefinido
@since 00/00/0000
/*/

User function CMVEST03()

	Local aArea    := {SB1->(GetArea()),GetArea()}
	Local nCusUnit := 0
	Local lExecuta := SuperGetMV("CAOAEST011",, .T.)

	If !lExecuta
		Return
	EndIf

	If Empty(SD1->D1_CUSRP1) .and. !Empty(SD1->D1_QUANT)
		nCusUnit := GetAdvFVal("SB1", "B1_CUSTD", FWxFilial("SB1") + SD1->D1_COD, 1, 0)
		If !Empty(nCusUnit)
			SD1->(RecLock("SD1", .F.))
			SD1->D1_CUSRP1 := Round(nCusUnit * SD1->D1_QUANT, TamSX3("D1_CUSRP1")[2])
			SD1->(MsUnLock())
		Endif	
	Endif

	aEval(aArea,{|x| RestArea(x)})
Return
