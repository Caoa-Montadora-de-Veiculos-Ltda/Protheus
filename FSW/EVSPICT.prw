#INCLUDE 'PROTHEUS.CH'
#INCLUDE 'FWMVCDEF.CH'

/*/{Protheus.doc} User Function evspict
Picture de Campo ZH1_CGC
@type  Function
@author Victor Ramon
@since 12/03/2025
/*/

User Function EVSPICT()
	Local aArea    := ZH1->(FWGetArea())
	Local cMascara := ""
	Local cTipo    := ZH1->ZH1_CGC

	//Se for Produto Acabado
	If Len(AllTrim(cTipo)) > 11
		cMascara := '@R 99.999.999/9999-99'
	ElseIf Len(AllTrim(cTipo)) > 1 .and. Len(AllTrim(cTipo))<= 11
		//Se for Produto Intermediário
		cMascara := '@R 999.999.999-99'
    Else
        cMascara := ""
	EndIf

	FWRestArea(aArea)
Return cMascara
