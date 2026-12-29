#INCLUDE 'FWMVCDEF.CH'
#INCLUDE 'TOTVS.CH'
//------------------------------------------------------------------
/*/{Protheus.doc} F0101302
			Perfil Aprovadores x Aprovadores - Financeiro         
@author 	Wanderley M Silva
@since 		25/03/2023
@version 	1.0
@type 		User function
/*/
//-------------------------------------------------------------------
User Function F0101302()
	Local oBrowse as object

	SetKey(VK_F4,{||U_ZSelTpSap()})

	oBrowse := FWMBrowse():New()

	//Seta o Alias Browse
	oBrowse:SetAlias('ZE3')
	oBrowse:SetMenuDef("F0101302")

	oBrowse:SetDescription('Aprovadores - Financeiro')

	//Ativa o Browse
	oBrowse:Activate()
	
	SetKey (VK_F4,{||})

Return()
//-------------------------------------------------------------------
/*/{Protheus.doc} MenuDef
Perfil Aprovadores x Aprovadores - Financeiro - Menu Funcional
@author Wanderley M Silva	
@since 	25/03/2023
/*/
//-------------------------------------------------------------------
Static Function MenuDef()
	Local aRotina as array

	aRotina := {}

	ADD OPTION aRotina TITLE 'Pesquisar'	ACTION 'PesqBrw'			OPERATION 1 ACCESS 0
	ADD OPTION aRotina TITLE 'Visualizar'	ACTION 'VIEWDEF.F0101302'	OPERATION 2 ACCESS 0
	ADD OPTION aRotina TITLE 'Incluir'		ACTION 'VIEWDEF.F0101302'	OPERATION 3 ACCESS 0
	ADD OPTION aRotina TITLE 'Alterar'		ACTION 'VIEWDEF.F0101302'	OPERATION 4 ACCESS 0
	ADD OPTION aRotina TITLE 'Excluir'		ACTION 'VIEWDEF.F0101302'	OPERATION 5 ACCESS 0
	//ADD OPTION aRotina TITLE "Usuarios" 	ACTION "U_ZFINF042" 	    OPERATION 6 ACCESS 0
	//ADD OPTION aRotina TITLE "C.C Vinculado" 	ACTION "U_ZFINF041" 	  OPERATION 6 ACCESS 0
	//ADD OPTION aRotina TITLE 'Imprimir'		ACTION 'VIEWDEF.F0101302'		OPERATION 8 ACCESS 0
	//ADD OPTION aRotina TITLE 'Copiar'		ACTION 'VIEWDEF.F0101302'		OPERATION 9 ACCESS 0

Return aRotina
//-------------------------------------------------------------------
/*/{Protheus.doc} ModelDef
Perfil Aprovadores x Aprovadores - Financeiro - Modelo de Dados
@author Wanderley M Silva
@since 	25/03/2023
/*/
//-------------------------------------------------------------------
Static Function ModelDef()
	// Cria a estrutura a ser usada no Modelo de Dados
	Local oStruZE3 	as object
	Local oStruZE5 	as object
	Local oModel 	as object

	oStruZE3 	:= FWFormStruct( 1, 'ZE3', /*bAvalCampo*/,/*lViewUsado*/ )
	oStruZE5    := FWFormStruct( 1, 'ZE5', /*bAvalCampo*/, /*lViewUsado*/ )

	// Cria o objeto do Modelo de Dados
	oModel 		:= MPFormModel():New('M0101301',/*bPreValidacao*/, {|oModel| ZE3Valid(oModel)}/*bPosValidacao*/, /*bCommit*/, /*bCancel*/ )


	// Adiciona ao modelo uma estrutura de formulÃ¡rio de ediÃ§Ã£o por campo
	oModel:AddFields( 'ZE3MASTER', /*cOwner*/, oStruZE3, /*bPreValidacao*/, /*bPosValidacao*/, /*bCarga*/ )

	oModel:AddGrid( 'ZE5DETAIL', 'ZE3MASTER', oStruZE5, /*bLinePre*/, /*bLinePost*/{ | oMdlG | F0101302LPOS( oMdlG ) }, /*bPreVal*/, /*bPosVal*/, /*BLoad*/ )

	//Chave Primaria
	oModel:SetPrimaryKey( {'ZE3_FILIAL','ZE3_CODIGO'})


	// Faz relaciomaneto entre os compomentes do model
	oModel:SetRelation( 'ZE5DETAIL', { { 'ZE5_FILIAL', 'xFilial( "ZE5" )' }, { 'ZE5_PERFIL', 'ZE3_PERFIL' } }, ZE5->( IndexKey( 1 ) ) )

	// Liga o controle de nao repeticao de linha
	oModel:GetModel( 'ZE5DETAIL' ):SetUniqueLine( { 'ZE5_USER', 'ZE5_CARTEI' } )

	//Abaixo irei bloquear/liberar os campos para edição
	oStruZE5:SetProperty('ZE5_PERFIL' , MODEL_FIELD_WHEN,{|| .F. })

	// Adiciona a descricao do Modelo de Dados
	oModel:SetDescription( 'Perfil Aprovadores x Aprovadores - Financeiro ' )

	// Adiciona a descricao do Componente do Modelo de Dados
	oModel:GetModel( 'ZE3MASTER' ):SetDescription( 'Perfil Aprovadores Financeiro' )
	oModel:GetModel( 'ZE5DETAIL' ):SetDescription( 'Aprovadores' )

