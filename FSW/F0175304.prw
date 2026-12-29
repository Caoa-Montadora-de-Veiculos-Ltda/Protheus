#Include "PROTHEUS.CH"
#INCLUDE "TopConn.ch"
/*/{Protheus.doc} F0175304
Programa criado para gerar Audit Trail do CNZ - Ítens do Rateio
na Manutenção de Contratos.
@author     Edson Bella - TOTVS 
@since      10/06/2026
@project    Chamado 000753
@version    1.0
/*/
User Function F0175304() 
    Local aArea    := GetArea()

	Local oModel	:= FWModelActive()
	Local oModelCNB := oModel:GetModel("CNZDETAIL")
    Local _cFilial	:= oModelCNB:GetValue("CNZ_FILIAL")
    Local _cContra	:= CN9->CN9_NUMERO
	Local _cRevisa	:= oModelCNB:GetValue("CNZ_REVISA")
	Local _cCodPla	:= oModelCNB:GetValue("CNZ_CODPLA")
    Local _cITCont	:= oModelCNB:GetValue("CNZ_ITCONT")
    Local _cItem	:= oModelCNB:GetValue("CNZ_ITEM")

	dbSelectArea("CNZ")
	dbSetOrder(1)
	If dbSeek(_cFilial+_cContra+_cRevisa+_cCodPla+_cITCont+_cItem)

		U_ZGENAUDIT('CNZ', CNZ->(RECNO()))

	Else
		FWAlertWarning( "Não existe registro na tabela CNZ para esse item de rateio", "ATENÇÃO" )
	End

    RestArea(aArea)

Return NIL
