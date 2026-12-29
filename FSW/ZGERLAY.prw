//Bibliotecas
#Include "Totvs.ch"
#Include "FWMVCDef.ch"

//Variveis Estaticas
Static cTitulo := "Gerar Layout"
Static cTabPai := "P02"
Static cTabFilho := "SX3TMP"

/*/{Protheus.doc} User Function ZGerLay
Gerar Layout para importação de Tabelas
@author Enzo
@since 17/04/2025
@version 1.0
@type function
/*/
User Function ZGerLay()

	Local aArea   := FWGetArea()
	Local oBrowse
	Local aRotina := {}

	Private cAlias  := ""
	Private aCampos   := {}

	//Definicao do menu
	aRotina := MenuDef()

	//Adiciona as colunas que serão criadas na temporária
	aAdd(aCampos, { 'OK', 'C', 2, 0}) //Flag para marcação
	aAdd(aCampos, { 'X3_ORDEM', 'C', 2, 0}) //ORDEM
	aAdd(aCampos, { 'X3_CAMPO', 'C', 10, 0}) //CAMPO
	aAdd(aCampos, { 'X3_OBRIGAT', 'C', 3, 0}) //CAMPO
	aAdd(aCampos, { 'X3_TITULO', 'C', 20, 0}) //CAMPO
	aAdd(aCampos, { 'X3_TIPO', 'C', 1, 0}) //TIPO
	aAdd(aCampos, { 'X3_TAMANHO', 'N', 10, 0}) //TAMANHO
	aAdd(aCampos, { 'X3_RELACAO', 'C', 60, 0}) //RELACAO
	aAdd(aCampos, { 'X3_F3', 'C', 6, 0}) //PESQUISA
	aAdd(aCampos, { 'X3_CBOX', 'C', 60, 0}) //COMBO
	aAdd(aCampos, { 'X3_PROPRI', 'C', 1, 0}) //PROPRIETARIO
	aAdd(aCampos, { 'X3_VALID', 'C', 60, 0}) //VALIDACAO SISTEMA
	aAdd(aCampos, { 'X3_VLDUSER', 'C', 60, 0}) //VALIDACAO USUARIO
	aAdd(aCampos, { 'X3_WHEN', 'C', 60, 0}) //EDITAVEL

	//Cria a tabela temporária
	oTempTable:= FWTemporaryTable():New(cTabFilho)
	oTempTable:SetFields( aCampos )
	oTempTable:Create()

	//Instanciando o browse
	oBrowse := FWMBrowse():New()
	oBrowse:SetAlias(cTabPai)
	oBrowse:SetDescription(cTitulo)
	oBrowse:DisableDetails()

	//Ativa a Browse
	oBrowse:Activate()
	(cTabFilho)->(DbCloseArea())

	FWRestArea(aArea)
Return Nil

/*/{Protheus.doc} MenuDef
Menu de opcoes na funcao ZGerLay
@author Enzo
@since 17/04/2025
@version 1.0
@version 1.0
@type function
/*/
Static Function MenuDef()
	Local aRotina := {}

	//Adicionando opcoes do menu
	ADD OPTION aRotina TITLE "Incluir" 		ACTION "u_MenCop(3,0)" 		OPERATION 3 ACCESS 0
	ADD OPTION aRotina TITLE "Visualizar" 	ACTION  "u_MenCop(1,0)"		OPERATION 1 ACCESS 0
	ADD OPTION aRotina TITLE "Alterar" 		ACTION "u_MenCop(4,0)" 		OPERATION 4 ACCESS 0
	ADD OPTION aRotina TITLE "Excluir" 		ACTION "u_MenCop(5,0)" 		OPERATION 5 ACCESS 0
	ADD OPTION aRotina TITLE "Copiar" 		ACTION "u_MenCop(9,0)" 		OPERATION 9 ACCESS 0
	ADD OPTION aRotina TITLE "Exportar"		ACTION "u_ExpLay(Recno())"  OPERATION 1 ACCESS 0
	ADD OPTION aRotina TITLE "Importar"		ACTION "u_PA100002()" 		OPERATION 9 ACCESS 0
	ADD OPTION aRotina TITLE "Consulta Log" ACTION "u_P0100006()" 		OPERATION 1 ACCESS 0

Return aRotina

