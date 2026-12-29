#Include "PROTHEUS.CH"
#INCLUDE "TopConn.ch"
/*/{Protheus.doc} F0175303
Programa criado para gerar Audit Trail do CNA - Planilha do Contrato
na Manutenção de Contratos.
@author     Edson Bella - TOTVS 
@since      10/06/2026
@project    Chamado 000753
@version    1.0
/*/ 
User Function F0175303()
    Local aArea    := GetArea()

	Local oModel	:= FWModelActive()
	Local oModelCNB := oModel:GetModel("CNADETAIL")
    Local _cFilial	:= oModelCNB:GetValue("CNA_FILIAL")
    Local _cContra	:= CN9->CN9_NUMERO
	Local _cRevisa	:= oModelCNB:GetValue("CNA_REVISA")
	Local _cNumero	:= oModelCNB:GetValue("CNA_NUMERO")

	dbSelectArea("CNA")
	dbSetOrder(1)
	If dbSeek(_cFilial+_cContra+_cRevisa+_cNumero)

		U_ZGENAUDIT('CNA', CNA->(RECNO()))

	Else
		FWAlertWarning( "Não existe registro na tabela CNA para essa planilha", "ATENÇÃO" )
	End

    RestArea(aArea)

Return NIL
