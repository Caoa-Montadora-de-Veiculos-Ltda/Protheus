#INCLUDE 'TOTVS.CH'
#INCLUDE 'FWMVCDEF.CH'
/*/{Protheus.doc} GRO06A06
Rotina para cadastrar CNPJ versus SITEF.
@type function
@version V.12
@author Reinaldo Dias
@since 04/02/2026
/*/
User Function GRO06A06()

    Local oBrowse

    oBrowse := FWMBrowse():New()
	oBrowse:SetAlias('P43')
	oBrowse:SetDescription("Cadastro de CNPJ vs SITEF")
	oBrowse:SetMenuDef('GRO06A06')   // Nome do fonte onde esta a função MenuDef
	oBrowse:SetAmbiente(.F.)        // Desabilita opção Ambiente do menu Ações Relacionadas
	oBrowse:SetWalkThru(.F.)        // Desabilita opção WalkThru do menu Ações Relacionadas
	oBrowse:Activate()

Return

/*/{Protheus.doc} MenuDef
Função MenuDef
@type function
@version V.12
@author Reinaldo Dias
@since 05/02/2026
/*/
Static Function MenuDef()

    Local aRotina := {}

	ADD OPTION aRotina TITLE "Pesquisar"  ACTION 'AxPesqui'         OPERATION 1 ACCESS 0
	ADD OPTION aRotina TITLE "Visualizar" ACTION 'VIEWDEF.GRO06A06' OPERATION 2 ACCESS 0
	ADD OPTION aRotina TITLE "Incluir"    ACTION 'VIEWDEF.GRO06A06' OPERATION 3 ACCESS 0
	ADD OPTION aRotina TITLE "Alterar"    ACTION 'VIEWDEF.GRO06A06' OPERATION 4 ACCESS 0
	ADD OPTION aRotina TITLE "Excluir"    ACTION 'VIEWDEF.GRO06A06' OPERATION 5 ACCESS 0

Return aRotina

/*/{Protheus.doc} ModelDef
Função ModelDef
@type function
@version V.12
@author Reinaldo Dias
@since 05/02/2026
/*/
Static Function ModelDef()

    Local aCposCab  := {'P43_FILSIT','P43_EMP','P43_CNPJ','P43_CSITEF','P43_CENTRO','P43_DIVISA','P43_CODSAF','P43_NUMLOG','P43_LOGECO','P43_NECOM','P43_CCUSTO','P43_CONTA'} // Campos que nao devem ser exibidos na Grid
	Local oModel
	Local oStruP43M
	Local oStruP43D

	oStruP43M := FWFormStruct(1, 'P43', { |cCampo| AllTrim(cCampo) == "P43_FILIAL" .Or. AScan(aCposCab , AllTrim( cCampo ) )  > 0 })
	oStruP43D := FWFormStruct(1, 'P43', { |cCampo| AllTrim(cCampo) == "P43_FILIAL" .Or. AScan(aCposCab , AllTrim( cCampo ) ) == 0 })

	oModel := MPFormModel():New('MPMVC01')
	oModel:SetDescription("Cadastro de CNPJ versus SITEF")

	// Adicionando ao modelo um componente de formulário
	oModel:AddFields('P43MASTER', /*cOwner*/, oStruP43M)

	// Adicionando ao modelo um componente de grid
	oModel:AddGrid('P43DETAIL', 'P43MASTER', oStruP43D)

	// Define validação de linha duplicada para o grid
	oModel:GetModel('P43DETAIL'):SetUniqueLine({'P43_CODP16','P43_BANCOB','P43_AGENCB','P43_CONTAB'})

	// Criação de relação entre as entidades do modelo
	oModel:SetRelation('P43DETAIL', { { 'P43_FILIAL', 'xFilial( "P43" )' }, { 'P43_CSITEF', 'P43_CSITEF' } }, P43->( IndexKey( 1 ) ) )

	// Definindo a chave primária do modelo
	oModel:SetPrimaryKey( {'P43_FILIAL','P43_FILSIT','P43_CSITEF','P43_CODP16'} )

Return oModel

/*/{Protheus.doc} ViewDef
Função ViewDef
@type function
@version V.12
@author Reinaldo Dias
@since 05/02/2026
/*/
Static Function ViewDef()

    Local aCposCab := {'P43_FILSIT','P43_EMP','P43_CNPJ','P43_CSITEF','P43_CENTRO','P43_DIVISA','P43_CODSAF','P43_NUMLOG','P43_LOGECO','P43_NECOM','P43_CCUSTO','P43_CONTA'} // Campos que nao devem ser exibidos na Grid
	Local oModel   := FWLoadModel('GRO06A06')
	Local oView    := FWFormView():New()
	Local oStruP43M
	Local oStruP43D

	oStruP43M := FWFormStruct(2, 'P43', { |cCampo| AllTrim(cCampo) == "P43_FILIAL" .Or. AScan(aCposCab , AllTrim( cCampo ) )  > 0 })
	oStruP43D := FWFormStruct(2, 'P43', { |cCampo| AllTrim(cCampo) == "P43_FILIAL" .Or. AScan(aCposCab , AllTrim( cCampo ) ) == 0 })

	oView:SetModel(oModel)

	// Criando o componente de formulário na interface
	oView:AddField('VIEWP43M', oStruP43M, 'P43MASTER')

	// Criando o componente de grid na interface
	oView:AddGrid('VIEWP43D', oStruP43D, 'P43DETAIL')

	// Criação dos conteiners para exibição dos dados na interface
	oView:CreateHorizontalBox('SUPERIOR', 60)
	oView:CreateHorizontalBox('INFERIOR', 40)

	// Relacionando o componente da interface
	oView:SetOwnerView('VIEWP43M', 'SUPERIOR')
	oView:SetOwnerView('VIEWP43D', 'INFERIOR')

Return oView