/*/{Protheus.doc} ModelDef
Modelo de dados na funcao ZGerLay
@author Enzo
@since 17/04/2025
@version 1.0
@type function
/*/
Static Function ModelDef()

	Local aRelation := {}
	Local oModel
	Local bPre      := {|oModel| preValid(oModel)}
	Local bPos      := {|oModel| posValid(oModel)}
	Local bCancel   := {|oModel| cancForm(oModel)}
	Local bCommit   := {|oModel| saveForm(oModel)}
	Local aGatilhos := {}
	Local aGat      := {}
	Local nAtual    := 0

	Local oStruPai :=FWFormStruct( 1, 'P02', /*bAvalCampo*/, /*lViewUsado*/ )
	Local oStruFilho :=FWFormModelStruct():New()

	oStruFilho:AddTable(cTabFilho, {'X3_ORDEM',"X3_CAMPO","X3_OBRIGAT","X3_TITULO","X3_TIPO","X3_TAMANHO","X3_RELACAO","X3_F3","X3_CBOX","X3_PROPRI","X3_VALID","X3_VLDUSER","X3_WHEN"}, "Grid")


	oStruFilho:AddField("X3_ARQUIVO"  ,	"ARQUIVO","X3_ARQUIVO","C",3,0,Nil,Nil,{},.F.,FwBuildFeature( STRUCT_FEATURE_INIPAD, "" ),.T.,.T.,.F.)
	oStruFilho:AddField("X3_ORDEM"  ,	"ORDEM","X3_ORDEM","C",3,0,Nil,Nil,{},.F.,FwBuildFeature( STRUCT_FEATURE_INIPAD, "" ),.T.,.T.,.F.)
	oStruFilho:AddField("X3_CAMPO"  ,	"CAMPO","X3_CAMPO","C",10,0,Nil,Nil,{},.F.,FwBuildFeature( STRUCT_FEATURE_INIPAD, "" ),.T.,.T.,.F.)
	oStruFilho:AddField("X3_OBRIGAT"  ,	"OBRIGATORIO","X3_OBRIGAT","C",10,0,Nil,Nil,{},.F.,FwBuildFeature( STRUCT_FEATURE_INIPAD, "" ),.T.,.T.,.F.)
	oStruFilho:AddField("X3_TITULO"  ,	"TITULO","X3_TITULO","C",20,0,Nil,Nil,{},.F.,FwBuildFeature( STRUCT_FEATURE_INIPAD, "" ),.T.,.T.,.F.)
	oStruFilho:AddField("X3_TIPO"   ,	"TIPO","X3_TIPO","C",1,0,Nil,Nil,{},.F.,FwBuildFeature( STRUCT_FEATURE_INIPAD, "" ),.T.,.T.,.F.)
	oStruFilho:AddField("X3_TAMANHO",	"TAMANHO","X3_TAMANHO","N",10,0,Nil,Nil,{},.F.,FwBuildFeature( STRUCT_FEATURE_INIPAD, "" ),.T.,.T.,.F.)
	oStruFilho:AddField("X3_RELACAO",	"RELACAO","X3_RELACAO","C",60,0,Nil,Nil,{},.F.,FwBuildFeature( STRUCT_FEATURE_INIPAD, "" ),.T.,.T.,.F.)
	oStruFilho:AddField("X3_F3"     ,	"PESQUISA","X3_F3","C",6,0,Nil,Nil,{},.F.,FwBuildFeature( STRUCT_FEATURE_INIPAD, "" ),.T.,.T.,.F.)
	oStruFilho:AddField("X3_CBOX"   ,	"COMBO","X3_CBOX","C",60,0,Nil,Nil,{},.F.,FwBuildFeature( STRUCT_FEATURE_INIPAD, "" ),.T.,.T.,.F.)
	oStruFilho:AddField("X3_PROPRI" ,	"PROPRIETARIO","X3_PROPRI","C",60,0,Nil,Nil,{},.F.,FwBuildFeature( STRUCT_FEATURE_INIPAD, "" ),.T.,.T.,.F.)
	oStruFilho:AddField("X3_VALID"  ,	"VALIDACAO SISTEMA","X3_VALID","C",60,0,Nil,Nil,{},.F.,FwBuildFeature( STRUCT_FEATURE_INIPAD, "" ),.T.,.T.,.F.)
	oStruFilho:AddField("X3_VLDUSER",	"VALIDACAO USUARIO","X3_VLDUSER","C",60,0,Nil,Nil,{},.F.,FwBuildFeature( STRUCT_FEATURE_INIPAD, "" ),.T.,.T.,.F.)
	oStruFilho:AddField("X3_WHEN"   ,	"EDICAO","X3_WHEN","C",60,0,Nil,Nil,{},.F.,FwBuildFeature( STRUCT_FEATURE_INIPAD, "" ),.T.,.T.,.F.)

	aAdd(aGatilhos, FWStruTriggger( ;
		"P02_TABELA",;                                //Campo Origem
	"P02_TABELA",;                                  //Campo Destino
	"u_zGridGat()",;                            //Regra de Preenchimento
	.F.,;                                       //Irá Posicionar?
	"",;                                        //Alias de Posicionamento
	0,;                                         //Índice de Posicionamento
	'',;                                        //Chave de Posicionamento
	NIL,;                                       //Condição para execução do gatilho
	"01");                                      //Sequência do gatilho
	)

	aAdd(aGat, FWStruTriggger( ;
		"X3_CAMPO",;                                //Campo Origem
	"X3_CAMPO",;                                  //Campo Destino
	"u_zGatGrid()",;                            //Regra de Preenchimento
	.F.,;                                       //Irá Posicionar?
	"",;                                        //Alias de Posicionamento
	0,;                                         //Índice de Posicionamento
	'',;                                        //Chave de Posicionamento
	NIL,;                                       //Condição para execução do gatilho
	"02");                                      //Sequência do gatilho
	)

	For nAtual := 1 To Len(aGatilhos)
		oStruPai:AddTrigger( ;
			aGatilhos[nAtual][01],; //Campo Origem
		aGatilhos[nAtual][02],; //Campo Destino
		aGatilhos[nAtual][03],; //Bloco de código na validação da execução do gatilho
		aGatilhos[nAtual][04];  //Bloco de código de execução do gatilho
		)
	Next

	For nAtual := 1 To Len(aGat)
		oStruFilho:AddTrigger( ;
			aGat[nAtual][01],; //Campo Origem
		aGat[nAtual][02],; //Campo Destino
		aGat[nAtual][03],; //Bloco de código na validação da execução do gatilho
		aGat[nAtual][04];  //Bloco de código de execução do gatilho
		)
	Next

	//Cria o modelo de dados para cadastro
	oModel := MPFormModel():New("ZGerLayM", bPre, bPos, bCommit, bCancel)
	oModel:AddFields("P02MASTER", /*cOwner*/, oStruPai)
	oModel:AddGrid("SX3DETAIL","P02MASTER",oStruFilho,/*bLinePre*/, /*bLinePost*/,/*bPre - Grid Inteiro*/,/*bPos - Grid Inteiro*/,{|oStruFilho| fLoadGrid(oStruFilho)})
	oModel:SetDescription("Modelo de dados - " + cTitulo)
	oModel:GetModel("P02MASTER"):SetDescription( "Dados de - " + cTitulo)
	oModel:GetModel("SX3DETAIL"):SetDescription( "Grid de - " + cTitulo)
	oModel:SetPrimaryKey({})

	//Fazendo o relacionamento
	aAdd(aRelation, {"X3_ARQUIVO", "P02_TABELA"})
	oModel:SetRelation("SX3DETAIL", aRelation)


Return oModel

