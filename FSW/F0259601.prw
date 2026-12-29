#INCLUDE 'FWMVCDEF.CH'
#INCLUDE 'TOTVS.CH'
//------------------------------------------------------------------
/*/{Protheus.doc} F0259601
			Amarração Departamento X Finalidade    
@author 	Wanderley M Silva
@since 		02/03/2026
@version 	1.0
@type 		User function
/*/
//-------------------------------------------------------------------
User Function F0259601()
	Local oBrowse as object

	//CriaÃ§Ã£o do objeoto Browse
	oBrowse := FWMBrowse():New()

	//Seta o Alias Browse
	oBrowse:SetAlias('P75')
	oBrowse:SetMenuDef("F0259601")

	//Seta a descriÃ§Ã£o do Browse
	oBrowse:SetDescription('Amarração Depto x Finalidade')

	//Ativa o Browse
	oBrowse:Activate()

Return()
//-------------------------------------------------------------------
/*/{Protheus.doc} MenuDef
Amarração Departamento X Finalidade     - Menu Funcional
@author Wanderley M Silva	
@since 	02/03/2026
/*/
//-------------------------------------------------------------------
Static Function MenuDef()
	Local aRotina as array

	aRotina := {}

	ADD OPTION aRotina TITLE 'Pesquisar'	ACTION 'PesqBrw'			OPERATION 1 ACCESS 0
	ADD OPTION aRotina TITLE 'Visualizar'	ACTION 'VIEWDEF.F0259601'	OPERATION 2 ACCESS 0
	ADD OPTION aRotina TITLE 'Incluir'		ACTION 'VIEWDEF.F0259601'	OPERATION 3 ACCESS 0
	ADD OPTION aRotina TITLE 'Alterar'		ACTION 'VIEWDEF.F0259601'	OPERATION 4 ACCESS 0
	ADD OPTION aRotina TITLE 'Excluir'		ACTION 'VIEWDEF.F0259601'	OPERATION 5 ACCESS 0
	ADD OPTION aRotina TITLE 'Imprimir'		ACTION 'VIEWDEF.F0259601'	OPERATION 8 ACCESS 0
	ADD OPTION aRotina TITLE 'Copiar'		ACTION 'VIEWDEF.F0259601'	OPERATION 9 ACCESS 0
	
	ADD OPTION aRotina TITLE 'Departamentos' ACTION 'CSAA100()'	    OPERATION 8 ACCESS 0
	ADD OPTION aRotina TITLE 'Finalidades'	 ACTION 'U_F0259602()'	OPERATION 8 ACCESS 0
	

