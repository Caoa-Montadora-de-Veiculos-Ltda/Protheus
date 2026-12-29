#INCLUDE 'FWMVCDEF.CH'
#INCLUDE 'TOTVS.CH'
#Include "Protheus.ch"
#Include "TopConn.ch"
//------------------------------------------------------------------
/*/{Protheus.doc} F0101301
			Cadastro de Tipo de Documento CAOA         
@author 	Wanderley M Silva
@since 		25/03/2023
@version 	1.0
@type 		User function
/*/
//-------------------------------------------------------------------
User Function F0101301()
	Local oBrowse as object

	//CriaÃ§Ã£o do objeoto Browse
	oBrowse := FWMBrowse():New()

	//Seta o Alias Browse
	oBrowse:SetAlias('ZE8')
	oBrowse:SetMenuDef("F0101301")

	//Seta a descriÃ§Ã£o do Browse
	oBrowse:SetDescription('Cadastro de Tipo de Documento CAOA')

	//Ativa o Browse
	oBrowse:Activate()

Return()
//-------------------------------------------------------------------
/*/{Protheus.doc} MenuDef
Cadastro de Tipo de Documento CAOA - Menu Funcional
@author Wanderley M Silva
@since 	25/03/2023
/*/
//-------------------------------------------------------------------
Static Function MenuDef()
	Local aRotina as array

	aRotina := {}

	ADD OPTION aRotina TITLE 'Pesquisar'	ACTION 'PesqBrw'				OPERATION 1 ACCESS 0
	ADD OPTION aRotina TITLE 'Visualizar'	ACTION 'VIEWDEF.F0101301'		OPERATION 2 ACCESS 0
	ADD OPTION aRotina TITLE 'Incluir'		ACTION 'VIEWDEF.F0101301'		OPERATION 3 ACCESS 0
	ADD OPTION aRotina TITLE 'Alterar'		ACTION 'VIEWDEF.F0101301'		OPERATION 4 ACCESS 0
	ADD OPTION aRotina TITLE 'Excluir'		ACTION 'VIEWDEF.F0101301'		OPERATION 5 ACCESS 0

Return aRotina
//-------------------------------------------------------------------
/*/{Protheus.doc} ModelDef
Cadastro de Tipo de Documento CAOA - Modelo de Dados
@author Wanderley M Silva
@since 	25/03/2023
/*/
//-------------------------------------------------------------------
Static Function ModelDef()
	// Cria a estrutura a ser usada no Modelo de Dados
	Local oStruZE8 	as object
	Local oModel 	as object

	oStruZE8 	:= FWFormStruct( 1, 'ZE8', /*bAvalCampo*/,/*lViewUsado*/ )

	// Cria o objeto do Modelo de Dados
    oModel 		:= MPFormModel():New('M0101301',/*bPreValidacao*/, {|oModel| ValidaCodigo(oModel)}/*bPosValidacao*/, /*bCommit*/, /*bCancel*/ )


	// Adiciona ao modelo uma estrutura de formulÃ¡rio de ediÃ§Ã£o por campo
	oModel:AddFields( 'ZE8MASTER', /*cOwner*/, oStruZE8, /*bPreValidacao*/, /*bPosValidacao*/, /*bCarga*/ )

	//Chave Primaria
	oModel:SetPrimaryKey( {'ZE8_FILIAL','ZE8_CODIGO'})

	// Adiciona a descricao do Modelo de Dados
	oModel:SetDescription( 'Cadastro de Tipo de Documento CAOA ' )

	// Adiciona a descricao do Componente do Modelo de Dados
	oModel:GetModel( 'ZE8MASTER' ):SetDescription( 'Cadastro de Tipo de Documento CAOA ' )

    //oModel:SetUniqueLine(.T.)

Return oModel
//-------------------------------------------------------------------
/*/{Protheus.doc} ViewDef
Cadastro de Tipo de Documento CAOA - Interface com usuÃ¡rio
@author 	Wanderley M Silva
@since 		25/03/2023
@version 	12.1.33
/*/
//-------------------------------------------------------------------
Static Function ViewDef()

	// Cria um objeto de Modelo de Dados baseado no ModelDef do fonte informado
	Local oModel  	as object
	// Cria a estrutura a ser usada na View
	Local oStruZE8 	as object
	Local oView 	as object

	oModel   := FWLoadModel( 'F0101301' )
	oStruZE8 := FWFormStruct( 2, 'ZE8', /*bAvalCampo*/)

	// Cria o objeto de View
	oView := FWFormView():New()

	// Define qual o Modelo de dados serÃ¡ utilizado
	oView:SetModel( oModel )

	//Adiciona no nosso View um controle do tipo FormFields(antiga enchoice)
	oView:AddField( 'VIEW_ZE8', oStruZE8, 'ZE8MASTER' )

	// Criar um "box" horizontal para receber algum elemento da view
	oView:CreateHorizontalBox( 'SUPERIOR' , 100 )

	// Relaciona o ID da View com o "box" para exibicao
	oView:SetOwnerView( 'VIEW_ZE8', 'SUPERIOR' )

    //Indica se a janela deve ser fechada ao final da operaÃ§Ã£o. Se ele retornar .T. (verdadeiro) fecha a janela
	oView:bCloseOnOK := {|| .F.}

Return oView
/*
	Rotina de validação de codigo existente.
*/
Static Function ValidaCodigo(oModel)

    Local oModelZE8 := oModel:GetModel('ZE8MASTER')
    Local cCodigo   := oModelZE8:GetValue("ZE8_CODIGO") // Obtém o código informado pelo usuário
    Local nOpc      := oModel:GetOperation()
	Local lRet      := .T.
	Local lExclui   := .F.

    // Posiciona o alias na tabela ZE8
    
    If nOpc == 3
        ZE8->(DbSetOrder(1))

        If DbSeek(xFilial("ZE8") + cCodigo) // Busca pelo código com a chave primária
            Help(, , "F0101301", , "Código já cadastrado!", 1, 0, , , , , , {"Informe um código diferente."})
            lRet := .F.
        EndIf
    EndIF

	If nOpc == 5 //Excluir

		RptStatus({|| lExclui := fValidExc(cCodigo)}, "Aguarde...", "Analisando registro, executando rotina...")

		If !lExclui
			Help(, , "F0101301", , "Não é possivel a exclusão, o codigo "+cCodigo+" possui movimentação financeira.", 1, 0, , , , , , {"Exclua a movimentação financeira e tente novamente."})
			lRet := .F.
		Endif
		
	Endif
    
Return lRet 
/*
	Valida se tem movimentaçao no financeiro para permitir ou não exclusão.
*/

Static Function fValidExc(_Cod)

Local cQry      := GetNextAlias()
Local lRetExc   := .T.

	BeginSQL alias cQry

		SELECT SE2.E2_XTPSAP
		FROM  %Table:SE2% SE2       
		WHERE SE2.%NotDel%
		AND SE2.E2_XTPSAP = %Exp:_Cod%

		UNION ALL

		SELECT SE1.E1_XTPSAP
		FROM  %Table:SE1% SE1       
		WHERE SE1.%NotDel%
		AND SE1.E1_XTPSAP = %Exp:_Cod%

		FETCH FIRST 1 ROWS ONLY 

	EndSQL

	(cQry)->(DbGoTop())

	IF (cQry)->(!EOF())
        lRetExc := .F.
	Endif

	(cQry)->(DbCloseArea())

Return lRetExc