/*/{Protheus.doc} ViewDef
Visualizacao de dados na funcao ZGerLay
@author Enzo
@since 17/04/2025
@version 1.0
@type function
/*/
Static Function ViewDef()
	Local oView
	Local oModel     := FWLoadModel("ZGerLay")
	Local oStruPai   :=FWFormStruct( 2, 'P02' )
	Local oStruFilho :=FWFormViewStruct():New()
	Local nI 		 := 0
	Local cCamposOmitidos := "P02_LAYOUT"

	// Itera sobre os campos da estrutura para remover os indesejados
	For nI := 1 To 10 // Len(oStruPai:aFields) -> Apresentando Error Log no Len
		If oStruPai:aFields[nI][1] $  cCamposOmitidos

			// Define o campo como invisível na View
			oStruPai:aFields[nI][10] := .F. // Posiçã 10 - Indica se o campo é visível

			If INCLUI .OR. COPIA
				oStruPai:aFields[nI][7] := GetSXENum("P02", "P02_LAYOUT") // Posiçã 7 - Inicilizador padrão.
				confirmsx8()
			Endif
			Exit
		EndIf
	Next nI

	oStruFilho:AddField("X3_ORDEM","01","Ordem","Ordem",Nil,    "C",    "@!",Nil,Nil,.F.,Nil,Nil,Nil,Nil,"",Nil,Nil,Nil)
	oStruFilho:AddField("X3_CAMPO","02","Campo","Campo",Nil,    "C",    "@!",Nil,"SX3FIN",.T.,Nil,Nil,Nil,Nil,"",Nil,Nil,Nil)
	oStruFilho:AddField("X3_OBRIGAT","03","Obrigatorio","Obrigatorio",Nil,    "C",    "@!",Nil,nil,.F.,Nil,Nil,Nil,Nil,"",Nil,Nil,Nil)
	oStruFilho:AddField("X3_TITULO","04","Titulo","Titulo",Nil, "C",    "@!",Nil,Nil,.F.,Nil,Nil,Nil,Nil,"",Nil,Nil,Nil)
	oStruFilho:AddField("X3_TIPO","05","Tipo","Tipo",Nil,    "C",    "@!",Nil,Nil,.F.,Nil,Nil,Nil,Nil,"",Nil,Nil,Nil)
	oStruFilho:AddField("X3_TAMANHO","06","Tamanho","Tamanho",Nil,    "C",    "@!",Nil,Nil,.F.,Nil,Nil,Nil,Nil,"",Nil,Nil,Nil)
	oStruFilho:AddField("X3_RELACAO","07","Relacao","Relacao",Nil,    "C",    "@!",Nil,Nil,.F.,Nil,Nil,Nil,Nil,"",Nil,Nil,Nil)
	oStruFilho:AddField("X3_F3","08","Pesquisa","Pesquisa",Nil,    "C",    "@!",Nil,Nil,.F.,Nil,Nil,Nil,Nil,"",Nil,Nil,Nil)
	oStruFilho:AddField("X3_CBOX","09","Combo","Combo",Nil,    "C",    "@!",Nil,Nil,.F.,Nil,Nil,Nil,Nil,"",Nil,Nil,Nil)
	oStruFilho:AddField("X3_PROPRI","10","Proprietario","Proprietario",Nil,    "C",    "@!",Nil,Nil,.F.,Nil,Nil,Nil,Nil,"",Nil,Nil,Nil)
	oStruFilho:AddField("X3_VALID","11","Vld. Sistema","Vld. Sistema",Nil,    "C",    "@!",Nil,Nil,.F.,Nil,Nil,Nil,Nil,"",Nil,Nil,Nil)
	oStruFilho:AddField("X3_VLDUSER","12","Vld. Usuario","Vld. Usuario",Nil,    "C",    "@!",Nil,Nil,.F.,Nil,Nil,Nil,Nil,"",Nil,Nil,Nil)
	oStruFilho:AddField("X3_WHEN","13","Edicao","Edicao",Nil,    "C",    "@!",Nil,Nil,.F.,Nil,Nil,Nil,Nil,"",Nil,Nil,Nil)

	//Cria a visualizacao do cadastro
	oView := FWFormView():New()
	oView:SetModel(oModel)
	oView:AddField("VIEW_P02", oStruPai, "P02MASTER")
	oView:AddGrid("VIEW_SX3",  oStruFilho,  "SX3DETAIL")

	//Partes da tela
	oView:CreateHorizontalBox("CABEC", 30)
	oView:CreateHorizontalBox("GRID", 70)
	oView:SetOwnerView("VIEW_P02", "CABEC")
	oView:SetOwnerView("VIEW_SX3", "GRID")

Return oView

/*/{Protheus.doc} fPopula
popula os campos
@author Enzo
@since 17/04/2025
@version 1.0
@type function
/*/
Static Function fPopula(cAlias,nOperation,nRec)

	Local cQryDados := ''
	Local nTotal 	:= 0
	Local nAtual 	:= 0
	Local QRYDADTMP := GetNextAlias()
	Local cCamposOp := "E1_PARCELA/E2_PARCELA"
	Local _lgrval 	:= .F.

	Default cAlias 	:= ""

	If nOperation ==3
		//Monta a consulta
		cQryDados += "SELECT X3_ORDEM, X3_CAMPO, X3_OBRIGAT, X3_TIPO, X3_TAMANHO, X3_TITULO, X3_RELACAO, X3_F3, X3_CBOX, X3_PROPRI, X3_VALID, X3_VLDUSER, X3_WHEN "		+ CRLF
		cQryDados += "FROM "+RetSqlName("SX3")+" SX3 "		+ CRLF
		cQryDados += "WHERE D_E_L_E_T_='' "		+ CRLF
		cQryDados += "AND X3_ARQUIVO='"+Alltrim(cAlias)+"' "		+ CRLF
		cQryDados += "ORDER BY X3_ORDEM"		+ CRLF

		cQryDados := ChangeQuery(cQryDados)

		If Select((QRYDADTMP)) <> 0
			(QRYDADTMP)->(dbCloseArea())
		EndIf
		DBUseArea(.T.,"TOPCONN",TCGENQRY(,,cQryDados),(QRYDADTMP),.F.,.T.)

		//Definindo o tamanho da régua
		DbSelectArea((QRYDADTMP))
		Count to nTotal
		ProcRegua(nTotal)
		(QRYDADTMP)->(DbGoTop())

		If SELECT(cTabFilho) > 0
			(cTabFilho)->(DbCloseArea())
			oTempTable:= Nil
			//Cria a tabela temporária
			cTabFilho := Soma1(cTabFilho)
			oTempTable:= FWTemporaryTable():New(cTabFilho)
			oTempTable:SetFields( aCampos )
			oTempTable:Create()
		EndIf

		//Enquanto houver registros, adiciona na temporária
		While !(QRYDADTMP)->(EoF())
			nAtual++
			_lgrval := .F.
			IncProc('Analisando registro ' + cValToChar(nAtual) + ' de ' + cValToChar(nTotal) + '...')

			If ALLTRIM((QRYDADTMP)->X3_CAMPO) $ cCamposOp
				_lgrval := .T.
			Else
				If CpoObrigat((QRYDADTMP)->X3_CAMPO) .OR. !EMPTY((QRYDADTMP)->X3_OBRIGAT) .OR. ("FILORI"$ALLTRIM((QRYDADTMP)->X3_CAMPO)).OR. ("FILIAL"$ALLTRIM((QRYDADTMP)->X3_CAMPO))
					_lgrval := .T.
				Endif
			Endif

			If _lgrval

				RecLock(cTabFilho, .T.)
				(cTabFilho)->X3_ORDEM 	:= (QRYDADTMP)->X3_ORDEM
				(cTabFilho)->X3_CAMPO 	:= (QRYDADTMP)->X3_CAMPO
				(cTabFilho)->X3_OBRIGAT	:= VldObrigt(Alltrim(cAlias),(QRYDADTMP)->X3_CAMPO,(QRYDADTMP)->X3_OBRIGAT)
				(cTabFilho)->X3_TITULO 	:= Alltrim((QRYDADTMP)->X3_TITULO)
				(cTabFilho)->X3_TIPO 	:= (QRYDADTMP)->X3_TIPO
				(cTabFilho)->X3_TAMANHO := (QRYDADTMP)->X3_TAMANHO
				(cTabFilho)->X3_RELACAO := (QRYDADTMP)->X3_RELACAO
				(cTabFilho)->X3_F3 		:= (QRYDADTMP)->X3_F3
				(cTabFilho)->X3_CBOX 	:= (QRYDADTMP)->X3_CBOX
				(cTabFilho)->X3_PROPRI 	:= (QRYDADTMP)->X3_PROPRI
				(cTabFilho)->X3_VALID 	:= (QRYDADTMP)->X3_VALID
				(cTabFilho)->X3_VLDUSER := (QRYDADTMP)->X3_VLDUSER
				(cTabFilho)->X3_WHEN 	:= (QRYDADTMP)->X3_WHEN
				(cTabFilho)->(MsUnlock())

			Endif

			(QRYDADTMP)->(DbSkip())
		EndDo
		(QRYDADTMP)->(DbCloseArea())
		(cTabFilho)->(DbGoTop())
	Else

		cCampos := "'"+Replace(P02->P02_CAMPOS,"|","','")+"'"
		cCampos := Replace(cCampos,'"',"")
		cCampos := Replace(cCampos,'{',"")
		cCampos := Replace(cCampos,'}',"")

		//Monta a consulta
		cQryDados += "SELECT X3_ORDEM, X3_CAMPO,X3_OBRIGAT, X3_TIPO, X3_TAMANHO, X3_TITULO, X3_RELACAO, X3_F3, X3_CBOX, X3_PROPRI, X3_VALID, X3_VLDUSER, X3_WHEN "		+ CRLF
		cQryDados += "FROM "+RetSqlName("SX3")+" SX3 "		+ CRLF
		cQryDados += "WHERE D_E_L_E_T_='' "		+ CRLF
		cQryDados += "AND X3_ARQUIVO='"+Alltrim(P02->P02_TABELA)+"'  AND X3_CAMPO IN("+cCampos+")"+ CRLF
		cQryDados += "ORDER BY X3_ORDEM"		+ CRLF
		cQryDados := ChangeQuery(cQryDados)

		If Select((QRYDADTMP)) <> 0
			(QRYDADTMP)->(dbCloseArea())
		EndIf
		DBUseArea(.T.,"TOPCONN",TCGENQRY(,,cQryDados),(QRYDADTMP),.F.,.T.)
		//Definindo o tamanho da régua
		DbSelectArea((QRYDADTMP))
		Count to nTotal
		ProcRegua(nTotal)
		(QRYDADTMP)->(DbGoTop())

		//Enquanto houver registros, adiciona na temporária
		While !(QRYDADTMP)->(EoF())
			nAtual++
			IncProc('Analisando registro ' + cValToChar(nAtual) + ' de ' + cValToChar(nTotal) + '...')

			RecLock(cTabFilho, .T.)
			(cTabFilho)->X3_ORDEM := (QRYDADTMP)->X3_ORDEM
			(cTabFilho)->X3_CAMPO := (QRYDADTMP)->X3_CAMPO
			(cTabFilho)->X3_OBRIGAT := VldObrigt(Alltrim(cAlias),(QRYDADTMP)->X3_CAMPO,(QRYDADTMP)->X3_OBRIGAT)
			(cTabFilho)->X3_TITULO := Alltrim((QRYDADTMP)->X3_TITULO)
			(cTabFilho)->X3_TIPO := (QRYDADTMP)->X3_TIPO
			(cTabFilho)->X3_TAMANHO := (QRYDADTMP)->X3_TAMANHO
			(cTabFilho)->X3_RELACAO := (QRYDADTMP)->X3_RELACAO
			(cTabFilho)->X3_F3 := (QRYDADTMP)->X3_F3
			(cTabFilho)->X3_CBOX := (QRYDADTMP)->X3_CBOX
			(cTabFilho)->X3_PROPRI := (QRYDADTMP)->X3_PROPRI
			(cTabFilho)->X3_VALID := (QRYDADTMP)->X3_VALID
			(cTabFilho)->X3_VLDUSER := (QRYDADTMP)->X3_VLDUSER
			(cTabFilho)->X3_WHEN := (QRYDADTMP)->X3_WHEN
			(cTabFilho)->(MsUnlock())

			(QRYDADTMP)->(DbSkip())
		EndDo
		(QRYDADTMP)->(DbCloseArea())
		(cTabFilho)->(DbGoTop())

	Endif