Return aRotina
//-------------------------------------------------------------------
/*/{Protheus.doc} ModelDef
Amarração Departamento X Finalidade     - Modelo de Dados
@author Wanderley M Silva
@since 	02/03/2026
/*/
//-------------------------------------------------------------------
Static Function ModelDef()
	// Cria a estrutura a ser usada no Modelo de Dados
	Local oStruP75 	as object
	Local oStruP76 	as object
	Local oModel 	as object
    Local aGatilhos as array
    Local aGat      as array
    Local nAtual    as numeric


    aGatilhos := {}
    aGat      := {}
    nAtual    := 0

	oStruP75 	:= FWFormStruct( 1, 'P75', /*bAvalCampo*/,/*lViewUsado*/ )
	oStruP76    := FWFormStruct( 1, 'P76', /*bAvalCampo*/, /*lViewUsado*/ )


	aAdd(aGatilhos, FWStruTriggger( ;
		"P75_DEPTO",;                              //Campo Origem
        "P75_DESCRI",;                              //Campo Destino
        "Posicione('SQB',1,xFILIAL('SQB')+FwFldGet('P75_DEPTO'),'QB_DESCRIC')",;                            //Regra de Preenchimento
        .F.,;                                       //Irá Posicionar?
        "",;                                        //Alias de Posicionamento
        0,;                                         //Índice de Posicionamento
        '',;                                        //Chave de Posicionamento
        NIL,;                                       //Condição para execução do gatilho
        "01");                                      //Sequência do gatilho
        )

	aAdd(aGat, FWStruTriggger( ;
		"P76_FINALI",;                              //Campo Origem
        "P76_DESCRI",;                              //Campo Destino
        'Posicione("SX5", 1, FWxFilial("SX5") + "ZF" + FwFldGet("P76_FINALI"), "X5_DESCRI")',;                            //Regra de Preenchimento
        .F.,;                                       //Irá Posicionar?
        "",;                                        //Alias de Posicionamento
        0,;                                         //Índice de Posicionamento
        '',;                                        //Chave de Posicionamento
        NIL,;                                       //Condição para execução do gatilho
        "03");                                      //Sequência do gatilho
        )

	aAdd(aGat, FWStruTriggger( ;
		"P76_CONTA",;                              //Campo Origem
        "P76_DCONTA",;                              //Campo Destino
        "Posicione('CT1',1,xFilial('CT1')+FwFldGet('P76_CONTA'),'CT1_DESC01')",;                            //Regra de Preenchimento
        .F.,;                                       //Irá Posicionar?
        "",;                                        //Alias de Posicionamento
        0,;                                         //Índice de Posicionamento
        '',;                                        //Chave de Posicionamento
        NIL,;                                       //Condição para execução do gatilho
        "04");                                      //Sequência do gatilho
        )

	aAdd(aGat, FWStruTriggger( ;
		"P76_NATURE",;                              //Campo Origem
        "P76_DNATUR",;                              //Campo Destino
        'Posicione("SED", 1, FwXFilial("SED") +FwFldGet("P76_NATURE"), "ED_DESCRIC")',;                            //Regra de Preenchimento
        .F.,;                                       //Irá Posicionar?
        "",;                                        //Alias de Posicionamento
        0,;                                         //Índice de Posicionamento
        '',;                                        //Chave de Posicionamento
        NIL,;                                       //Condição para execução do gatilho
        "05");                                      //Sequência do gatilho
        )

	aAdd(aGat, FWStruTriggger( ;
		"P76_NATURE",;                              //Campo Origem
        "P76_TPDOC",;                              //Campo Destino
        'Posicione("SED", 1, FwXFilial("SED") +FwFldGet("P76_NATURE"), "ED_XTIPO")',;                            //Regra de Preenchimento
        .F.,;                                       //Irá Posicionar?
        "",;                                        //Alias de Posicionamento
        0,;                                         //Índice de Posicionamento
        '',;                                        //Chave de Posicionamento
        NIL,;                                       //Condição para execução do gatilho
        "06");                                      //Sequência do gatilho
        )

	aAdd(aGat, FWStruTriggger( ;
		"P76_TPDOC",;                              //Campo Origem
        "P76_DTPDOC",;                              //Campo Destino
        'Posicione("ZE8", 1, FwXFilial("ZE8") +FwFldGet("P76_TPDOC"), "ZE8_DESCRI")',;                            //Regra de Preenchimento
        .F.,;                                       //Irá Posicionar?
        "",;                                        //Alias de Posicionamento
        0,;                                         //Índice de Posicionamento
        '',;                                        //Chave de Posicionamento
        NIL,;                                       //Condição para execução do gatilho
        "07");                                      //Sequência do gatilho
        )


	aAdd(aGat, FWStruTriggger( ;
		"P76_CCUSTO",;                              //Campo Origem
        "P76_DCCUST",;                              //Campo Destino
        'Posicione("CTT", 1, FwXFilial("ZE8") +FwFldGet("P76_CCUSTO"), "CTT_DESC01")',;                            //Regra de Preenchimento
        .F.,;                                       //Irá Posicionar?
        "",;                                        //Alias de Posicionamento
        0,;                                         //Índice de Posicionamento
        '',;                                        //Chave de Posicionamento
        NIL,;                                       //Condição para execução do gatilho
        "08");                                      //Sequência do gatilho
        )

	For nAtual := 1 To Len(aGatilhos)
		oStruP75:AddTrigger( ;
			aGatilhos[nAtual][01],; //Campo Origem
    		aGatilhos[nAtual][02],; //Campo Destino
	    	aGatilhos[nAtual][03],; //Bloco de código na validação da execução do gatilho
		    aGatilhos[nAtual][04];  //Bloco de código de execução do gatilho
		)
	Next

	For nAtual := 1 To Len(aGat)
		oStruP76:AddTrigger( ;
			aGat[nAtual][01],; //Campo Origem
    		aGat[nAtual][02],; //Campo Destino
	    	aGat[nAtual][03],; //Bloco de código na validação da execução do gatilho
		    aGat[nAtual][04];  //Bloco de código de execução do gatilho
		)
	Next

	// Cria o objeto do Modelo de Dados
	oModel 		:= MPFormModel():New('M0101301',/*bPreValidacao*/, {|oModel| P75Valid(oModel)}/*bPosValidacao*/, /*bCommit*/, /*bCancel*/ )


	// Adiciona ao modelo uma estrutura de formulÃ¡rio de ediÃ§Ã£o por campo
	oModel:AddFields( 'P75MASTER', /*cOwner*/, oStruP75, /*bPreValidacao*/, /*bPosValidacao*/, /*bCarga*/ )

	oModel:AddGrid( 'P76DETAIL', 'P75MASTER', oStruP76, /*bLinePre*/, /*bLinePost*/{ | oMdlG | F0259601LPOS( oMdlG ) }, /*bPreVal*/, /*bPosVal*/, /*BLoad*/ )

	//Chave Primaria
	oModel:SetPrimaryKey( {'P75_FILIAL','P75_DEPTO'})


	// Faz relaciomaneto entre os compomentes do model
	oModel:SetRelation( 'P76DETAIL', { { 'P76_FILIAL', 'xFilial( "P76" )' }, { 'P76_DEPTO', 'P75_DEPTO' } }, P76->( IndexKey( 1 ) ) )

	// Liga o controle de nao repeticao de linha
	oModel:GetModel( 'P76DETAIL' ):SetUniqueLine( { 'P76_FILIAL','P76_DEPTO','P76_FINALI','P76_CONTA','P76_NATURE','P76_TPDOC' } )

	//Abaixo irei bloquear/liberar os campos para edição
	oStruP76:SetProperty('P76_DEPTO' , MODEL_FIELD_WHEN,{|| .F. })

	// Adiciona a descricao do Modelo de Dados
	oModel:SetDescription( 'Amarração Departamento X Finalidade     ' )

	// Adiciona a descricao do Componente do Modelo de Dados
	oModel:GetModel( 'P75MASTER' ):SetDescription( 'Departamento' )
	oModel:GetModel( 'P76DETAIL' ):SetDescription( 'Finalidade' )

