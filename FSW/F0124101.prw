#INCLUDE 'FWMVCDEF.CH'
#INCLUDE 'TOTVS.CH'

//------------------------------------------------------------------
/*/{Protheus.doc} F0124101
			Amarração Departamento X Finalidade    
@author 	Renato B
@since 		08/09/2026
@version 	1.0
@type 		User function
/*/
//-------------------------------------------------------------------
User Function F0124101()
	Local oBrowse as object

	//Criação do objeto Browse
	oBrowse := FWMBrowse():New()

	//Seta o Alias Browse
	oBrowse:SetAlias('P28')
	oBrowse:SetMenuDef("F0124101")

	//Seta a descrição do Browse
	oBrowse:SetDescription('Amarração Depto x Finalidade (CR)')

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
	ADD OPTION aRotina TITLE 'Visualizar'	ACTION 'VIEWDEF.F0124101'	OPERATION 2 ACCESS 0
	ADD OPTION aRotina TITLE 'Incluir'		ACTION 'VIEWDEF.F0124101'	OPERATION 3 ACCESS 0
	ADD OPTION aRotina TITLE 'Alterar'		ACTION 'VIEWDEF.F0124101'	OPERATION 4 ACCESS 0
	ADD OPTION aRotina TITLE 'Excluir'		ACTION 'VIEWDEF.F0124101'	OPERATION 5 ACCESS 0
	ADD OPTION aRotina TITLE 'Imprimir'		ACTION 'VIEWDEF.F0124101'	OPERATION 8 ACCESS 0
	ADD OPTION aRotina TITLE 'Copiar'		ACTION 'VIEWDEF.F0124101'	OPERATION 9 ACCESS 0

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
	Local oStruP28  as object
	Local oStruP29  as object
	Local oModel    as object
	Local aGatilhos as array
	Local aGat      as array
	Local nAtual    as numeric
	Local bCommit   as Block
	Local b29Valid  as Block

	bCommit   := {|model| CommitData(model)}
	b29Valid  := {|model| P29DupVld(model)}
	aGatilhos := {}
	aGat      := {}
	nAtual    := 0

	oStruP28 	:= FWFormStruct( 1, 'P28', /*bAvalCampo*/,/*lViewUsado*/ )
	oStruP29    := FWFormStruct( 1, 'P29', /*bAvalCampo*/, /*lViewUsado*/ )


	aAdd(aGatilhos, FWStruTriggger( ;
		"P28_DEPTO",;                              //Campo Origem
	"P28_DESCRI",;                              //Campo Destino
	"Posicione('SQB',1,xFILIAL('SQB')+FwFldGet('P28_DEPTO'),'QB_DESCRIC')",;                            //Regra de Preenchimento
	.F.,;                                       //Irá Posicionar?
	"",;                                        //Alias de Posicionamento
	0,;                                         //Índice de Posicionamento
	'',;                                        //Chave de Posicionamento
	NIL,;                                       //Condição para execução do gatilho
	"01");                                      //Sequência do gatilho
	)

	aAdd(aGat, FWStruTriggger( ;
		"P29_FINALI",;                              //Campo Origem
	"P29_DESCRI",;                              //Campo Destino
	'Posicione("SX5", 1, FWxFilial("SX5") + "ZF" + FwFldGet("P29_FINALI"), "X5_DESCRI")',;                            //Regra de Preenchimento
	.F.,;                                       //Irá Posicionar?
	"",;                                        //Alias de Posicionamento
	0,;                                         //Índice de Posicionamento
	'',;                                        //Chave de Posicionamento
	NIL,;                                       //Condição para execução do gatilho
	"03");                                      //Sequência do gatilho
	)

	aAdd(aGat, FWStruTriggger( ;
		"P29_CONTA",;                              //Campo Origem
	"P29_DCONTA",;                              //Campo Destino
	"Posicione('CT1',1,xFilial('CT1')+FwFldGet('P29_CONTA'),'CT1_DESC01')",;                            //Regra de Preenchimento
	.F.,;                                       //Irá Posicionar?
	"",;                                        //Alias de Posicionamento
	0,;                                         //Índice de Posicionamento
	'',;                                        //Chave de Posicionamento
	NIL,;                                       //Condição para execução do gatilho
	"04");                                      //Sequência do gatilho
	)

	aAdd(aGat, FWStruTriggger( ;
		"P29_NATURE",;                              //Campo Origem
	"P29_DNATUR",;                              //Campo Destino
	'Posicione("SED", 1, FwXFilial("SED") +FwFldGet("P29_NATURE"), "ED_DESCRIC")',;                            //Regra de Preenchimento
	.F.,;                                       //Irá Posicionar?
	"",;                                        //Alias de Posicionamento
	0,;                                         //Índice de Posicionamento
	'',;                                        //Chave de Posicionamento
	NIL,;                                       //Condição para execução do gatilho
	"05");                                      //Sequência do gatilho
	)

	aAdd(aGat, FWStruTriggger( ;
		"P29_NATURE",;                              //Campo Origem
	"P29_TPDOC",;                              //Campo Destino
	'Posicione("SED", 1, FwXFilial("SED") +FwFldGet("P29_NATURE"), "ED_XTIPO")',;                            //Regra de Preenchimento
	.F.,;                                       //Irá Posicionar?
	"",;                                        //Alias de Posicionamento
	0,;                                         //Índice de Posicionamento
	'',;                                        //Chave de Posicionamento
	NIL,;                                       //Condição para execução do gatilho
	"06");                                      //Sequência do gatilho
	)

	aAdd(aGat, FWStruTriggger( ;
		"P29_TPDOC",;                              //Campo Origem
	"P29_DTPDOC",;                              //Campo Destino
	'Posicione("ZE8", 1, FwXFilial("ZE8") +FwFldGet("P29_TPDOC"), "ZE8_DESCRI")',;                            //Regra de Preenchimento
	.F.,;                                       //Irá Posicionar?
	"",;                                        //Alias de Posicionamento
	0,;                                         //Índice de Posicionamento
	'',;                                        //Chave de Posicionamento
	NIL,;                                       //Condição para execução do gatilho
	"07");                                      //Sequência do gatilho
	)


	aAdd(aGat, FWStruTriggger( ;
		"P29_CCUSTO",;                              //Campo Origem
	"P29_DCCUST",;                              //Campo Destino
	'Posicione("CTT", 1, FwXFilial("ZE8") +FwFldGet("P29_CCUSTO"), "CTT_DESC01")',;                            //Regra de Preenchimento
	.F.,;                                       //Irá Posicionar?
	"",;                                        //Alias de Posicionamento
	0,;                                         //Índice de Posicionamento
	'',;                                        //Chave de Posicionamento
	NIL,;                                       //Condição para execução do gatilho
	"08");                                      //Sequência do gatilho
	)

	For nAtual := 1 To Len(aGatilhos)
		oStruP28:AddTrigger( ;
			aGatilhos[nAtual][01],; //Campo Origem
		aGatilhos[nAtual][02],; //Campo Destino
		aGatilhos[nAtual][03],; //Bloco de código na validação da execução do gatilho
		aGatilhos[nAtual][04];  //Bloco de código de execução do gatilho
		)
	Next

	For nAtual := 1 To Len(aGat)
		oStruP29:AddTrigger( ;
			aGat[nAtual][01],; //Campo Origem
		aGat[nAtual][02],; //Campo Destino
		aGat[nAtual][03],; //Bloco de código na validação da execução do gatilho
		aGat[nAtual][04];  //Bloco de código de execução do gatilho
		)
	Next

	// Cria o objeto do Modelo de Dados
	oModel 		:= MPFormModel():New('M0101301',/*bPreValidacao*/, {|oModel| P28Valid(oModel)}/*bPosValidacao*/, bCommit, /*bCancel*/ )


	// Adiciona ao modelo uma estrutura de formulário de edição por campo
	oModel:AddFields( 'P28MASTER', /*cOwner*/, oStruP28, /*bPreValidacao*/, /*bPosValidacao*/, /*bCarga*/ )

	oModel:AddGrid( 'P29DETAIL', 'P28MASTER', oStruP29, /*bLinePre*/, /*bLinePost*/, /*bPreVal*/, b29Valid, /*BLoad*/ )

	//Chave Primaria
	oModel:SetPrimaryKey( {'P28_FILIAL','P28_DEPTO'})

	// Faz relacionamento entre os componentes do model
	oModel:SetRelation( 'P29DETAIL', { { 'P29_FILIAL', 'xFilial( "P29" )' }, { 'P29_DEPTO', 'P28_DEPTO' } }, P29->( IndexKey( 1 ) ) )

	// Liga o controle de nao repeticao de linha
	oModel:GetModel( 'P29DETAIL' ):SetUniqueLine( { 'P29_FILIAL','P29_DEPTO','P29_FINALI' } )

	//Abaixo irei bloquear/liberar os campos para edição
	oStruP29:SetProperty('P29_DEPTO' , MODEL_FIELD_WHEN,{|| .F. })

	// Adiciona a descricao do Modelo de Dados
	oModel:SetDescription( 'Amarração Departamento X Finalidade     ' )

	// Adiciona a descricao do Componente do Modelo de Dados
	oModel:GetModel( 'P28MASTER' ):SetDescription( 'Departamento' )
	oModel:GetModel( 'P29DETAIL' ):SetDescription( 'Finalidade' )