Return

/*/{Protheus.doc} zGridM
valores do grid
@author Enzo
@since 17/04/2025
@version 1.0
@type function
/*/

User Function zGridM()

	Local aArea         := FWGetArea()
	Local aParam        := PARAMIXB
	Local xRet          := .T.
	Local oObj          := Nil
	Local cIdPonto      := ""
	Local cIdModel      := ""
	Local oModel
	Local oView
	Local oModelGri2
	Local oForm

	//Se tiver parametros
	If aParam != Nil

		//Pega informacoes dos parametros
		oObj := aParam[1]
		cIdPonto := aParam[2]
		cIdModel := aParam[3]

		//Após carregar toda a tela e estar na adição de botões
		If cIdPonto == "BUTTONBAR"
			xRet := {}

			//Intercepta o Model, a Grid e a View
			oModel      := FWModelActive()
			oModelGri2  := oModel:GetModel("SX3DETAIL")
			oForm  		:= oModel:GetModel("P02MASTER")
			oView       := FWViewActive()

			//Define propriedades dos campos
			oModel:SetValue('P02MASTER', 'P02_LAYOUT' 	, 	'')

			//Limpando a grid
			If oModelGri2:CanClearData()
				oForm:ClearData()
				oModelGri2:ClearData()
			EndIf

			oForm:LoadValue("P02_LAYOUT","")
			oForm:LoadValue("P02_DESC","")
			oForm:LoadValue("P02_TABELA","")
			oForm:LoadValue("P02_DSCTAB","")
			oForm:LoadValue("P02_FILORI","")
			oForm:LoadValue("P02_ACAO","")
			oForm:LoadValue("P02_FUNCAO","")

			(cTabFilho)->(DbGoTop())
			While (cTabFilho)->(!Eof())

				oModelGri2:AddLine()
				oModelGri2:LoadValue("X3_ORDEM",(cTabFilho)->X3_ORDEM)
				oModelGri2:LoadValue("X3_CAMPO",(cTabFilho)->X3_CAMPO)
				oModelGri2:LoadValue("X3_OBRIGAT",(cTabFilho)->X3_OBRIGAT)
				oModelGri2:LoadValue("X3_TITULO",(cTabFilho)->X3_TITULO)
				oModelGri2:LoadValue("X3_TIPO",(cTabFilho)->X3_TIPO)
				oModelGri2:LoadValue("X3_TAMANHO",(cTabFilho)->X3_TAMANHO)
				oModelGri2:LoadValue("X3_RELACAO",(cTabFilho)->X3_RELACAO)
				oModelGri2:LoadValue("X3_F3",(cTabFilho)->X3_F3)
				oModelGri2:LoadValue("X3_CBOX",(cTabFilho)->X3_CBOX)
				oModelGri2:LoadValue("X3_PROPRI",(cTabFilho)->X3_PROPRI)
				oModelGri2:LoadValue("X3_VALID",(cTabFilho)->X3_VALID)
				oModelGri2:LoadValue("X3_VLDUSER",(cTabFilho)->X3_VLDUSER)
				oModelGri2:LoadValue("X3_WHEN",(cTabFilho)->X3_WHEN)
				(cTabFilho)->(DbSkip())
			Enddo

			//Posiciona na linha 1
			oModelGri2:GoLine(1)
			oView:Refresh()
		EndIf
	EndIf

	FWRestArea(aArea)
Return xRet

/*/{Protheus.doc} zGridGat
gatilhos do grid
@author Enzo
@since 17/04/2025
@version 1.0
@type function
/*/

