#Include "Protheus.ch"
#Include "FWMVCDef.ch"

//Integracao Protheus x Cognos - cadastro das divisoes (tabela SZT), chamado 001036 (03/12/2026).
//Pedido do funcional (planilha DE_PARA_COGNOS, aba TABELA SZ): empresa, grupo de empresa e bandeira com as descricoes
//das tabelas genericas Z1, Z2 e Z3 (gatilhos do dicionario), divisao, denominacao, CNPJ e filial Protheus.
//Le-se no F01COG01 (arquivos de centros de custo, divisoes e empresas). Dicionario: UPD do projeto 000188.
//NOME PROVISORIO, como o F01COG01: trocar por F01 + ID + seq quando houver o ID do projeto.

/*/{Protheus.doc} F01COG02
Cadastro das divisoes da integracao Cognos (SZT).
@type user function
@since 03/12/2026
/*/
User Function F01COG02()

	Local oBrowse := FWMBrowse():New()

	oBrowse:SetAlias("SZT")
	oBrowse:SetDescription("Cadastro de Divisões")
	oBrowse:Activate()

Return

Static Function MenuDef()
Return FWMVCMenu("F01COG02")

Static Function ModelDef()

	Local oStru  := FWFormStruct(1, "SZT")
	Local oModel := MPFormModel():New("F01COG2M", /*bPre*/, {|oMdl| CogTudoOk(oMdl)})

	oModel:AddFields("SZTMASTER", /*cOwner*/, oStru)
	oModel:SetPrimaryKey({"ZT_FILIAL", "ZT_XEMP", "ZT_XDIV"})
	oModel:SetDescription("Cadastro de Divisões")
	oModel:GetModel("SZTMASTER"):SetDescription("Divisao")

Return oModel

Static Function ViewDef()

	Local oModel := FWLoadModel("F01COG02")
	Local oStru  := FWFormStruct(2, "SZT")
	Local oView  := FWFormView():New()

	oView:SetModel(oModel)
	oView:AddField("VIEW_SZT", oStru, "SZTMASTER")
	oView:CreateHorizontalBox("TELA", 100)
	oView:SetOwnerView("VIEW_SZT", "TELA")

Return oView

//empresa + divisao nao se repetem (e a chave que o F01COG01 usa para achar a denominacao do centro de custo)
Static Function CogTudoOk(oModel)

	Local nOper := oModel:GetOperation()
	Local cEmp  := oModel:GetValue("SZTMASTER", "ZT_XEMP")
	Local cDiv  := oModel:GetValue("SZTMASTER", "ZT_XDIV")
	Local aArea := GetArea()
	Local lOk   := .T.

	If nOper == MODEL_OPERATION_INSERT .Or. nOper == MODEL_OPERATION_UPDATE
		If Empty(cDiv)
			Help(" ", 1, "F01COG02", , "Informe a divisao.", 1, 0)
			lOk := .F.
		Else
			SZT->(dbSetOrder(1))   //ZT_FILIAL + ZT_XEMP + ZT_XDIV
			If SZT->(dbSeek(xFilial("SZT") + cEmp + cDiv))
				If nOper == MODEL_OPERATION_INSERT .Or. SZT->(Recno()) != oModel:GetModel("SZTMASTER"):GetDataId()
					Help(" ", 1, "F01COG02", , "Ja existe a divisao " + AllTrim(cDiv) + " para a empresa " + AllTrim(cEmp) + ".", 1, 0)
					lOk := .F.
				EndIf
			EndIf
		EndIf
	EndIf

	RestArea(aArea)

Return lOk