Return oModel
//-------------------------------------------------------------------
/*/{Protheus.doc} ViewDef
Amarração Departamento X Finalidade     - Interface com usuário
@author 	Wanderley M Silva
@since 		02/03/2026
@version 	12.1.33
/*/
//-------------------------------------------------------------------
Static Function ViewDef()

	// Cria um objeto de Modelo de Dados baseado no ModelDef do fonte informado
	Local oModel  	as object
	// Cria a estrutura a ser usada na View
	Local oStruP28 	as object
	Local oStruP29 	as object
	Local oView 	as object

	oModel   := FWLoadModel( 'F0124101' )
	oStruP28 := FWFormStruct( 2, 'P28', /*bAvalCampo*/)
	oStruP29 := FWFormStruct( 2, 'P29',{|cCampo| !(AllTrim(cCampo) == "P29_DEPTO")} )

	// Cria o objeto de View
	oView := FWFormView():New()

	// Define qual o Modelo de dados será utilizado
	oView:SetModel( oModel )

	//Adiciona no nosso View um controle do tipo FormFields(antiga enchoice)
	oView:AddField( 'VIEW_P28', oStruP28, 'P28MASTER' )

	//Adiciona no nosso View um controle do tipo FormGrid(antiga newgetdados)
	oView:AddGrid(  'VIEW_P29', oStruP29, 'P29DETAIL' )

	// Criar um "box" horizontal para receber algum elemento da view
	oView:CreateHorizontalBox( 'SUPERIOR', 30 )
	oView:CreateHorizontalBox( 'INFERIOR', 70 )

	// Relaciona o ID da View com o "box" para exibicao
	oView:SetOwnerView( 'VIEW_P28', 'SUPERIOR' )
	oView:SetOwnerView( 'VIEW_P29', 'INFERIOR' )

	oView:EnableTitleView('VIEW_P28','Departamento')
	oView:EnableTitleView('VIEW_P29','Finalidade')

	//Campo incremental
	oView:AddIncrementField('VIEW_P29', 'P29_NIVEL')

	//Indica se a janela deve ser fechada ao final da operação. Se ele retornar .T. (verdadeiro) fecha a janela
	oView:bCloseOnOK := {|| .F.}