Return oModel
//-------------------------------------------------------------------
/*/{Protheus.doc} ViewDef
Amarração Departamento X Finalidade     - Interface com usuÃ¡rio
@author 	Wanderley M Silva
@since 		02/03/2026
@version 	12.1.33
/*/
//-------------------------------------------------------------------
Static Function ViewDef()

	// Cria um objeto de Modelo de Dados baseado no ModelDef do fonte informado
	Local oModel  	as object
	// Cria a estrutura a ser usada na View
	Local oStruP75 	as object
	Local oStruP76 	as object
	Local oView 	as object

	oModel   := FWLoadModel( 'F0259601' )
	oStruP75 := FWFormStruct( 2, 'P75', /*bAvalCampo*/)
	oStruP76 := FWFormStruct( 2, 'P76',{|cCampo| !(AllTrim(cCampo) == "P76_DEPTO")} )

	// Cria o objeto de View
	oView := FWFormView():New()

	// Define qual o Modelo de dados serÃ¡ utilizado
	oView:SetModel( oModel )

	//Adiciona no nosso View um controle do tipo FormFields(antiga enchoice)
	oView:AddField( 'VIEW_P75', oStruP75, 'P75MASTER' )

	//Adiciona no nosso View um controle do tipo FormGrid(antiga newgetdados)
	oView:AddGrid(  'VIEW_P76', oStruP76, 'P76DETAIL' )

	// Criar um "box" horizontal para receber algum elemento da view
	oView:CreateHorizontalBox( 'SUPERIOR', 30 )
	oView:CreateHorizontalBox( 'INFERIOR', 70 )

	// Relaciona o ID da View com o "box" para exibicao
	oView:SetOwnerView( 'VIEW_P75', 'SUPERIOR' )
	oView:SetOwnerView( 'VIEW_P76', 'INFERIOR' )

	// Criar novo botao na barra de botoes
	//oView:AddUserButton( 'Inclui Aprovador', 'CLIPS', { |oView| F0259601BUT() } )

	oView:EnableTitleView('VIEW_P75','Departamento')
	oView:EnableTitleView('VIEW_P76','Finalidade')

	//Campo incremental
	oView:AddIncrementField('VIEW_P76', 'P76_NIVEL')

	//Indica se a janela deve ser fechada ao final da operaÃ§Ã£o. Se ele retornar .T. (verdadeiro) fecha a janela
	oView:bCloseOnOK := {|| .F.}

