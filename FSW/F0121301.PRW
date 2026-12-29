#INCLUDE 'FWMVCDEF.CH'
#INCLUDE 'TOTVS.CH'
#Include "Protheus.ch"
#Include "TopConn.ch"
//------------------------------------------------------------------
/*/{Protheus.doc} F0121301
			Cadastro de Complemento de Carteira CAOA
@author 	Wanderley M Silva
@since 		13/08/2026
@version 	1.0
@type 		User function
/*/
//-------------------------------------------------------------------
User Function F0121301()
	Local oBrowse as object

	//Criação do objeoto Browse
	oBrowse := FWMBrowse():New()

	//Seta o Alias Browse
	oBrowse:SetAlias('P36')
	oBrowse:SetMenuDef("F0121301")

	//Seta a descrição do Browse
	oBrowse:SetDescription('Complemento de Carteira')

	//Ativa o Browse
	oBrowse:Activate()

Return()
//-------------------------------------------------------------------
/*/{Protheus.doc} MenuDef
Cadastro de Complemento de Carteira CAOA - Menu Funcional
@author Wanderley M Silva
@since 	13/08/2026
/*/
//-------------------------------------------------------------------
Static Function MenuDef()
	Local aRotina as array

	aRotina := {}

	ADD OPTION aRotina TITLE 'Pesquisar'	ACTION 'PesqBrw'				OPERATION 1 ACCESS 0
	ADD OPTION aRotina TITLE 'Visualizar'	ACTION 'VIEWDEF.F0121301'		OPERATION 2 ACCESS 0
	ADD OPTION aRotina TITLE 'Incluir'		ACTION 'VIEWDEF.F0121301'		OPERATION 3 ACCESS 0
	ADD OPTION aRotina TITLE 'Alterar'		ACTION 'VIEWDEF.F0121301'		OPERATION 4 ACCESS 0
	ADD OPTION aRotina TITLE 'Excluir'		ACTION 'VIEWDEF.F0121301'		OPERATION 5 ACCESS 0

Return aRotina
//-------------------------------------------------------------------
/*/{Protheus.doc} ModelDef
Cadastro de Complemento de Carteira CAOA - Modelo de Dados
@author Wanderley M Silva
@since 	13/08/2026
/*/
//-------------------------------------------------------------------
Static Function ModelDef()
	// Cria a estrutura a ser usada no Modelo de Dados
	Local oStruP36 	as object
	Local oModel 	as object

	oStruP36 	:= FWFormStruct( 1, 'P36', /*bAvalCampo*/,/*lViewUsado*/ )

	// Cria o objeto do Modelo de Dados
    oModel 		:= MPFormModel():New('M0121301',/*bPreValidacao*/, {|oModel| ValidaCodigo(oModel)}/*bPosValidacao*/, /*bCommit*/, /*bCancel*/ )


	// Adiciona ao modelo uma estrutura de formulário de edição por campo
	oModel:AddFields( 'P36MASTER', /*cOwner*/, oStruP36, /*bPreValidacao*/, /*bPosValidacao*/, /*bCarga*/ )

	//Chave Primaria
	oModel:SetPrimaryKey( {'P36_FILIAL','P36_CARTEI'})

	// Adiciona a descricao do Modelo de Dados
	oModel:SetDescription( 'Complemento de Carteira' )

	// Adiciona a descricao do Componente do Modelo de Dados
	oModel:GetModel( 'P36MASTER' ):SetDescription( 'Complemento de Carteira' )

    //oModel:SetUniqueLine(.T.)

Return oModel
//-------------------------------------------------------------------
/*/{Protheus.doc} ViewDef
Cadastro de Complemento de Carteira CAOA - Interface com usuário
@author 	Wanderley M Silva
@since 		13/08/2026
@version 	12.1.33
/*/
//-------------------------------------------------------------------
Static Function ViewDef()

	// Cria um objeto de Modelo de Dados baseado no ModelDef do fonte informado
	Local oModel  	as object
	// Cria a estrutura a ser usada na View
	Local oStruP36 	as object
	Local oView 	as object

	oModel   := FWLoadModel( 'F0121301' )
	oStruP36 := FWFormStruct( 2, 'P36', /*bAvalCampo*/)

	// Cria o objeto de View
	oView := FWFormView():New()

	// Define qual o Modelo de dados será utilizado
	oView:SetModel( oModel )

	//Adiciona no nosso View um controle do tipo FormFields(antiga enchoice)
	oView:AddField( 'VIEW_P36', oStruP36, 'P36MASTER' )

	// Criar um "box" horizontal para receber algum elemento da view
	oView:CreateHorizontalBox( 'SUPERIOR' , 100 )

	// Relaciona o ID da View com o "box" para exibicao
	oView:SetOwnerView( 'VIEW_P36', 'SUPERIOR' )

    //Indica se a janela deve ser fechada ao final da operação. Se ele retornar .T. (verdadeiro) fecha a janela
	oView:bCloseOnOK := {|| .F.}

Return oView
/*
	Rotina de validação de carteira já cadastrada e de bloqueio de exclusão
	quando a carteira já possui movimentação no controle bancário (Z20).
*/
Static Function ValidaCodigo(oModel)

    Local oModelP36 := oModel:GetModel('P36MASTER')
    Local cCartei   := oModelP36:GetValue("P36_CARTEI") // Obtém a carteira informada pelo usuário
    Local nOpc      := oModel:GetOperation()
	Local lRet      := .T.
	Local lExclui   := .F.

    // Posiciona o alias na tabela P36

    If nOpc == 3
        P36->(DbSetOrder(1))

        If DbSeek(xFilial("P36") + cCartei) // Busca pela carteira com a chave primária
            Help(, , "F0121301", , "Carteira já cadastrada!", 1, 0, , , , , , {"Informe uma carteira diferente."})
            lRet := .F.
        EndIf
    EndIF

	If nOpc == 5 //Excluir

		RptStatus({|| lExclui := fValidExc(cCartei)}, "Aguarde...", "Analisando registro, executando rotina...")

		If !lExclui
			Help(, , "F0121301", , "Não é possível a exclusão, a carteira "+cCartei+" já possui utilização no controle bancário (títulos, borderôs, remessas ou retornos).", 1, 0, , , , , , {"Inative a carteira em vez de excluí-la."})
			lRet := .F.
		Endif

	Endif

Return lRet
/*
	Valida se a carteira já possui utilização no controle bancário (tabela Z20)
	para permitir ou não a exclusão do registro na P36.
*/

Static Function fValidExc(_Cartei)

Local cQry      := GetNextAlias()
Local lRetExc   := .T.

	BeginSQL alias cQry

		SELECT Z20.Z20_CARTEI
		FROM  %Table:Z20% Z20
		WHERE Z20.%NotDel%
		AND Z20.Z20_FILIAL = %xFilial:Z20%
		AND Z20.Z20_CARTEI = %Exp:_Cartei%

		FETCH FIRST 1 ROWS ONLY

	EndSQL

	(cQry)->(DbGoTop())

	IF (cQry)->(!EOF())
        lRetExc := .F.
	Endif

	(cQry)->(DbCloseArea())

Return lRetExc
