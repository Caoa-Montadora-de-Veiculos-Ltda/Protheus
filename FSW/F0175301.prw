#Include "PROTHEUS.CH"
#INCLUDE "TopConn.ch"
/*/{Protheus.doc} F0175301
Programa criado para gerar Audit Trail do CNB - Itens do Contrato
na Manutenção de Contratos.
@author     Edson Bella - TOTVS 
@since      10/06/2026
@project    Chamado 000753 
@version    1.0
/*/
User Function F0175301()
    Local aArea    := GetArea()

	Local oModel	:= FWModelActive()
	Local oModelCNB := oModel:GetModel("CNBDETAIL")
	Local _cItem	:= oModelCNB:GetValue("CNB_ITEM")
	Local _cPlani	:= oModelCNB:GetValue("CNB_NUMERO")
	Local _cContra	:= oModelCNB:GetValue("CNB_CONTRA")
	Local _cRevisa	:= oModelCNB:GetValue("CNB_REVISA")
	Local _cFilial	:= oModelCNB:GetValue("CNB_FILIAL")

	dbSelectArea("CNB")
	dbSetOrder(1)
	If dbSeek(_cFilial+_cContra+_cRevisa+_cPlani+_cItem)

		U_ZGENAUDIT('CNB', CNB->(RECNO()))

	Else
		FWAlertWarning( "Não existe registro na tabela CNB para esse item", "ATENÇÃO" )
	End

    RestArea(aArea)

Return NIL
