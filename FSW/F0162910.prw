#INCLUDE 'FWMVCDEF.CH'
#INCLUDE 'TOTVS.CH'
//------------------------------------------------------------------
/*/{Protheus.doc} F0162910
			Cadastro de Tipo de integrações Contábeis
            Tabela DE / PARA

@author 	Alexandre Caetano
@since 		16/03/2026
@version 	12.1.33
@type 		User function
/*/
//-------------------------------------------------------------------
User Function F0162910()
	Local oBrowse as object

	dbSelectArea( "P18" )

	//Criação do objeoto Browse
	oBrowse := FWMBrowse():New()

	//Seta o Alias Browse
	oBrowse:SetAlias("P18")
	oBrowse:SetMenuDef("F0162910")

	//Seta a descrição do Browse
	oBrowse:SetDescription('Cadastro de Tipos Contábeis')

	//Ativa o Browse
	oBrowse:Activate()
	oBrowse:DeActivate()
	oBrowse:Destroy()

Return()
//-------------------------------------------------------------------
/*/{Protheus.doc} MenuDef
		Cadastro de Tipos Contábeis - Menu Funcional
@author Alexandre Caetano
@since 	16/03/2026
/*/
//-------------------------------------------------------------------
Static Function MenuDef()
	Local aRotina as array

	aRotina := {}

	ADD OPTION aRotina TITLE 'Pesquisar'	ACTION 'PesqBrw'				OPERATION 1 ACCESS 0
	ADD OPTION aRotina TITLE 'Visualizar'	ACTION 'VIEWDEF.F0162910'		OPERATION 2 ACCESS 0
	ADD OPTION aRotina TITLE 'Incluir'		ACTION 'VIEWDEF.F0162910'		OPERATION 3 ACCESS 0
	ADD OPTION aRotina TITLE 'Alterar'		ACTION 'VIEWDEF.F0162910'		OPERATION 4 ACCESS 0
	ADD OPTION aRotina TITLE 'Excluir'		ACTION 'VIEWDEF.F0162910'		OPERATION 5 ACCESS 0
	ADD OPTION aRotina TITLE 'Imprimir'		ACTION 'VIEWDEF.F0162910'		OPERATION 8 ACCESS 0

Return aRotina
//-------------------------------------------------------------------
/*/{Protheus.doc} ModelDef
		Cadastro de Tipos Contábeis - Modelo de Dados
@author Alexandre Caetano
@since 	16/03/2026
/*/
//-------------------------------------------------------------------
Static Function ModelDef()
	// Cria a estrutura a ser usada no Modelo de Dados
	Local oStruP18 	as object
	Local oModel 	as object

	oStruP18 	:= FWFormStruct( 1, 'P18', /*bAvalCampo*/,/*lViewUsado*/ )

	// Cria o objeto do Modelo de Dados
	oModel 		:= MPFormModel():New('M0162910', /*bPreValidacao*/, /*bPosValidacao*/, /*bCommit*/, /*bCancel*/ )

	// Adiciona ao modelo uma estrutura de formulário de edição por campo
	oModel:AddFields( 'P18MASTER', /*cOwner*/, oStruP18, /*bPreValidacao*/, /*bPosValidacao*/, /*bCarga*/ )

	//Chave Primaria
	oModel:SetPrimaryKey( {"P18_CODIGO"	,"P18_EMPRES"} )

	// Adiciona a descricao do Modelo de Dados
	oModel:SetDescription( 'Cadastro de Processos de Integração' )

	// Adiciona a descricao do Componente do Modelo de Dados
	oModel:GetModel( 'P18MASTER' ):SetDescription( 'Cadastro de Tipos Contábeis' )

Return oModel
//-------------------------------------------------------------------
/*/{Protheus.doc} ViewDef
			Cadastro de Processos de Integração - Interface com usuário
@author 	Alexandre Caetano
@since 		16/03/2026
@version 	12.1.33
/*/
//-------------------------------------------------------------------
Static Function ViewDef()

	// Cria um objeto de Modelo de Dados baseado no ModelDef do fonte informado
	Local oModel  	as object
	// Cria a estrutura a ser usada na View
	Local oStruP18 	as object
	Local oView 	as object

	oModel   := FWLoadModel( 'F0162910' )
	oStruP18 := FWFormStruct( 2, 'P18', /*bAvalCampo*/)

	// Cria o objeto de View
	oView := FWFormView():New()

	// Define qual o Modelo de dados será utilizado
	oView:SetModel( oModel )

	//Adiciona no nosso View um controle do tipo FormFields(antiga enchoice)
	oView:AddField( 'VIEW_P18', oStruP18, 'P18MASTER' )

	// Criar um "box" horizontal para receber algum elemento da view
	oView:CreateHorizontalBox( 'SUPERIOR' , 100 )

	// Relaciona o ID da View com o "box" para exibicao
	oView:SetOwnerView( 'VIEW_P18', 'SUPERIOR' )

	//Indica se a janela deve ser fechada ao final da operação. Se ele retornar .T. (verdadeiro) fecha a janela
	oView:bCloseOnOK := {|| .T.}

Return oView

//---------------------