Return oView

//-------------------------------------------------------------------
/*/{Protheus.doc} P28Valid
Validações para alteração de Registro
@author 	Wanderley M Silva
@since 		26/03/2023
@version 	12.1.33
/*/
//-------------------------------------------------------------------
Static Function P28Valid(oModel)

	Local lRet      := .T.
	Local oModelP28 := oModel:GetModel( 'P28MASTER' )
	Local nOpc      := oModel:GetOperation()
	Local aArea     := GetArea()

	//Capturar o conteudo dos campos

	Local cDepto	:= oModelP28:GetValue('P28_DEPTO')

	Begin Transaction

		If nOpc == 3 // Inclusao
			If Empty(cDepto)
				oModelP28:SetValue('P28_DEPTO',P28->P28_DEPTO) //'21')
			EndIf

			DbSelectArea("P28")
			P28->(DbSetOrder(1))
			If P28->(dbSeek(xFilial('P28')+cDepto))
				Help(, , "P28Valid", , "Departamento: "+Alltrim(P28->P28_DEPTO)+"-"+Alltrim(P28->P28_DESCRI)+" ja foi informado para esta filial!", 1, 0, , , , , , {"Corrija a informação."})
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


/*/{Protheus.doc} CommitData
Realiza a persistência dos dados do modelo.

@type   Static Function
@author Renato Junio
@since  28/08/2026
@param  oModel, object, modelo de dados (geral)
@return logical, verdadeiro caso o modelo tenha sido persistido
/*/
Static Function CommitData(oModel As Object) As Logical
	Local lCommit       As Logical
	Local nOperation    As Numeric
	Local cMsgRet		:= ""
	Local oMdlP29		:= oModel:GetModel("P29DETAIL")
	Local nI

	lCommit	:=	.t.
	nOperation := oModel:GetOperation()
	If nOperation == MODEL_OPERATION_DELETE
		lCommit := VldDelP28(oModel:GetValue("P28MASTER", "P28_DEPTO")) .And. FwFormCommit(oModel)
	Else
		// Valida Linhas excluidas
		For nI := 1 To (oMdlP29:Length())	//Percorre as linhas da grid
			oMdlP29:GoLine(nI)
			If oMdlP29:IsDeleted()//Linha Não deletada pode incluir ou alterar registro
				If VldDelP29(oModel:GetValue("P28MASTER", "P28_DEPTO"), oMdlP29:GetValue("P29_FINALI"))
					cMsgRet += oModel:GetValue("P28MASTER", "P28_DEPTO")+"/"+ oMdlP29:GetValue("P29_FINALI") + CRLF
				Endif
			EndIf
		Next nI

		If ! Empty( cMsgRet)
			MsgAlert("Departamento/Finalidade em uso no Contas a Receber :"+CRLF+cMsgRet,"EXCLUSÃO INVALIDA")
		Else
			lCommit := FwFormCommit(oModel)
		Endif
	EndIf