Return oView

//-------------------------------------------------------------------
/*/{Protheus.doc} P75Valid
Validações para alteração de Registro
@author 	Wanderley M Silva
@since 		26/03/2023
@version 	12.1.33
/*/
//-------------------------------------------------------------------
Static Function P75Valid(oModel)

	Local lRet      := .T.
	Local oModelP75 := oModel:GetModel( 'P75MASTER' )
	Local nOpc      := oModel:GetOperation()
	Local aArea     := GetArea()

	//Capturar o conteudo dos campos

	Local cDepto	:= oModelP75:GetValue('P75_DEPTO')

	Begin Transaction

		If nOpc == 3 // Inclusao
			If Empty(cDepto)
				oModelP75:SetValue('P75_DEPTO',P75->P75_DEPTO) //'21')
			EndIf

			DbSelectArea("P75")
			P75->(DbSetOrder(1))
			If P75->(dbSeek(xFilial('P75')+cDepto))
				Help(, , "P75Valid", , "Departamento: "+Alltrim(P75->P75_DEPTO)+"-"+Alltrim(P75->P75_DESCRI)+" ja foi informado para esta filial!", 1, 0, , , , , , {"Corrija a informação."})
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
Static Function F0259601LPOS( oModelGrid )
	Local lRet       := .T.
	//Local oModel     := oModelGrid:GetModel()
	//Local nOperation := oModel:GetOperation()
	//Local aArea      := GetArea()


	//Local cDepto	:= FwFldGet('P76_DEPTO')
	//Local cUser		:= FwFldGet('P76_USER')
	//Local cNivel	:= FwFldGet('P76_NIVEL')
	//Local cTPSAP	:= FwFldGet('P76_TPSAP')

    /*
	If nOperation == MODEL_OPERATION_INSERT .OR. nOperation == MODEL_OPERATION_UPDATE

		Begin Transaction

			IF Empty(UsrRetMail(cUser))
				Help(, , "P76Valid", , "O aprovador não possui e-mail no cadastro de usuários!", 1, 0, , , , , , {"Solicite o cadastramento do e-mail deste usuário ao setor responsável."})
				lRet := .F.
			EndIf

			If Empty(cUser)
				Help(, , "P76Valid", , "O campo Chave é obrigatório!", 1, 0, , , , , , {"Corrija a informação."})
				lRet := .F.
			EndIf

			If Empty(cNivel)
				Help(, , "P76Valid", , "O campo Nivel é obrigatório!", 1, 0, , , , , , {"Corrija a informação."})
				lRet := .F.
			EndIf

			If Empty(cTPSAP)
				Help(, , "P76Valid", , "O campo Tipo Doc. CAOA é obrigatório!", 1, 0, , , , , , {"Corrija a informação."})
				lRet := .F.
			Else
				/*ZE8->(DbSetOrder(1))

				If !ZE8->(DbSeek(xFilial("ZE8") + cTPSAP)) // Busca pelo código com a chave primária
					Help(, , "P76Valid", , "Tipo Doc. CAOA não cadastrado", 1, 0, , , , , , {"Corrija a informação."})
					lRet := .F.
				EndIf
			EndIf

			If !lRet
				DisarmTransaction()
			EndIf

		End Transaction

		RestArea(aArea)

	EndIf
    */

Return lRet