User Function zGridGat()

	Local aArea         := FWGetArea()
	Local oView         := FWViewActive()
	Local oModel        := FWModelActive()
	Local oModelGri2    := oModel:GetModel("SX3DETAIL")
	Local oForm         := oModel:GetModel("P02MASTER")
	Local cDescTab      := ""
	Local nOperation	:= oModel:GetOperation()

	cDescTab := POSICIONE("SX5",1,XFILIAL("SX5")+"IM"+Alltrim(FwFldGet("P02_TABELA")),"X5_DESCRI")
	oForm:LoadValue("P02_DSCTAB",Alltrim(cDescTab))

	fPopula(Alltrim(FwFldGet("P02_TABELA")),nOperation,Recno())

	(cTabFilho)->(DbGoTop())

	If oModelGri2:CanClearData()
		//oForm:ClearData()
		oModelGri2:ClearData()
	EndIf

	While (cTabFilho)->(!Eof())
		oModelGri2:AddLine()

		oModelGri2:LoadValue("X3_ORDEM",(cTabFilho)->X3_ORDEM)
		oModelGri2:LoadValue("X3_CAMPO",(cTabFilho)->X3_CAMPO)
		oModelGri2:LoadValue("X3_OBRIGAT",(cTabFilho)->X3_OBRIGAT)
		oModelGri2:LoadValue("X3_TIPO",(cTabFilho)->X3_TIPO)
		oModelGri2:LoadValue("X3_TITULO",(cTabFilho)->X3_TITULO)
		oModelGri2:LoadValue("X3_TAMANHO",(cTabFilho)->X3_TAMANHO)
		oModelGri2:LoadValue("X3_RELACAO",(cTabFilho)->X3_RELACAO)
		oModelGri2:LoadValue("X3_F3",(cTabFilho)->X3_F3)
		oModelGri2:LoadValue("X3_CBOX",(cTabFilho)->X3_CBOX)
		oModelGri2:LoadValue("X3_PROPRI",(cTabFilho)->X3_PROPRI)
		oModelGri2:LoadValue("X3_VALID",(cTabFilho)->X3_VALID)
		oModelGri2:LoadValue("X3_VLDUSER",(cTabFilho)->X3_VLDUSER)
		oModelGri2:LoadValue("X3_WHEN",(cTabFilho)->X3_WHEN)

		(cTabFilho)->(DbSkip())
	Enddo

	oModelGri2:GoLine(1)
	oView:Refresh()

	FWRestArea(aArea)

Return


User Function zGatGrid()

	Local aArea         := FWGetArea()
	Local oView         := FWViewActive()
	Local oModel        := FWModelActive()
	Local oModelGri2    := oModel:GetModel("SX3DETAIL")


	If (cTabFilho)->(Eof())

		fPopGat(Alltrim(FwFldGet("P02_TABELA")))
	Endif


	(cTabFilho)->(DbGoTop())

	While (cTabFilho)->(!Eof())

		IF Alltrim((cTabFilho)->X3_CAMPO) ==Alltrim(FwFldGet("X3_CAMPO"))

			If VldCpo((cTabFilho)->X3_CAMPO)

				oModelGri2:LoadValue("X3_ORDEM",(cTabFilho)->X3_ORDEM)
				oModelGri2:LoadValue("X3_CAMPO",(cTabFilho)->X3_CAMPO)
				oModelGri2:LoadValue("X3_OBRIGAT",(cTabFilho)->X3_OBRIGAT)
				oModelGri2:LoadValue("X3_TIPO",(cTabFilho)->X3_TIPO)
				oModelGri2:LoadValue("X3_TITULO",Alltrim((cTabFilho)->X3_TITULO))
				oModelGri2:LoadValue("X3_TAMANHO",(cTabFilho)->X3_TAMANHO)
				oModelGri2:LoadValue("X3_RELACAO",(cTabFilho)->X3_RELACAO)
				oModelGri2:LoadValue("X3_F3",(cTabFilho)->X3_F3)
				oModelGri2:LoadValue("X3_CBOX",(cTabFilho)->X3_CBOX)
				oModelGri2:LoadValue("X3_PROPRI",(cTabFilho)->X3_PROPRI)
				oModelGri2:LoadValue("X3_VALID",(cTabFilho)->X3_VALID)
				oModelGri2:LoadValue("X3_VLDUSER",(cTabFilho)->X3_VLDUSER)
				oModelGri2:LoadValue("X3_WHEN",(cTabFilho)->X3_WHEN)
			else
				oModelGri2:LoadValue("X3_CAMPO","")
			Endif

		Endif


		(cTabFilho)->(DbSkip())
	Enddo

	oView:Refresh()

	FWRestArea(aArea)

Return
/*/{Protheus.doc} saveForm
saveForm do grid
@author Enzo
@since 17/04/2025
@version 1.0
@type function
/*/

Static Function saveForm(oModel)

	Local lRet 			:= .T.

	U_GravLay()

Return lRet

/*/{Protheus.doc} GravLay
funcao para gravar layout
@author Enzo
@since 17/04/2025
@version 1.0
@type function
/*/

