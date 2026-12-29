#Include 'parmtype.ch'
#Include "totvs.ch"
#Include "fwbrowse.ch"
#Include "fwmvcdef.ch"

//-----------------------------------------------------------------------------
/*/{Protheus.doc} ZFINF001
Cadastro de Fornecedor x Natureza
@type  Function
@author Roberto Marques
@since 18/01/2025
@see https://tdn.totvs.com/display/public/PROT/MT103NAT
@history 14/03/2025;Wanderley M Silva;Ajustes de padronização de fonte e validação para Entrega
/*/
User Function ZFINF001()

	Local aArea         := ZE1->(GetArea())
	Local cTitulo  := "Amarração Natureza X Fornecedor "

	Private oBrowse
	Private cChaveAux   := ""

	aRotina := Nil		// Limpa as rotinas definidas pela rotina anterior

	AjstDescri()

	oBrowse := FWMBrowse():New()
	oBrowse:SetAlias("ZE1")
	oBrowse:SetDescription(cTitulo)
	oBrowse:SetMenudef("ZFINF001")
	oBrowse:Activate()

	RestArea(aArea)

Return

//-------------------------------------------------------------------
// Montar o menu Funcional
//-------------------------------------------------------------------
Static Function MenuDef()

	Local aRotina := {}

	ADD OPTION aRotina TITLE "Pesquisar"  	ACTION 'PesqBrw' 		  OPERATION 1 ACCESS 0
	ADD OPTION aRotina TITLE "Visualizar" 	ACTION "VIEWDEF.ZFINF001" OPERATION 2 ACCESS 0
	ADD OPTION aRotina TITLE "Incluir"    	ACTION "VIEWDEF.ZFINF001" OPERATION 3 ACCESS 0
	ADD OPTION aRotina TITLE "Alterar"    	ACTION "VIEWDEF.ZFINF001" OPERATION 4 ACCESS 0
	ADD OPTION aRotina TITLE "Excluir"    	ACTION "VIEWDEF.ZFINF001" OPERATION 5 ACCESS 0

Return aRotina

//-------------------------------------------------------------------
/*/{Protheus.doc} ModelDef
Cadastro de Fornecedor x Natureza
@author Wanderley M Silva
@since 	25/03/2023
/*/
//-------------------------------------------------------------------
Static Function ModelDef()

	Local oModel
	Local oStr1:= FWFormStruct( 1, 'ZE1', /*bAvalCampo*/,/*lViewUsado*/ ) // Construção de uma estrutura de dados
	//Local aUniqLine := {}

	oModel := MPFormModel():New('ZE10001M', /*bPreValidacao*/, { | oModel | ZE1Valid(oModel) } ,  ,, /*bCancel*/ )

	oStr1:SetProperty('ZE1_FILIAL' , MODEL_FIELD_WHEN,{|| .F. })
	oStr1:SetProperty('ZE1_FORNEC' , MODEL_FIELD_WHEN,{|| .T. })
	oStr1:SetProperty('ZE1_LOJFOR' , MODEL_FIELD_WHEN,{|| .T. })
	oStr1:SetProperty('ZE1_NOMFOR' , MODEL_FIELD_WHEN,{|| .F. })
	oStr1:SetProperty('ZE1_CGC'    , MODEL_FIELD_WHEN,{|| .F. })
	//oStr1:SetProperty('ZE1_DESCRI' , MODEL_FIELD_WHEN,{|| .F. })

	oStr1:SetProperty( 'ZE1_NATURE' 	, MODEL_FIELD_VALID, { |oModel| VldZE1SED(oModel) } )
	oModel:addFields('ZE1MASTER',,oStr1 ) //,{|oModel|ZPECF014T(oModel)},,)
	oModel:SetPrimaryKey({'ZE1_FILIAL', 'ZE1_FORNEC', 'ZE1_LOJFOR' })
	oModel:getModel('ZE1MASTER'):SetDescription('TabelaZE1')

Return oModel

//-------------------------------------------------------------------
/*/{Protheus.doc} ViewDef
Cadastro de Fornecedor x Natureza
@author 	Wanderley M Silva
@since 		25/03/2023
@version 	12.1.33
/*/
//-------------------------------------------------------------------
Static Function ViewDef()

	Local oView
	Local oModel := ModelDef()
	Local oStr1  := FWFormStruct(2, 'ZE1')

	oView := FWFormView():New()
	oView:SetModel(oModel)
	oView:AddField('VIEW_ZE1', oStr1,'ZE1MASTER' )
	oView:CreateHorizontalBox( 'PAI', 100)
	oView:SetOwnerView('VIEW_ZE1','PAI')
	oView:EnableTitleView('VIEW_ZE1', 'Fornecedor x Natureza' )
	oView:SetViewProperty('VIEW_ZE1', 'SETCOLUMNSEPARATOR', {10})

	//Força Salvar e Criar Novo
	oView:SetCloseOnOk({||.F.})

Return oView