Return oModel
//-------------------------------------------------------------------
/*/{Protheus.doc} ViewDef
Perfil Aprovadores x Aprovadores - Financeiro - Interface com usuÃ¡rio
@author 	Wanderley M Silva
@since 		25/03/2023
@version 	12.1.33
/*/
//-------------------------------------------------------------------
Static Function ViewDef()

	// Cria um objeto de Modelo de Dados baseado no ModelDef do fonte informado
	Local oModel  	as object
	// Cria a estrutura a ser usada na View
	Local oStruZE3 	as object
	Local oStruZE5 	as object
	Local oView 	as object

	oModel   := FWLoadModel( 'F0101302' )
	oStruZE3 := FWFormStruct( 2, 'ZE3', /*bAvalCampo*/)
	oStruZE5 := FWFormStruct( 2, 'ZE5',{|cCampo| !(AllTrim(cCampo) == "ZE5_PERFIL")} )

	// Cria o objeto de View
	oView := FWFormView():New()

	// Define qual o Modelo de dados serÃ¡ utilizado
	oView:SetModel( oModel )

	//Adiciona no nosso View um controle do tipo FormFields(antiga enchoice)
	oView:AddField( 'VIEW_ZE3', oStruZE3, 'ZE3MASTER' )

	//Adiciona no nosso View um controle do tipo FormGrid(antiga newgetdados)
	oView:AddGrid(  'VIEW_ZE5', oStruZE5, 'ZE5DETAIL' )

	// Criar um "box" horizontal para receber algum elemento da view
	oView:CreateHorizontalBox( 'SUPERIOR', 30 )
	oView:CreateHorizontalBox( 'INFERIOR', 70 )

	// Relaciona o ID da View com o "box" para exibicao
	oView:SetOwnerView( 'VIEW_ZE3', 'SUPERIOR' )
	oView:SetOwnerView( 'VIEW_ZE5', 'INFERIOR' )

	// Criar novo botao na barra de botoes
	//oView:AddUserButton( 'Inclui Aprovador', 'CLIPS', { |oView| F0101302BUT() } )

	oView:EnableTitleView('VIEW_ZE3','Perfil Fianceiro')
	oView:EnableTitleView('VIEW_ZE5','Aprovadores')

	//Campo incremental
	oView:AddIncrementField('VIEW_ZE5', 'ZE5_NIVEL')

	//Indica se a janela deve ser fechada ao final da operaÃ§Ã£o. Se ele retornar .T. (verdadeiro) fecha a janela
	oView:bCloseOnOK := {|| .F.}

Return oView