User Function GravLay()
	Local  lRet      		:= .F.
	Local  oModel   		:= FWModelActive()
	Local  oModelGri2  		:= oModel:GetModel("SX3DETAIL")
	Local nX
	Local aItens 			:= {}
	Local cWorkSheet    	:= FwFldGet("P02_LAYOUT")
	Local cTable        	:= FwFldGet("P02_TABELA")
	Local lOK				:= .f.
	Local cMsgErr			:= ""
	Local cMsgSol			:= ""
	Local lTrocAcao			:= .f.

	For nX:=1 to len(oModelGri2:aDataModel)
		oModelGri2:GoLine(nX)
		If !oModelGri2:IsDeleted()
			AADD(aItens,{oModelGri2:aDataModel[nX][1][1][3]})
		Endif
	Next nX

	cDescLay 				:= Alltrim(FwFldGet("P02_DESC"))
	cDescTab 				:= Alltrim(FwFldGet("P02_DSCTAB"))
	cFilor 					:= SUBSTR(FwFldGet("P02_FILORI"),1,1)
	cAcao 					:= SUBSTR(FwFldGet("P02_ACAO"),1,1)
	cCampos 				:= ArrTokStr(aItens,"|")
	cForKey					:= Alltrim(FwFldGet("P02_F_KEY"))

	If INCLUI .OR. COPIA

		RecLock("P02",.T.)
		P02->P02_LAYOUT	:= cWorkSheet
		P02->P02_DESC  	:= cDescLay
		P02->P02_TABELA	:= cTable
		P02->P02_DSCTAB	:= cDescTab
		P02->P02_FILORI	:= cFilor
		P02->P02_ACAO	:= cAcao
		P02->P02_FUNCAO := Alltrim(FwFldGet("P02_FUNCAO"))
		P02->P02_CAMPOS	:= cCampos
		P02->P02_MDEXEC := Alltrim(FwFldGet("P02_MDEXEC"))
		P02->P02_F_KEY	:= cForKey //P02_F_KEY
		P02->(MsUnlock())

		//ACSJ 15/08/2025 - Controle de Permissões
		oModel := FWLoadModel("F0102510")
		oModel:SetOperation(3)
		oModel:Activate()

		//Pegando o model e setando os campos
		oP40Mod 			:= oModel:GetModel("P40MASTER")

		oP40Mod:SetValue("P40_FILIAL"   ,FWxFilial("P40")      			)
		oP40Mod:SetValue("P40_ID"   	,FWUUIDV1() 	      			)
		oP40Mod:SetValue("P40_LAYP02"   ,cWorkSheet     				)
		oP40Mod:SetValue("P40_ATIVO"   	,"1"     						)

		oP40Mod:SetValue("P40_INCLUI"   ,"2"     						)
		oP40Mod:SetValue("P40_ALTERA"   ,"2"     						)
		oP40Mod:SetValue("P40_EXCLUI"   ,"2"     						)
		oP40Mod:SetValue("P40_BAIXA"   	,"2"     						)
		oP40Mod:SetValue("P40_ESTBAI"   ,"2"     						)
		oP40Mod:SetValue("P40_COMPEN"   ,"2"     						)
		oP40Mod:SetValue("P40_ESTCOM"   ,"2"     						)

		if      cAcao == "I"
			oP40Mod:SetValue("P40_INCLUI"   	,"1"     				)
		elseif  cAcao == "A"
			oP40Mod:SetValue("P40_ALTERA"   	,"1"     				)
		elseif  cAcao == "E"
			oP40Mod:SetValue("P40_EXCLUI"   	,"1"     				)
		elseif  cAcao == "B"
			oP40Mod:SetValue("P40_BAIXA"   		,"1"     				)
		elseif  cAcao == "S"
			oP40Mod:SetValue("P40_ESTBAI"   	,"1"     				)
		elseif  cAcao == "C"
			oP40Mod:SetValue("P40_COMPEN"   	,"1"     				)
		elseif  cAcao == "T"
			oP40Mod:SetValue("P40_ESTCOM"   	,"1"     				)
		endif

		oP40Mod:SetValue("P40_USUALT"   ,RetCodUsr() 					)
		oP40Mod:SetValue("P40_STAMP"	,DtoS(date()) + "-" + time()  	)

		If oModel:VldData()

			If oModel:CommitData()
				lOk 	:= .T.
			Else
				lOk 	:= .F.
			EndIf

		Else
			lOk 		:= .F.
		EndIf

		if !lOK

			cMsgErr		:= 	"ATENÇÃO! - Tabela P40 [Controle de Permissões]" 						+ CRLF	+;
				"Não foram gerados dados para controle de permissões para este Layout"

			cMsgSol 	:= 	"Utilize a rotina de Manutenção de Controle de Permissões - F0102510"	+ CRLF	+;
				"Para realizar a inclusão do Layout manualmente"

			Help(	NIL											,;
				NIL											,;
				"ZGERLAY"				                	,;
				NIL											,;
				cMsgErr						            	,;
				1											,;
				0											,;
				NIL											,;
				NIL											,;
				NIL											,;
				NIL											,;
				NIL											,;
				{cMsgSol}	     							 ;
				)

		Endif
		//---

	ElseIf ALTERA

		lTrocAcao			:= cAcao <> P02->P02_ACAO

		RecLock("P02",.F.)
		P02->P02_LAYOUT	:= cWorkSheet
		P02->P02_DESC  	:= cDescLay
		P02->P02_TABELA	:= cTable
		P02->P02_DSCTAB	:= cDescTab
		P02->P02_FILORI	:= cFilor
		P02->P02_ACAO	:= cAcao
		P02->P02_FUNCAO := Alltrim(FwFldGet("P02_FUNCAO"))
		P02->P02_CAMPOS	:= cCampos
		P02->P02_MDEXEC := Alltrim(FwFldGet("P02_MDEXEC"))
		P02->P02_F_KEY	:= cForKey
		P02->(MsUnlock())

		P40->( dbSetOrder(2) )	//P40_FILIAL + P40_LAYP02
		if P40->( msSeek( FWxFilial("P40") + cWorkSheet ) )

			//ACSJ 15/08/2025 - Controle de Permissões
			oModel := FWLoadModel("F0102510")
			oModel:SetOperation(4)
			oModel:Activate()

			//Pegando o model e setando os campos
			oP40Mod 			:= oModel:GetModel("P40MASTER")

			//oP40Mod:SetValue("P40_FILIAL"   ,FWxFilial("P40")      		)
			//oP40Mod:SetValue("P40_ID"   	,FWUUIDV1() 	      			)
			//oP40Mod:SetValue("P40_LAYP02"   ,cWorkSheet     				)
			oP40Mod:SetValue("P40_ATIVO"   	,"1"     						)

			oP40Mod:SetValue("P40_INCLUI"   ,"2"     						)
			oP40Mod:SetValue("P40_ALTERA"   ,"2"     						)
			oP40Mod:SetValue("P40_EXCLUI"   ,"2"     						)
			oP40Mod:SetValue("P40_BAIXA"   	,"2"     						)
			oP40Mod:SetValue("P40_ESTBAI"   ,"2"     						)
			oP40Mod:SetValue("P40_COMPEN"   ,"2"     						)
			oP40Mod:SetValue("P40_ESTCOM"   ,"2"     						)

			if      cAcao == "I"
				oP40Mod:SetValue("P40_INCLUI"   	,"1"     				)
			elseif  cAcao == "A"
				oP40Mod:SetValue("P40_ALTERA"   	,"1"     				)
			elseif  cAcao == "E"
				oP40Mod:SetValue("P40_EXCLUI"   	,"1"     				)
			elseif  cAcao == "B"
				oP40Mod:SetValue("P40_BAIXA"   		,"1"     				)
			elseif  cAcao == "S"
				oP40Mod:SetValue("P40_ESTBAI"   	,"1"     				)
			elseif  cAcao == "C"
				oP40Mod:SetValue("P40_COMPEN"   	,"1"     				)
			elseif  cAcao == "T"
				oP40Mod:SetValue("P40_ESTCOM"   	,"1"     				)
			endif

			oP40Mod:SetValue("P40_USUALT"   ,RetCodUsr() 					)
			oP40Mod:SetValue("P40_STAMP"	,DtoS(date()) + "-" + time()  	)

			If oModel:VldData()

				If oModel:CommitData()
					lOk 	:= .T.

					if lTrocAcao
						//2-Exclui Permissões de usuários [P41]
						P41->( dbSetOrder(1) )	//P41_FILIAL + P41_LAYP02 + P41_USUARI
						if P41->( msSeek( FWxFilial("P41") + cWorkSheet ) )

							Do While 	P41->( !EoF() ) 						.and. ;
									P41->P41_FILIAL == FWxFilial("P41")		.and. ;
									P41->P41_LAYP02 == cWorkSheet

								RecLock("P41",.F.)
								P41->(DbDelete())
								P41->(MsUnlock())

								P41->( dbSkip() )
							Enddo

						Endif

					Endif
					//---

				Else
					lOk 	:= .F.
				EndIf

			Else
				lOk 		:= .F.
			EndIf

			if !lOK

				cMsgErr		:= 	"ATENÇÃO! - Tabela P40 [Controle de Permissões]" 						+ CRLF	+;
					"Não foram gerados dados para controle de permissões para este Layout"

				cMsgSol 	:= 	"Utilize a rotina de Manutenção de Controle de Permissões - F0102510"	+ CRLF	+;
					"Para realizar a inclusão do Layout manualmente"

				Help(	NIL											,;
					NIL											,;
					"ZGERLAY"				                	,;
					NIL											,;
					cMsgErr						            	,;
					1											,;
					0											,;
					NIL											,;
					NIL											,;
					NIL											,;
					NIL											,;
					NIL											,;
					{cMsgSol}	     							 ;
					)

			Endif
			//---

		Endif

	elseIF EXCLUI

		RecLock("P02",.F.)
		P02->(DbDelete())
		P02->(MsUnlock())

		//ACSJ 15/08/2025 - Controle de Permissões
		//1-Exclui Layouts [P40]
		P40->( dbSetOrder(2) )	//P40_FILIAL + P40_LAYP02
		if P40->( msSeek( FWxFilial("P40") + cWorkSheet ) )

			RecLock("P40",.F.)
			P40->(DbDelete())
			P40->(MsUnlock())

		Endif

		//2-Exclui Permissões de usuários [P41]
		P41->( dbSetOrder(1) )	//P41_FILIAL + P41_LAYP02 + P41_USUARI
		if P41->( msSeek( FWxFilial("P41") + cWorkSheet ) )

			Do While 	P41->( !EoF() ) 						.and. ;
					P41->P41_FILIAL == FWxFilial("P41")		.and. ;
					P41->P41_LAYP02 == cWorkSheet


				RecLock("P41",.F.)
				P41->(DbDelete())
				P41->(MsUnlock())

				P41->( dbSkip() )
			Enddo

		Endif
		//---

	EndIf