Return lCommit



/*/{Protheus.doc} VldDelP28
			Valida a exclusao da P28.    
@author 	Renato B
@since 		08/09/2026
@version 	1.0
@type 		User function
/*/
Static Function VldDelP28(cDepto)
	Local cQry      := ""
	Local lRet      := .T.

	cQry := "SELECT DISTINCT E1_XDEPTO AS E1DEPTO FROM " + RetSQLName("SE1")
	cQry += " WHERE E1_FILIAL = ? AND E1_XDEPTO = ? AND D_E_L_E_T_ = ? "

	lRet := !(Empty(MpSysExecScalar(ChangeQuery(cQry), "E1DEPTO", {FwXFilial("SE1"), cDepto, Space(1)})))
	If lRet
		MsgAlert("Departamento em uso no Contas a Receber.","EXCLUSÃO INVALIDA")
	Endif

Return !lRet


/*/{Protheus.doc} VlDelP28
			Valida a exclusao da P28.    
@author 	Renato B
@since 		08/09/2026
@version 	1.0
@type 		User function
/*/
Static Function VldDelP29(cDepto, cFinali)
	Local cQry      := ""
	Local lRet      := .T.

	cQry := "SELECT DISTINCT E1_XDEPTO AS E1DEPTO FROM " + RetSQLName("SE1")
	cQry += " WHERE E1_FILIAL = ? AND E1_XDEPTO = ? AND E1_XFINAL = ? AND D_E_L_E_T_ = ? "

	lRet := !(Empty(MpSysExecScalar(ChangeQuery(cQry), "E1DEPTO", {FwXFilial("SE1"), cDepto, cFinali, Space(1)})))

Return lRet

/*/{Protheus.doc} P29DupVld
Valida duplicidade de linhas no grid de Finalidades.
@type   Static Function
@author Odair Junior
@since  29/09/2026
@param  oGrid, object, modelo do grid P29DETAIL
@return logical, verdadeiro caso não existam linhas duplicadas
/*/
Static Function P29DupVld(oGrid As Object) As Logical
	Local lRet      As Logical
	Local aChaves   As Array
	Local cChave    As Character
	Local nI        As Numeric

	lRet    := .T.
	aChaves := {}
	cChave  := ""
	nI      := 0

	For nI := 1 To oGrid:Length()
		If !oGrid:IsDeleted(nI)
			cChave := oGrid:GetValue("P29_FINALI", nI) 

			If aScan(aChaves, cChave) > 0
				Help(, , "P29DUP", , "Linha " + cValToChar(nI) + " duplicada no grid de Finalidades.", 1, 0, , , , , , {"Remova ou altere a linha duplicada."})
				lRet := .F.
				Exit
			EndIf

			aAdd(aChaves, cChave)
		EndIf
	Next nI

Return lRet