//-------------------------------------------------------------------
/*/{Protheus.doc} ZE3Valid
Validações para alteração de Registro
@author 	Wanderley M Silva
@since 		26/03/2023
@version 	12.1.33
/*/
//-------------------------------------------------------------------
Static Function ZE3Valid(oModel)

	Local lRet      := .T.
	Local oModelZE3 := oModel:GetModel( 'ZE3MASTER' )
	Local nOpc      := oModel:GetOperation()
	Local aArea     := GetArea()

	//Capturar o conteudo dos campos

	Local cPerfil	:= oModelZE3:GetValue('ZE3_PERFIL')

	Begin Transaction

		If nOpc == 3 // Inclusao
			If Empty(cPerfil)
				oModelZE3:SetValue('ZE3_PERFIL',ZE3->ZE3_PERFIL) //'21')
			EndIf

			DbSelectArea("ZE3")
			ZE3->(DbSetOrder(1))
			If ZE3->(dbSeek(xFilial('ZE3')+cPerfil))
				Help(, , "ZE3Valid", , "Perfil já : "+Alltrim(ZE3->ZE3_PERFIL)+"-"+Alltrim(ZE3->ZE3_DESCRI)+" ja foi informada para esta filial!", 1, 0, , , , , , {"Corrija a informação."})
				lRet := .F.
			Else
				lRet := .T.
			EndIf
		EndIf

		If !lRet
			DisarmTransaction()
		EndIf

	End Transaction

	RestArea(aArea)

	FwModelActive( oModel, .T. )

Return lRet


//-------------------------------------------------------------------
Static Function F0101302LPOS( oModelGrid )
	Local lRet       := .T.
	Local oModel     := oModelGrid:GetModel()
	Local nOperation := oModel:GetOperation()
	Local aArea      := GetArea()


	//Local cPerfil	:= FwFldGet('ZE5_PERFIL')
	Local cUser		:= FwFldGet('ZE5_USER')
	Local cNivel	:= FwFldGet('ZE5_NIVEL')
	Local cTPSAP	:= FwFldGet('ZE5_TPSAP')


	If nOperation == MODEL_OPERATION_INSERT .OR. nOperation == MODEL_OPERATION_UPDATE

		Begin Transaction

			IF Empty(UsrRetMail(cUser))
				Help(, , "ZE5Valid", , "O aprovador não possui e-mail no cadastro de usuários!", 1, 0, , , , , , {"Solicite o cadastramento do e-mail deste usuário ao setor responsável."})
				lRet := .F.
			EndIf

			If Empty(cUser)
				Help(, , "ZE5Valid", , "O campo Chave é obrigatório!", 1, 0, , , , , , {"Corrija a informação."})
				lRet := .F.
			EndIf

			If Empty(cNivel)
				Help(, , "ZE5Valid", , "O campo Nivel é obrigatório!", 1, 0, , , , , , {"Corrija a informação."})
				lRet := .F.
			EndIf

			If Empty(cTPSAP)
				Help(, , "ZE5Valid", , "O campo Tipo Doc. CAOA é obrigatório!", 1, 0, , , , , , {"Corrija a informação."})
				lRet := .F.
			Else
				/*ZE8->(DbSetOrder(1))

				If !ZE8->(DbSeek(xFilial("ZE8") + cTPSAP)) // Busca pelo código com a chave primária
					Help(, , "ZE5Valid", , "Tipo Doc. CAOA não cadastrado", 1, 0, , , , , , {"Corrija a informação."})
					lRet := .F.
				EndIf*/
			EndIf

			If !lRet
				DisarmTransaction()
			EndIf

		End Transaction

		RestArea(aArea)

	EndIf

Return lRet

/*/{Protheus.doc} User Function ZSelTpSap
    Tela para seleção de Tipo SAP (ZE5_TPSAP), baseado nos registros da ZE8.
@type function
@version 1.0
@author Wanderley M Silva
@since 16/06/2025
@return cSel, Código escolhido pelo usuário (ZE8_CODIGO)
/*/

