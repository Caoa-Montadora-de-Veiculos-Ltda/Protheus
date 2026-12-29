#Include "PROTHEUS.CH"
#INCLUDE "TopConn.ch"
/*/{Protheus.doc} F0175302
Programa criado para gerar Audit Trail do CNC - Fornecedor do Contrato
na Manutenção de Contratos.
@author     Edson Bella - TOTVS 
@since      10/06/2026 
@project    Chamado 000753
@version    1.0
/*/
User Function F0175302()
    Local aArea    := GetArea()
	Local oModel	:= FWModelActive()
	Local oModelCNC := oModel:GetModel("CNCDETAIL")
	Local _cFilial	:= oModelCNC:GetValue("CNC_FILIAL")
	Local _cContra	:= CN9->CN9_NUMERO
	Local _cRevisa	:= oModelCNC:GetValue("CNC_REVISA")
	Local _cCodigo	:= oModelCNC:GetValue("CNC_CODIGO")
	Local _cLoja	:= oModelCNC:GetValue("CNC_LOJA")

	dbSelectArea("CNC")
	dbSetOrder(1)
	If dbSeek(_cFilial+_cContra+_cRevisa+_cCodigo+_cLoja)

		U_ZGENAUDIT('CNC', CNC->(RECNO()))

	Else
		FWAlertWarning( "Não existe registro na tabela CNC para esse fornecedor", "ATENÇÃO" )
	End

    RestArea(aArea)

Return NIL