Return lRet

/*/{Protheus.doc} ExpLay
funcao para exportar layout
@author Enzo
@since 17/04/2025
@version 1.0
@type function
/*/

User Function ExpLay(nRec)

	Local  lRet      := .F.
	Local oFWMsExcel 	:= FWMsExcelEx():New()
	Local aItens 		:= {}
	Local cArquivo 		:= ""
	Local cPasta		:= ""
	Local cWorkSheet    := ""
	Local cTable        := ""
	Local nI            := 0

	DbSelectArea("P02")
	P02->(DBGOTO(nREc))

	cWorkSheet    := P02->P02_LAYOUT+P02->P02_TABELA
	cTable        := P02->P02_TABELA
	aItens        := StrTokArr(P02->P02_CAMPOS,"|")

	cPasta := TFileDialog("All(*)",'Arquivos',0,"/tmp",.F.,GETF_RETDIRECTORY)

	If len(aItens) >0
		oFWMsExcel:AddworkSheet(cWorkSheet)
		oFWMsExcel:AddTable(cWorkSheet,cTable,.F.)
		For ni := 1 to len(aItens)
			aItens[ni] := STRTRAN(aItens[ni],"{","")
			aItens[ni] := STRTRAN(aItens[ni],"}","")
			aItens[ni] := STRTRAN(aItens[ni],'"',"")
			aItens[ni] := ALLTRIM(aItens[ni])
			oFWMsExcel:AddColumn(cWorkSheet, cTable, aItens[ni], 1, 1)
		Next ni
		aDados := Array(Len(aItens))
		oFWMsExcel:AddRow(cWorkSheet, cTable,aDados)
		cArquivo := cPasta+"\"+Alltrim(cWorkSheet)+".xls"
		oFWMsExcel:Activate()
		oFWMsExcel:GetXMLFile(cArquivo)

		MsgInfo("Arquivo gerado com sucesso","Sucesso")
	Endif

Return lRet

/*/{Protheus.doc} posValid
posValid
@author Enzo
@since 17/04/2025
@version 1.0
@type function
/*/
Static Function posValid(oModel)
	Local lRet := .T.
Return lRet

/*/{Protheus.doc} preValid
preValid
@author Enzo
@since 17/04/2025
@version 1.1
@type function
/*/
Static Function preValid(oModel)

	Local lRet    := .T.
	//Local oMaster := oModel:GetModel("P02MASTER")

	// Limpa o campo P02_LAYOUT quando for CÓPIA
	//If COPIA
	//	oMaster:LoadValue("P02_LAYOUT","")
	//EndIf

Return lRet

/*/{Protheus.doc} LinePreValid
LinePreValid
@author Enzo
@since 17/04/2025
@version 1.0
@type function
/*/
Static Function LinePreValid(oModelGrid, nLinha, cAcao, cCampo)
	Local lRet := .T.
Return lRet

/*/{Protheus.doc} cancForm
cancela formulario
@author Enzo
@since 17/04/2025
@version 1.0
@type function
/*/
Static Function cancForm(oModel)

	Local nOperation	:= oModel:GetOperation()
	Local lRet			:= .T.

	If ( nOperation == MODEL_OPERATION_INSERT )
		RollBackSX8()
	EndIf

Return lRet

/*/{Protheus.doc} MenCop
menu
@author Enzo
@since 17/04/2025
@version 1.0
@type function
/*/
User Function MenCop(nOperation,nRec)

	Local cModelo		:= "ZGERLAY"
	Local cOperacao		:= ""
	Local bCloseOnOK	:= {|| .T. }
	Local bOK			:= {|| .T. }
	Local bCancel		:= {|| .T. }
	Local lRet			:= .F.

	Private VISUALIZAR	:= .F.
	Private INCLUI		:= .F.
	Private ALTERA		:= .F.
	Private EXCLUI		:= .F.
	Private COPIA		:= .F.
	Private nRet		:= 0

	If ( nOperation == MODEL_OPERATION_VIEW )
		VISUALIZAR := .T.
		cOperacao 	:= "Visualizar"
		cAlias := Alltrim(P02->P02_TABELA)
	ElseIf ( nOperation == MODEL_OPERATION_INSERT )
		INCLUI 		:= .T.
		cOperacao 	:= "Inclusão"
		bCloseOnOK	:= {|| .T. }
		lRet        := .T.
	ElseIf ( nOperation == MODEL_OPERATION_UPDATE )
		ALTERA 		:= .T.
		cOperacao 	:= "Alteração"
		cAlias := Alltrim(P02->P02_TABELA)
	ElseIf ( nOperation == 5 )
		EXCLUI 		:= .T.
		cOperacao 	:= "Exclusão"
		bCloseOnOK	:= {|| .T. }
		cAlias := Alltrim(P02->P02_TABELA)
	ElseIf ( nOperation == 9 )
		COPIA 		:= .T.
		cOperacao 	:= "Cópia"
		bCloseOnOK	:= {|| .T. }
		cAlias := Alltrim(P02->P02_TABELA)
	Endif
	FWExecView(cOperacao,'VIEWDEF.' + cModelo, nOperation,  , bCloseOnOK, bOK, , , bCancel )