User Function ZSelTpSap()
    Local aArea     := {}
    Local aOpc      := {}
    Local cRet      := ""
    Local aRet      := {}
    Local cTitulo   := "Seleção de Tipo CAOA"
    Local cAlias    := "ZE8"
    Local cSel      := ""
	Local i
		

	if __Readvar == "M->ZE5_TPSAP"

		aArea     :=FWGetArea()	

		// Abre a tabela ZE8
		dbSelectArea("ZE8")
		(cAlias)->(DbGoTop())
		// Monta as opções (descrições)
		While !(cAlias)->(Eof())
			IF (cAlias)->ZE8_GERAWF = "S"
				aAdd(aOpc, (cAlias)->ZE8_DESCRI)
				cRet += Padr( (cAlias)->ZE8_CODIGO, 3)
			EndIF
			(cAlias)->(DbSkip())
		EndDo

		(cAlias)->(DbCloseArea())

			// Chama a tela de opções
		If F_Opcoes(@aRet       ,;    // uVarRet
					cTitulo     ,;    // cTitulo
					aOpc        ,;    // aOpcoes
					cRet        ,;    // aCodigos
					12          ,;    // nLin1
					49          ,;    // nCol1
					.F.         ,;    // l1Elem
					3           ,;    // nTam
					999         ,;    // nElemRet
					.T.         ,;    // lMultSelect
					.F.         ,;    // lComboBox
					Nil         ,;    // cCampo
					.F.         ,;    // lNotOrdena
					.F.         ,;    // lNotPesq
					.T.         ,;    // lForceRe
					Nil          ) // F3

			If !empty(aRet)
				For i := 1 to len(aRet)
					cSel += AllTrim(aRet[i])+","
				Next

				//SetMemVar("ZE5_TPSAP",cSel)
				//FwFldPut("ZE5_TPSAP", cSel)
				M->ZE5_TPSAP := cSel
					
			EndIf
		EndIf

    	FWRestArea(aArea)

	Endif

Return(.T.)


//-----------------------------------------------------------------------------
/*/{Protheus.doc} CheckWF
Verifica o status do parâmetro de Workflow de Aprovação (COA_WFAPRV).
Se estiver desativado (.F.), pergunta ao usuário se deseja ativá-lo.
Se o usuário confirmar, o parâmetro é alterado para .T. no SX6.
@type User Function
@author Wanderley M Silva
@since 18/08/2025
@version 1.0
@history 18/08/2025; Wanderley M Silva; Criação da função.
@return lAtivo, Logical, Retorna o status final do parâmetro (.T. ou .F.).
/*/
//-----------------------------------------------------------------------------
User Function CheckWF()
	//--- Declaração de Variáveis ---
	Local lValorAtual As Logical
	Local lRetorno    As Logical
	Local cPergunta   As Character
	Local aAreaSX6    As Array
	//--- Inicialização de Variáveis ---
	lValorAtual := SuperGetMv("COA_WFAPRV",, .T.)
	lRetorno    := lValorAtual
	cPergunta   := "O Workflow de Aprovação (parâmetro COA_WFAPRV) está desativado." + CHR(13) + CHR(10) + "Deseja ativá-lo agora para prosseguir?"
	aAreaSX6    := FWGetArea()

	// B-) Se o parâmetro estiver .F.
	If !lValorAtual
		
		// Pergunta ao usuário se deseja ativar
		If FWAlertYesNo(cPergunta, "Ativar Workflow?")
			
			// C-) Caso o usuário clique em SIM
			DbSelectArea("SX6")
			SX6->(DbSetOrder(1)) // Ordem por Filial + Parâmetro

			// Tenta posicionar no parâmetro
			If SX6->(DbSeek(SPACE(LEN(cFilAnt)) + "COA_WFAPRV"))
				
				RecLock("SX6", .F.)
					SX6->X6_CONTEUD := ".T." // Altera o conteúdo para .T. (Ativado)
					SX6->X6_CONTSPA := ".T." // Altera o conteúdo para .T. (Ativado)
					SX6->X6_CONTENG := ".T." // Altera o conteúdo para .T. (Ativado)
				SX6->(MsUnlock())
				
				FWAlertInfo("O parâmetro de Workflow foi ativado com sucesso!", "Parâmetro Atualizado")
				
				// Define o retorno da função como .T.
				lRetorno := .T.
				
			Else
				FWAlertError("Parâmetro COA_WFAPRV não foi encontrado na tabela SX6!", "Erro")
			Endif
		
		// D-) Caso o usuário clique em NÃO, o lRetorno continua .F., como definido no início.
		
		EndIf
	
	EndIf

	FWRestArea(aAreaSX6)
	
Return lRetorno
