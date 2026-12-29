#INCLUDE "TOTVS.CH"
#INCLUDE "FWMVCDEF.CH"

/*/{Protheus.doc} CAOAZ08
Cadastro codigos razao especial.

@type	function
@author	Claudio Guidi
@since	15/04/2025
/*/
User Function CAOAZ08()

	Local oBrowse As object

	//Criação do objeoto Browse
	oBrowse := FwMBrowse():New()
	//Seta o Alias Browse
	oBrowse:SetAlias("Z08")
	oBrowse:SetMenuDef("CAOAZ08")
	oBrowse:SetMainProc("CAOAZ08")
	//Seta a descrição do Browse
	oBrowse:SetDescription("Tipo pag x BCO")
	//Ativa o Browse
	oBrowse:Activate()

Return Nil

/*/{Protheus.doc} MenuDef
Monta o menu do browse da rotina.

@type	static function
@author	Claudio Guidi
@since	15/04/2025
@return	aRotina, opções do menu
/*/
Static Function MenuDef() As Array

	Local aRotina As array

	aRotina := {}

	ADD OPTION aRotina TITLE "Pesquisar"	ACTION "PesqBrw"				OPERATION 1 ACCESS 0
	ADD OPTION aRotina TITLE "Visualizar"	ACTION "VIEWDEF.CAOAZ08"		OPERATION 2 ACCESS 0
	ADD OPTION aRotina TITLE "Incluir"		ACTION "VIEWDEF.CAOAZ08"		OPERATION 3 ACCESS 0
	ADD OPTION aRotina TITLE "Alterar"		ACTION "VIEWDEF.CAOAZ08"		OPERATION 4 ACCESS 0
	ADD OPTION aRotina TITLE "Excluir"		ACTION "VIEWDEF.CAOAZ08"		OPERATION 5 ACCESS 0

Return aRotina

/*/{Protheus.doc} ModelDef
Monta o Model da tela.

@type	static function
@author	Claudio Guidi
@since	15/04/2025
@return object, objeto da classe MPFormModel
/*/
Static Function ModelDef() As Object

	Local oStruZ08	As Object
	Local oModel	As Object

	oStruZ08 := FwFormStruct(1, "Z08", /*bAvalCampo*/, /*lViewUsado*/)
	// Cria o objeto do Modelo de Dados.
	oModel := MPFormModel():New("MExeZ08", /*bPreValidacao*/, /*bPosValidacao*/, /*bCommit*/, /*bCancel*/)
	// Adiciona ao modelo uma estrutura de formulário de edição por campo.
	oModel:AddFields("Z08MASTER", /*cOwner*/, oStruZ08, /*bPreValidacao*/, /*bPosValidacao*/, /*bCarga*/)
	// Adiciona a descricao do Modelo de Dados.
	oModel:SetDescription("Tipo pag x BCO")
	// Adiciona a descricao do Componente do Modelo de Dados.
	oModel:GetModel("Z08MASTER"):SetDescription("Tipo pag x BCO")

	oModel:SetPrimaryKey({"Z08_FILIAL", "Z08_EMP", "Z08_TIPDOC", "Z08_BCO" , "Z08_BCOEMP"})

Return oModel

/*/{Protheus.doc} ViewDef
Monta a View da rotina.

@type	static function
@author	Claudio Guidi
@since	15/04/2025
@return object, objeto da classe FwFormView
/*/
Static Function ViewDef() As Object

	Local oModel	As Object
	Local oStruZ08	As Object
	Local oView		As Object

	// Cria um objeto de Modelo de Dados baseado no ModelDef do fonte informado.
	oModel := FwLoadModel("CAOAZ08")
	// Cria a estrutura a ser usada na View.
	oStruZ08 := FwFormStruct(2, "Z08")
	// Cria o objeto de View.
	oView := FwFormView():New()
	// Define qual o Modelo de dados será utilizado.
	oView:SetModel(oModel)
	// Adiciona no nosso View um controle do tipo FormFields(antiga enchoice).
	oView:AddField("VIEW_Z08", oStruZ08, "Z08MASTER")
	// Criar um "box" horizontal para receber algum elemento da view.
	oView:CreateHorizontalBox("TELA" , 100)
	// Relaciona o ID da View com o "box" para exibicao.
	oView:SetOwnerView("VIEW_Z08", "TELA")

Return oView