//-----------------------------------------------------------------------------
/*/{Protheus.doc} ZE1Valid
Validações ao salvar registro
@type  Function
@author Roberto Marques
@since 18/01/2025
@history 14/03/2025;Wanderley M Silva;Ajustes de padronização de fonte e validação para Entrega
/*/
Static Function ZE1Valid( oModel )

	Local lRet      := .T.
	Local oModelZE1 := oModel:GetModel( 'ZE1MASTER' )
	Local nOpc      := oModel:GetOperation()
	Local aArea     := GetArea()

	//Capturar o conteudo dos campos

	Local cFORNEC	:= oModelZE1:GetValue('ZE1_FORNEC')
	Local cLOJFOR	:= oModelZE1:GetValue('ZE1_LOJFOR')
	Local cNATURE	:= oModelZE1:GetValue('ZE1_NATURE')
	//Local cDESCRI	:= oModelZE1:GetValue('ZE1_DESCRI')
	//Local cNOMFOR	:= oModelZE1:GetValue('ZE1_NOMFOR')

	Begin Transaction

		If nOpc == 3 .or. nOpc == 4
			If Empty(cFORNEC)
				oModelZE1:SetValue('ZE1_FORNEC',ZE1->ZE1_FORNEC) //'21')
			EndIf
			If Empty(cLOJFOR)
				oModelZE1:SetValue('ZE1_LOJFOR',ZE1->ZE1_LOJFOR) //'21')
			EndIf
			If Empty(cNATURE)
				oModelZE1:SetValue('ZE1_NATURE',ZE1->ZE1_NATURE) //'21')
			EndIf

			DbSelectArea("ZE1")
			ZE1->(DbSetOrder(1))
			IF ZE1->(dbSeek(xFilial("ZE1") + cFORNEC + cLOJFOR))
			Help(" ",,"ZE1Valid",,"A Natureza "+ZE1->ZE1_NATURE+" ja foi informada para este fornecedor nesta filial.",1,0,,,,,, {"Faça a alteração do fornecedor "+cFORNEC+" para esta filial."})
				lRet := .F.
			Else
				lRet := .T.
			End

			If Empty(cNATURE)
				SFCMsgErro("O campo Natureza é obrigatório!","ZE1Valid")
				lRet := .F.
			Else
				SED->(dbSetOrder(1))
				If SED->(dbSeek(xFilial("SED")+cNATURE))
					If SED->ED_TIPO == "1"
						lRet := .F.
						SFCMsgErro("Natureza do tipo Sintético não pode ser usada.","ZE1Valid")
					Endif
				Endif

			EndIf
		EndIf

		If !lRet
			DisarmTransaction()
		EndIf
	End Transaction

	RestArea(aArea)

	FwModelActive( oModel, .T. )

Return lRet

//-----------------------------------------------------------------------------
/*/{Protheus.doc} VldZE1SED
Valida Natureza digitada
@type  Function
@author Roberto Marques
@since 18/01/2025
@history 14/03/2025;Wanderley M Silva;Ajustes de padronização de fonte e validação para Entrega
/*/
Static Function VldZE1SED(oModel)

	Local oView := FWViewActive()
	Local cCodNat := ""
	Local cNat	  := ""
	Local lRet    := .F.

	cCodNat := oModel:GetValue('ZE1_NATURE')
	dbSelectArea("SED")
	SED->(dbSetOrder(1))
	If SED->(dbSeek(xFilial("SED") + cCodNat ))
		If SED->ED_TIPO == "2"

			cNat :=  SED->ED_DESCRIC
			oModel:SetValue("ZE1_DESCRI",SED->ED_DESCRIC)
			lRet := .T.
		Else
			SFCMsgErro("Natureza do tipo Sintético não pode ser usada.","VldZE1SED")
		Endif
	Endif
	oView:Refresh()

Return lRet

/*/{Protheus.doc} AjstDescri
Ajusta campos Nome do Fornecedor, CGC e Descrição da natureza caso estejam em branco.

@type	Static Function
@author	Rafael Riego
@since	14/08/2026
/*/
Static Function AjstDescri()

	Local aArea		As Array
	Local cUpdate	As Character
	Local nRet	As Numeric

	nRet	:= 0
	aArea	:= FwGetArea()

	cUpdate := " MERGE INTO  " + RetSQLName("ZE1") + " ZE1 "
	cUpdate += " USING " + RetSQLName("SA2") + " SA2 "
	cUpdate += " ON (ZE1.ZE1_FORNEC = SA2.A2_COD "
	cUpdate += " AND ZE1.ZE1_LOJFOR = SA2.A2_LOJA  "
	cUpdate += " AND SA2.D_E_L_E_T_ = ' ' 
	cUpdate += " AND SA2.A2_FILIAL = ' ') " //100% compartilhada
	cUpdate += " WHEN MATCHED THEN "
	cUpdate += " UPDATE SET ZE1.ZE1_NOMFOR = SA2.A2_NOME, ZE1.ZE1_CGC = SA2.A2_CGC "
	cUpdate += " WHERE ZE1.ZE1_NOMFOR = ' ' AND ZE1.D_E_L_E_T_ = ' ' "

	nRet := TCSqlExec(cUpdate)

	cUpdate := " MERGE INTO  " + RetSQLName("ZE1") + " ZE1 "
	cUpdate += " USING " + RetSQLName("SED") + " SED "
	cUpdate += " ON (ZE1.ZE1_NATURE = SED.ED_CODIGO "
	cUpdate += " AND SED.D_E_L_E_T_ = ' ' "
	cUpdate += " AND SED.ED_FILIAL = ' ') " //100% compartilhada
	cUpdate += " WHEN MATCHED THEN "
	cUpdate += " UPDATE SET ZE1.ZE1_DESCRI = SED.ED_DESCRIC "
	cUpdate += " WHERE ZE1.ZE1_DESCRI = ' ' AND ZE1.D_E_L_E_T_ = ' ' "

	nRet := TCSqlExec(cUpdate)

	FwRestArea(aArea)

Return Nil

//-----------------------------------------------------------------------------
/*/{Protheus.doc} ZPECF014T

@type  Function
@author Roberto Marques
@since 18/01/2025
/*/
/*
Static Function ZPECF014T( oModel )

Local lRet      := .T.
//Local oModelZE1 := oModel:GetModel( 'ZE1MASTER' )

cNATUREAux := ZE1->ZE1_NATURE

Return(lRet)
*/
