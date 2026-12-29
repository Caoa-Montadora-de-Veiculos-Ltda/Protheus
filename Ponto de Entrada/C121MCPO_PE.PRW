#Include "Protheus.ch"
#Include "FWMVCDef.ch"

/*/{Protheus.doc} C121MCPO
Ponto de Entrada para manipular a estrutura do Model da CNTA121.
Instala um "observador" de eventos que executa duas ações customizadas:
1. ANTES da gravação (BeforeTTS), força o bloqueio da medição em uma alteração.
2. APÓS a gravação (AfterTTS), aglutina registros de alçada (SCR/DBM).
@type User Function
@author Cleyton F.Alves / Wanderley M Silva
@since 08/10/2025
@version 1.0
@param oModel, Object, Objeto do Modelo de Dados principal (MPFormModel).
/*/
User Function C121MCPO()
	
	Local oModel As Object
	
	oModel := ParamIxb[1]

	// Instala o "observador" de eventos no modelo de dados da medição.
    oModel:InstallEvent("CNTACMM",,StatusContrato():New(oModel))

    // Registra que os métodos da classe devem ser chamados nos momentos corretos.
    FWModelEvent():BeforeTTS(oModel, "CNTACMM")
    FWModelEvent():AfterTTS(oModel, "CNTACMM")

Return .T.

// Classe de Eventos para a Medição (CNTA121)
Class StatusContrato From FWModelEvent
    Method New() CONSTRUCTOR
    Method BeforeTTS()
	Method InTTS()
    Method AfterTTS()
EndClass

/*
Metodo..:	New
Descricao:	Método construtor da classe.
*/
Method New(oModel) CLASS StatusContrato
Return

/*
Metodo..:	BeforeTTS
Descricao:	Acionado ANTES de iniciar a transação com o banco de dados.
			Utilizado para forçar o bloqueio da medição em uma alteração.
*/
Method BeforeTTS(oModel) Class StatusContrato
	
	Local aSaveLines	As Array
	Local nItem 		As Numeric
	Local oModelCND 	As Object
	Local oModelCNE 	As Object

	//Caso seja um encerramento de medição não altera os campos de status/alçada
	If !(FwIsInCallStack("CN121MEDENC"))
		oModelCND := oModel:GetModel("CNDMASTER")
		oModelCNE := oModel:GetModel("CNEDETAIL")
		// Se a operação for uma ALTERAÇÃO ou INCLUSÃO 
		If oModel:GetOperation() == MODEL_OPERATION_UPDATE .Or. oModel:GetOperation() == MODEL_OPERATION_INSERT
			// ...força o campo de controle de alçada para 'B' (Bloqueado).
			oModelCND:SetValue("CND_ALCAPR", "B")
			// Força diretamente o campo de STATUS para 'B', garantindo a legenda preta.
			oModelCND:SetValue("CND_SITUAC", "B")

			// Atualiza situação dos itens da planilha após alteração/inclusão
			If oModel:GetOperation() == MODEL_OPERATION_UPDATE 
				aSaveLines := FwSaveRows()
				For nItem := 1 To oModelCNE:Length()
					oModelCNE:GoLine(nItem)
					If !(oModelCNE:IsDeleted())
						oModelCNE:SetValue("CNE_XSITUA", "B")
					EndIf
				Next nItem
				FwRestRows(aSaveLines)
			EndIf
		EndIf
	EndIf

Return Nil

/*
Metodo..:	InTTS
Descricao:	Método acionado durante as gravações da transação 
			Utilizado para forçar o bloqueio da medição em uma alteração.
*/
Method InTTS(oModel) Class StatusContrato
//Aqui você pode fazer as durante a gravação (como alterar campos)
Return

/*
Metodo..:	AfterTTS
Descricao:	Acionado APÓS a confirmação da transação no banco de dados.
			Utilizado para aglutinar alçadas.
*/
Method AfterTTS(oModel) Class StatusContrato

	//Id 682 - Retirada aglutinação de alçadas - Método mantido apenas para outros usos caso necessário

Return Nil
