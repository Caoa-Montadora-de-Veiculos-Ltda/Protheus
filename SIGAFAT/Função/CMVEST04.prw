#include 'protheus.ch'
#include 'parmtype.ch'

/*/{Protheus.doc} CMVEST04
rotina chamada pelo ponto de entrada MSD2460
@type function
@version 1.00
@author indefinido
@since 00/00/0000
/*/
User function CMVEST04()

	Local aArea    := {SB1->(GetArea()),GetArea()}
	Local nCusUnit := 0
	Local lExecuta := SuperGetMv("CAOAEST011",,.T.)

	If !lExecuta
		Return
	EndIf

	If Empty(SD2->D2_CUSRP1) .and. !Empty(SD2->D2_QUANT)
		nCusUnit := GetAdvFVal("SB1","B1_CUSTD",xFilial("SB1")+SD2->D2_COD,1,0)
		If !Empty(nCusUnit)
			SD2->(RecLock("SD2",.F.))
			SD2->D2_CUSRP1 := Round(nCusUnit * SD2->D2_QUANT, TamSX3("D2_CUSRP1")[2])
			SD2->(MsUnLock())
		Endif	
	Endif

	aEval(aArea,{|x| RestArea(x)})
return