Return lRet


Static Function fLoadGrid(oStruFilho)
	Local aArea        := FWGetArea()
	Local aRetorno  := {}
	Local cCampos    := ''
	Local cTmpQry   := GetNextAlias()
	Local nItem		:= 0

	Local cCodPai   := Alltrim(P02->P02_TABELA)

	cCampos := "%('"+Replace(P02->P02_CAMPOS,"|","','")+"')%"
	cCampos := Replace(cCampos,'"',"")
	cCampos := Replace(cCampos,'{',"")
	cCampos := Replace(cCampos,'}',"")

	//Executa a query SQL, filtrando o código do pai na tabela de filhos
	BeginSQL Alias cTmpQry
	    //Monta a consulta
		SELECT X3_ORDEM, X3_CAMPO,X3_OBRIGAT, X3_TIPO, X3_TAMANHO, X3_TITULO, X3_RELACAO, X3_F3, X3_CBOX, X3_PROPRI, X3_VALID, X3_VLDUSER, X3_WHEN
		FROM %table:SX3% SX3
		WHERE %NotDel%
		AND X3_ARQUIVO=%Exp:cCodPai%  AND X3_CAMPO IN %Exp:cCampos%
		ORDER BY X3_ORDEM
	EndSQL


	//Executa a função FWLoadByAlias populando a grid e fecha a query
	aRetorno := FWLoadByAlias(oStruFilho, cTmpQry)
	(cTmpQry)->(DBCloseArea())

	FWRestArea(aArea)

	For nItem :=1 to len(aRetorno)
		aRetorno[nItem,2,4] := VldObrigt(Alltrim(cCodPai),Alltrim(aRetorno[nItem,2,3]),Alltrim(aRetorno[nItem,2,4]))
	Next nItem

Return aRetorno

Static function VldObrigt(_cTab,_cCampo,_cObrigatorio)

	Local cRet := "Não"

	if !empty(_cObrigatorio)
		cRet := "Sim"
	else
		cRet := IIF(CpoObrigat(_cCampo),"Sim","Não")
	ENDIF

Return cRet


Static Function fPopGat(cAlias)

	Local cQryDados := ''
	Local nTotal := 0
	Local nAtual := 0
	Local QRYDADTMP := GetNextAlias()

	Default cAlias := ""

	//Monta a consulta
	cQryDados += "SELECT X3_ORDEM, X3_CAMPO, X3_OBRIGAT, X3_TIPO, X3_TAMANHO, X3_TITULO, X3_RELACAO, X3_F3, X3_CBOX, X3_PROPRI, X3_VALID, X3_VLDUSER, X3_WHEN "		+ CRLF
	cQryDados += "FROM "+RetSqlName("SX3")+" SX3 "		+ CRLF
	cQryDados += "WHERE D_E_L_E_T_='' "		+ CRLF
	cQryDados += "AND X3_ARQUIVO='"+Alltrim(cAlias)+"' "		+ CRLF
	cQryDados += "ORDER BY X3_ORDEM"		+ CRLF

	cQryDados := ChangeQuery(cQryDados)

	If Select((QRYDADTMP)) <> 0
		(QRYDADTMP)->(dbCloseArea())
	EndIf
	DBUseArea(.T.,"TOPCONN",TCGENQRY(,,cQryDados),(QRYDADTMP),.F.,.T.)

	//Definindo o tamanho da régua
	DbSelectArea((QRYDADTMP))
	Count to nTotal
	ProcRegua(nTotal)
	(QRYDADTMP)->(DbGoTop())

	If SELECT(cTabFilho) > 0
		(cTabFilho)->(DbCloseArea())
		oTempTable:= Nil
		//Cria a tabela temporária
		cTabFilho := Soma1(cTabFilho)
		oTempTable:= FWTemporaryTable():New(cTabFilho)
		oTempTable:SetFields( aCampos )
		oTempTable:Create()
	EndIf

	//Enquanto houver registros, adiciona na temporária
	While !(QRYDADTMP)->(EoF())
		nAtual++
		IncProc('Analisando registro ' + cValToChar(nAtual) + ' de ' + cValToChar(nTotal) + '...')

		RecLock(cTabFilho, .T.)
		(cTabFilho)->X3_ORDEM 	:= (QRYDADTMP)->X3_ORDEM
		(cTabFilho)->X3_CAMPO 	:= (QRYDADTMP)->X3_CAMPO
		(cTabFilho)->X3_OBRIGAT	:= VldObrigt(Alltrim(cAlias),(QRYDADTMP)->X3_CAMPO,(QRYDADTMP)->X3_OBRIGAT)
		(cTabFilho)->X3_TITULO 	:= Alltrim((QRYDADTMP)->X3_TITULO)
		(cTabFilho)->X3_TIPO 	:= (QRYDADTMP)->X3_TIPO
		(cTabFilho)->X3_TAMANHO := (QRYDADTMP)->X3_TAMANHO
		(cTabFilho)->X3_RELACAO := (QRYDADTMP)->X3_RELACAO
		(cTabFilho)->X3_F3 		:= (QRYDADTMP)->X3_F3
		(cTabFilho)->X3_CBOX 	:= (QRYDADTMP)->X3_CBOX
		(cTabFilho)->X3_PROPRI 	:= (QRYDADTMP)->X3_PROPRI
		(cTabFilho)->X3_VALID 	:= (QRYDADTMP)->X3_VALID
		(cTabFilho)->X3_VLDUSER := (QRYDADTMP)->X3_VLDUSER
		(cTabFilho)->X3_WHEN 	:= (QRYDADTMP)->X3_WHEN
		(cTabFilho)->(MsUnlock())

		(QRYDADTMP)->(DbSkip())
	EndDo
	(QRYDADTMP)->(DbCloseArea())
	(cTabFilho)->(DbGoTop())

Return


/*/{Protheus.doc} VldCpo()
	(long_description)
	@type  Static Function
	@author user
	@since 29/05/2025
	@version version
	@param param_name, param_type, param_descr
	@return return_var, return_type, return_description
	@example
	(examples)
	@see (links_or_references)
/*/
Static Function VldCpo(cCpo)
	Local lOk 			:= .T.
	Local nA 			:= 0
	Local  oModel   	:= FWModelActive()
	Local  oModelGri2	:= oModel:GetModel("SX3DETAIL")
	Local lErro			:= .F.

	For nA:=1 to len(oModelGri2:aDataModel)
		oModelGri2:GoLine(nA)
		If !oModelGri2:IsDeleted()
			If alltrim(oModelGri2:aDataModel[nA][1][1][3]) == Alltrim(cCpo) .and. !lErro .AND. nA<>len(oModelGri2:aDataModel)
				lOk := .F.
				lErro := .T.
				MsgAlert("Campo ja incluido", "Campo ja incluido")
			EndIf
		Endif
	Next nA


Return lOk
