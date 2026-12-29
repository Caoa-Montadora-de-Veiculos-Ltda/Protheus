#Include "TopConn.ch"
#INCLUDE "Totvs.ch"
#Include "TBICONN.CH"
#Include 'FWMVCDef.ch'
#Include "Protheus.ch"

#define LOCK_NAME    "CAZ02"
#define Z02_DUPFOR   "DUAS PLACAS IGUAIS NO MESMO FORNECEDOR"
#define Z02_DUPCLI   "DUAS PLACAS IGUAIS NO MESMO CLIENTE"
#define Z02_PLINC    "PLACA INCORRETA"
#define Z02_SOFOR    "LANCAMENTO APENAS NO FORNECEDOR"
#define Z02_VLDIF    "VALOR DIFERENTE DO CLIENTE X FORNECEDOR"
#define Z02_ERRO    "ERRO COMPENSAÇÃO AUTOMÁTICA"

//------------------------------------------------------------------
/*/{Protheus.doc} CAZ02
Cockpit Usado na Troca - Monitor de titulos vinculados por placa de veiculo
@author     R.Melo - TOTVS
@since      30/09/2024
@version    1.0
@history    29/04/2026; Wanderley M Silva; 
						- Removido botao Processa Job de Dados. 
						- Adicionada U_CAZ02Sch para Schedule automatico. 
						- Corrigido lIsJob para IsBlind(). 
						- POPUZ02 protegida contra registro vazio. 
						- MsgInfo suprimida em JOB. RTRIM no filtro de filial Oracle. 
						- Removido (NOLOCK).
			04/08/2026; GAP 228 Pedro Oliveira; 
						- Adicionado botao de atualizacao de dados (U_CAZ02Sch).
						- Adicionado filtro de dados ao abrir a tela.
						- Adicionado botao de atualizacao de tela.
						- Adicionado controle de semafaro para execucao de job manual.
						- Ao compensar titulos realiza a exclusao da tabela de controle z02.
						- Modificacoes de status e descricao de status.
						- Nao exibir titulos compensados - status diferente de '01'.
			21/08/2026; Pedro Oliveira;
						- Validacao de placas duplicadas CL/F na populacao da Z02 (fCargaDup/lPlacaDup).
						- Status Placas iguais CL/F no lugar do falso positivo Qualquer Diferente.
						- Distincao Placa incorreta vs Lcto somente fornec via CNPJ cliente/fornecedor (fBuscaSE1).
			17/09/2026; Pedro Oliveira;
						- DUPFOR/DUPCLI com prioridade sobre SOFOR/PLINC na populacao da Z02.
						- Duas placas iguais no SE2 sem SE1 passam a DUPFOR, nao SOFOR.
			10/11/2026; Gilvan Reis;
			            - Removido o campo E1_XBLQREC da query na funcao POPUZ02, chamado ID 000950
			19/11/2026; Joni; chamado 000991
						- Executar Scheduler pela tela processa todas as filiais do grupo logado, como o
						  agendamento (antes usava a filial fixa 2010011001 do DEFAULT e, com o filtro
						  E2_FILORIG do chamado 000950, nao achava os titulos das demais filiais).
						- Titulos a pagar de integracao (AUTOWARE/DEALERNET entram com E2_XBLOCKP = A,
						  Bloq. Analise Fiscal, e passam a F, Analise Fiscal Efetuada) entram no Cockpit.
						- Na compensacao pela tela, o padrao (EvalTrigger, na gravacao da baixa do FINA450)
						  executa ExecBlock(FunName()); com FunName() = CAZ02 abria outro Cockpit e a
						  execucao manual parava esperando o usuario. U_CAZ02 nao abre a tela nessa chamada.
@history    24/11/2026; Pedro Oliveira; Removida a legenda de cor rosa PLACA INCORRETA (popup Legenda e regra de cor do browse). Sem alteracao de regra de negocio.
@history    03/12/2026; Joni; chamado 001026 (analise de apoio ao Pedro, nao compilado)
						- Agendamento (JOB): SetFunName("CAZ02") depois do PREPARE ENVIRONMENT. A compensacao do
						  FINA450 grava FK1/FK2_ORIGEM e E5_ORIGEM com FunName(), que no job e "RPC". Seguro porque
						  o U_CAZ02 ja sai quando chamado pelo EvalTrigger (chamado 000991).
						- fLimpaZ02: antes de compensar, exclui da Z02 o registro cujo titulo a pagar (Z02_RECSE2)
						  ou a receber (Z02_RECSE1) nao existe mais ou foi excluido no Financeiro.
@type       User function
/*/
//------------------------------------------------------------------
User Function CAZ02()


	Local aArea      := GetArea()
	Local oBrowse
	Local cFunBkp    := FunName()
	Local cWhere     := "!Z02_STATUS $ '01,04'"

	Private cTitulo  := "Cockpit Usado na Troca"

	//Chamado 000991: chamada pelo padrao como ponto de entrada da rotina (EvalTrigger -> ExecBlock(FunName()))
	//durante a compensacao do Executar Scheduler; nao e o usuario abrindo o Cockpit
	If FWIsInCallStack("EVALTRIGGER")
		Return Nil
	EndIf

	//Public cRetVlCom := "" //Recebe a mensagem do retorno do ponto de entrada F450ValCon

	SetFunName("CAZ02")

	//cWhere := fCAZ02Param()

	//If Empty(cWhere)
	//	Return
	//EndIf

	//Instânciando FWMBrowse - Somente com dicionário de dados
	oBrowse := FWMBrowse():New()
	oBrowse:SetAlias("Z02")
	oBrowse:SetDescription(cTitulo)
	oBrowse:SetFilterDefault(cWhere)

	


	//oBrowse:AddLegend( "Z02->Z02_STATUS == '01'", "GREEN"	,  "Compensado" )
	oBrowse:AddLegend( "Z02->Z02_STATUS == '02' .and. ALLTRIM(Z02->Z02_DSTATU) == '"+Z02_VLDIF+"' ", "YELLOW"	,  Z02_VLDIF )
	oBrowse:AddLegend( "Z02->Z02_STATUS == '03' .AND. ALLTRIM(Z02->Z02_DSTATU) == '"+Z02_ERRO+"' " , "BLACK"		,  Z02_ERRO )
	oBrowse:AddLegend( "Z02->Z02_STATUS == '03' .AND. ALLTRIM(Z02->Z02_DSTATU) == '"+Z02_SOFOR+"' ", "RED"		,  Z02_SOFOR )
	oBrowse:AddLegend( "Z02->Z02_STATUS == '03' .and. ALLTRIM(Z02->Z02_DSTATU) == '"+Z02_DUPFOR+"' ", "BLUE"		,  Z02_DUPFOR )
	oBrowse:AddLegend( "Z02->Z02_STATUS == '03' .and. ALLTRIM(Z02->Z02_DSTATU) == '"+Z02_DUPCLI+"' ", "WHITE"		,  Z02_DUPCLI )	
	//oBrowse:AddLegend( "Z02->Z02_STATUS == '04'", "BLUE"    ,  "Aguardando Compensacao" )

	//oBrowse:AddButton( "Atualizar Tela", {|| oBrowse:Refresh() }, NIL, 0, 0 )
	//oBrowse:AddButton( "Atualizar Filtros", {|| fCAZ02Refresh(oBrowse) }, NIL, 0, 0 )

	//Ativa a Browse
	oBrowse:Activate()

	SetFunName(cFunBkp)
	RestArea(aArea)
Return Nil

//------------------------------------------------------------------
/*/{Protheus.doc} fCAZ02Param
Exibe o ParamBox de filtros do Cockpit e monta a expressao de filtro (cWhere).
Retorna a expressao montada ou string vazia caso o usuario cancele.
@author     Wanderley M Silva
@since      13/07/2026
@version    1.0
@type       Static function
/*/
//------------------------------------------------------------------
Static Function fCAZ02Param()

	Local aParamBox  := {}
	Local aRet       := {}
	Local cWhere     := ""
	Local cFilDe     := Space(TamSX3("Z02_FILSE2")[1])
	Local cFilAte    := Space(TamSX3("Z02_FILSE2")[1])
	Local dDataDe    := CToD("")
	Local dDataAt    := CToD("")
	Local cDocDe     := Space(TamSX3("Z02_DOCSE2")[1])
	Local cDocAte    := Space(TamSX3("Z02_DOCSE2")[1])
	Local cPlaca     := Space(10)

	AAdd(aParamBox, {1, "De Filial"   , cFilDe , "@!", ".T.", "", ".T.", 50, .F.})
	AAdd(aParamBox, {1, "Até Filial"  , cFilAte, "@!", ".T.", "", ".T.", 50, .F.})
	AAdd(aParamBox, {1, "Data De"  	  , dDataDe, "@D", ".T.", "", ".T.", 50, .F.})
	AAdd(aParamBox, {1, "Data Ate"    , dDataAt, "@D", ".T.", "", ".T.", 50, .F.})
	AAdd(aParamBox, {1, "Documento De" , cDocDe , "@!", ".T.", "", ".T.", 50, .F.})
	AAdd(aParamBox, {1, "Documento Ate" , cDocAte , "@!", ".T.", "", ".T.", 50, .F.})
	AAdd(aParamBox, {1, "Placa"       , cPlaca , "@!", ".T.", "", ".T.", 50, .F.})

	If ParamBox(aParamBox, cTitulo, aRet)
		cWhere := " Z02_FILIAL == '" + xFilial("Z02") + "' "
		cWhere += " .AND. Z02_E2FORI >= '" + MV_PAR01 + "' .AND. Z02_E2FORI <= '" + MV_PAR02 +"' "
		cWhere += " .AND. DtoS(Z02_DTDOCP) >= '"+DtoS(MV_PAR03)+"' .AND. DtoS(Z02_DTDOCP) <= '"+DtoS(MV_PAR04)+"' "
		cWhere += " .AND. Z02_DOCSE2 >= '"+MV_PAR05+"' .AND. Z02_DOCSE2 <= '"+MV_PAR06+"' "
		If !Empty(MV_PAR07)
			cWhere += " .AND. Z02_PLACAF = '"+MV_PAR07+"'  "
		EndIf
		cWhere += " .AND. !Z02_STATUS $ '01,04'  "
	EndIf
Return cWhere

//------------------------------------------------------------------
/*/{Protheus.doc} fCAZ02Refresh
Acao do botao "Parametros": reabre o ParamBox e, se confirmado, aplica o
novo filtro no Browse ja instanciado e o atualiza (Refresh).
Se o usuario cancelar o ParamBox, o filtro/Browse atual sao mantidos.
@author     Wanderley M Silva
@since      13/07/2026
@version    1.0
@type       Static function
/*/
//------------------------------------------------------------------
Static Function fCAZ02Refresh(oBrowse)

	Local cNewWhere := fCAZ02Param()

	If !Empty(cNewWhere)
		oBrowse:SetFilterDefault(cNewWhere)
		oBrowse:Refresh()
	EndIf

Return Nil

//------------------------------------------------------------------
/*/{Protheus.doc} MenuDef
Definicao do menu da rotina CAZ02
@author     R.Melo - TOTVS
@since      30/09/2024
@version    1.0
@history    29/04/2026; Wanderley M Silva; Removido botao Processa Job de Dados (U_POPUZ02). Populacao realizada via Schedule U_CAZ02Sch.
@history    13/07/2026; Wanderley M Silva; Removido botao 'Processa Compensacao' (U_CAZ02X) do menu - nao sera mais utilizado via tela. Funcao U_CAZ02X mantida, pois ainda e chamada pelo Schedule CAZ02Sch.
@type       Static function
/*/
//------------------------------------------------------------------
Static Function MenuDef()
	Local aRot := {}

	ADD OPTION aRot TITLE 'Visualizar'            ACTION 'VIEWDEF.CAZ02'  OPERATION MODEL_OPERATION_VIEW   ACCESS 0 //OPERATION 1
	ADD OPTION aRot TITLE 'Legenda'               ACTION 'u_zMod1Leg'     OPERATION 6                      ACCESS 0 //OPERATION X
	ADD OPTION aRot TITLE 'Executar Scheduler'               ACTION 'U_CAZ02Sch()'     OPERATION 3                      ACCESS 0 //OPERATION X

	ADD OPTION aRot TITLE 'Atualizar Tela'               ACTION 'U_CAZ02Act(1)'     OPERATION 3                      ACCESS 0 //OPERATION X
	ADD OPTION aRot TITLE 'Atualizar Filtros'               ACTION 'U_CAZ02Act(2)'     OPERATION 3                      ACCESS 0 //OPERATION X

Return aRot

//------------------------------------------------------------------
/*/{Protheus.doc} ModelDef
Definicao do modelo de dados MVC da rotina CAZ02
@author     R.Melo - TOTVS
@since      30/09/2024
@version    1.0
@type       Static function
/*/
//------------------------------------------------------------------ 
Static Function ModelDef()
	//Criação do objeto do modelo de dados
	Local oModel := Nil

	//Criação da estrutura de dados utilizada na interface
	Local oStZ02 := FWFormStruct(1, "Z02")

	oModel := MPFormModel():New("CAZ02M",/*bPre*/, /*bPos*/,/*bCommit*/,/*bCancel*/)
	oModel:AddFields("FORMZ02",/*cOwner*/,oStZ02)

	//Setando a chave primária da rotina
	oModel:SetPrimaryKey({'Z02_FILIAL','Z02_COD'})
	oModel:SetDescription("Modelo de Dados do Cadastro "+cTitulo)
	oModel:GetModel("FORMZ02"):SetDescription("Formulário do Cadastro "+cTitulo)
Return oModel

//------------------------------------------------------------------
/*/{Protheus.doc} ViewDef
Definicao da view MVC da rotina CAZ02
@author     R.Melo - TOTVS
@since      30/09/2024
@version    1.0
@type       Static function
/*/
//------------------------------------------------------------------
Static Function ViewDef()

	//Local aStruZ02    := Z02->(DbStruct())
	Local oModel := FWLoadModel("CAZ02")
	Local oStZ02 := FWFormStruct(2, "Z02")
	Local oView := Nil

	//Criando a view que será o retorno da função e setando o modelo da rotina
	oView := FWFormView():New()
	oView:SetModel(oModel)
	//Atribuindo formulários para interface
	oView:AddField("VIEW_Z02", oStZ02, "FORMZ02")
	oView:CreateHorizontalBox("TELA",100)
	oView:EnableTitleView('VIEW_Z02', 'Dados - '+cTitulo )
	oView:SetCloseOnOk({||.T.})
	oView:SetOwnerView("VIEW_Z02","TELA")

Return oView
//------------------------------------------------------------------
/*/{Protheus.doc} zMod1Leg
Exibe a legenda de cores do Cockpit de Compensacao de Trocas
@author     R.Melo - TOTVS
@since      30/09/2024
@version    1.0
@type       User function
/*/
//------------------------------------------------------------------
User Function zMod1Leg()

	Local aLegenda := {}

	//Monta as cores
	//AADD(aLegenda,{"BR_VERDE",     "Compensado"    })
	AADD(aLegenda,{"BR_AMARELO",   Z02_VLDIF })
	AADD(aLegenda,{"BR_PRETO",   Z02_ERRO})
	AADD(aLegenda,{"BR_VERMELHO",  Z02_SOFOR })
	AADD(aLegenda,{"BR_AZUL",  Z02_DUPFOR })
	AADD(aLegenda,{"BR_BRANCO",  Z02_DUPCLI })
	//AADD(aLegenda,{"BR_AZUL",      "Aguardando Compensacao"   })
	BrwLegenda(cTitulo, "Status", aLegenda)

Return
//------------------------------------------------------------------
/*/{Protheus.doc} CAZ02X
Reprocessa a compensacao automatica dos titulos com status Aguardando (02) na Z02
@author     R.Melo - TOTVS
@since      30/09/2024
@version    1.0
@history    29/04/2026; Wanderley M Silva; Suprimido MsgInfo quando executado via JOB (IsBlind). lIsJob controlado via IsBlind() consistente com POPUZ02.
@history    09/06/2026; Wanderley M Silva; Chamado 000750 - lIsJob agora recebido via aParxZ[3], capturado no CAZ02Sch antes do PREPARE ENVIRONMENT.
@type       User function
/*/
//------------------------------------------------------------------
User Function CAZ02X(aParxZ)

	Local aArea		:= {}
	Local nCt		:= 0
	Local lIsJob	:= .T.
	Local cEmpresa	:= ""
	Local cFilPar	:= ""
	Local cQuery	:= ""
	Local cAliasQry := ""
	Local cDir 		:= SuperGetMv("FS_C012281",.F.,"\system\log\")
	Local cArquivo 	:= cDir + dtos(date()) + "Log_CockPitUsadoTroca.txt"
	DEFAULT aParxZ := {'01','2010011001',.F.}

	lIsJob := aParxZ[3] //Chamado 000750: recebido do CAZ02Sch capturado antes do PREPARE ENVIRONMENT

	GrvArqTxt(cArquivo, "CAZ02X" + time() )
	GrvArqTxt(cArquivo, FunName())
	GrvArqTxt(cArquivo, cValToChar(lIsJob))

	If lIsJob
		cEmpresa:= aParxZ[1]
		cFilPar := aParxZ[2]

		//RpcSetType(3)
		//PREPARE ENVIRONMENT EMPRESA cEmpresa FILIAL cFilPar
		aArea := Z02->(FWGetArea())
	Else
		aArea := FWGetArea()
	Endif

	//Chamado 001026: Z02 sem titulo correspondente no Financeiro (SE2/SE1 excluido) sai antes de compensar
	fLimpaZ02(cArquivo)

	//Ajuste realizado pelo chamado 000064
	cQuery := " SELECT Z02.Z02_RECSE1, Z02.Z02_RECSE2, Z02.R_E_C_N_O_ RECZ02 "
	cQuery += " FROM " + RetSqlName("Z02") + " Z02 "
	cQuery += " WHERE 1 = 1 "
	cQuery +=   " AND Z02.Z02_FILIAL = ? "
	cQuery +=   " AND Z02.D_E_L_E_T_ = ? "
	cQuery +=   " AND Z02.Z02_STATUS = ? "
	cQuery := ChangeQuery(cQuery)

	GrvArqTxt(cArquivo, "Linha 185 - CAZ02")
	GrvArqTxt(cArquivo, cQuery)

	cAliasQry := GetNextAlias()

	DbUseArea(.T., "TOPCONN", TCGenQry2(,, cQuery, {FwXFilial("Z02"), " ", "04"}), cAliasQry)

	(cAliasQry)->(DbGoTop())

	While (cAliasQry)->(!(EoF()))
		//Caso esteja marcado, aumenta o contador
		nCt++

		If lIsJob//Denis Rodrigues 29/05/2026 - Tratamento para quando rodar no schedule - Ocorrência: 000750
			fAuto450((cAliasQry)->Z02_RECSE1, (cAliasQry)->Z02_RECSE2, (cAliasQry)->RECZ02, lIsJob)
		Else
			Processa({|| fAuto450((cAliasQry)->Z02_RECSE1, (cAliasQry)->Z02_RECSE2, (cAliasQry)->RECZ02, lIsJob)}, "Executando Registro: " + cValToChar(nCt))
		EndIf

		(cAliasQry)->(DbSkip())
	EndDo

	(cAliasQry)->(DbCloseArea())
	// deletar os registros com erro que ja foram compensados
	cQuery := " SELECT Z02.R_E_C_N_O_ RECZ02 FROM "+CRLF
	cQuery += " " + RetSqlName("Z02") + " Z02 "+CRLF
	cQuery += " INNER JOIN " + RetSqlName("SE2") + " SE2 ON "+CRLF
	cQuery += " SE2.D_E_L_E_T_<>'*' "+CRLF
	cQuery += " AND E2_FILORIG=Z02_E2FORI "+CRLF
	cQuery += " AND SE2.R_E_C_N_O_=Z02_RECSE2 "+CRLF
	cQuery += " AND E2_BAIXA <> ' ' "+CRLF
	cQuery += " WHERE Z02.D_E_L_E_T_<>'*' "+CRLF
	cQuery += " AND Z02_STATUS='03' "+CRLF
	cQuery += " AND Z02_FILIAL='"+FwXFilial("Z02")+"' "+CRLF
	cAliasQry := MPSysOpenQuery(cQuery)
	(cAliasQry)->(DbGoTop())
	While (cAliasQry)->(!(EoF()))
		Z02->( DbGoto( (cAliasQry)->RECZ02 ))
		Z02->( Reclock("Z02",.f.) )
			Z02->( DbDelete() )
		Z02->( MsUnlock() )
		(cAliasQry)->(DbSkip())
	EndDo
	(cAliasQry)->(DbCloseArea())
	

	If !lIsJob
		//Chamado 000991: o acionamento pela tela informa o que foi atualizado (aParxZ[4])
		MsgInfo('Processamento concluido com sucesso. ' + IIf(Len(aParxZ) >= 4 .And. ValType(aParxZ[4]) == "C", aParxZ[4], "") + 'Verifique os status da compensação !', "TOTVS")
	EndIf

	FwRestArea(aArea)

Return NIL

//------------------------------------------------------------------
/*/{Protheus.doc} fLimpaZ02
Exclui da Z02 o registro cujo titulo a pagar (Z02_RECSE2) ou a receber (Z02_RECSE1, quando
informado) nao existe mais ou foi excluido no Financeiro. O POPUZ02 so le titulos em aberto e
nunca remove a Z02; a alteracao do titulo a pagar ja remove (FA050ALT), mas a exclusao nao.
@author     Joni
@since      03/12/2026
@version    1.0
@param      cArquivo, character, Log do Cockpit (FS_C012281)
@return     numeric, quantidade de registros excluidos da Z02
@history    03/12/2026; Joni; Chamado 001026 (titulo 11130 na Z02 sem SE2)
@type       Static function
/*/
//------------------------------------------------------------------
Static Function fLimpaZ02(cArquivo)

	Local aAreaZ02	:= Z02->(FWGetArea())
	Local cQuery	:= ""
	Local cAliasQry	:= ""
	Local nExc		:= 0

	cQuery := " SELECT Z02.R_E_C_N_O_ RECZ02 FROM " + RetSqlName("Z02") + " Z02 " + CRLF
	cQuery += " WHERE Z02.D_E_L_E_T_ <> '*' " + CRLF
	cQuery += " AND Z02.Z02_FILIAL = '" + FwXFilial("Z02") + "' " + CRLF
	cQuery += " AND ( NOT EXISTS ( SELECT SE2.R_E_C_N_O_ FROM " + RetSqlName("SE2") + " SE2 " + CRLF
	cQuery += "                     WHERE SE2.R_E_C_N_O_ = Z02.Z02_RECSE2 AND SE2.D_E_L_E_T_ <> '*' ) ) " + CRLF
	cAliasQry := MPSysOpenQuery(cQuery)

	While (cAliasQry)->(!(EoF()))
		Z02->( DbGoto( (cAliasQry)->RECZ02 ) )
		GrvArqTxt(cArquivo, "Chamado 001026 - Z02 sem titulo no Financeiro, excluido: recno " + cValToChar((cAliasQry)->RECZ02);
			+ " SE2 " + AllTrim(Z02->Z02_PRESE2) + "/" + AllTrim(Z02->Z02_DOCSE2) + " fornecedor " + AllTrim(Z02->Z02_FORNEC);
			+ " SE1 " + AllTrim(Z02->Z02_PRESE1) + "/" + AllTrim(Z02->Z02_DOCSE1) + " placa " + AllTrim(Z02->Z02_PLACAF))
		If Z02->( Reclock("Z02",.F.) )
			Z02->( DbDelete() )
			Z02->( MsUnlock() )
			nExc++
		EndIf
		(cAliasQry)->(DbSkip())
	EndDo
	(cAliasQry)->(DbCloseArea())

	FWRestArea(aAreaZ02)

Return nExc

//------------------------------------------------------------------
/*/{Protheus.doc} fAuto450
Efetua a compensacao automatica de um par SE1/SE2 via MSExecAuto (Fina450)
@author     R.Melo - TOTVS
@since      03/10/2024
@version    1.0
@history    09/06/2026; Wanderley M Silva; Chamado 000729 - Corrigido status gravado no Else da fPreValid de 04 para 03 (Divergente), alinhado com regra de negocio definida pelo funcional.
@type       Static function
/*/
//------------------------------------------------------------------
Static Function fAuto450(nRecSE1,nRecSE2,nRecZ02,lIsJob)

	Local aAutoCab	:= {}
	Local aAreaSE1	:= SE1->(FWGetArea())
	Local aAreaSE2	:= SE2->(FWGetArea())
	Local aSE1450	:= {}
	Local aSE2450	:= {}
	Local aFilCmp	:= {}
	Local dDtIni	As Date
	Local dDtFim	As Date
	Local cMsgErro  := ""
	Local cMsgRet   := ""
	Local cDir 		:= SuperGetMv("FS_C012281",.F.,"\system\log\")
	Local cArquivo 	:= cDir + dtos(date()) + "Log_CockPitUsadoTroca.txt"
	Local cRet		:= ""
	Local aLogErr		:= {}
	Local aLogErr2		:= {}
	Local lcontinua		:= .F.

	DEFAULT lIsJob := .F.

	Private lMsHelpAuto := .T.
	Private lMsErroAuto := .F.

	SE1->(DbSetOrder(1))
	SE2->(DbSetOrder(1))

	SE1->(DbGoto(nRecSE1))
	AAdd(aSE1450, {SE1->E1_FILIAL+SE1->E1_PREFIXO+SE1->E1_NUM+SE1->E1_PARCELA+SE1->E1_TIPO})
	If ascan(aFilCmp,SE1->E1_FILIAL) == 0
		Aadd(aFilCmp, SE1->E1_FILORIG) //Ex.: E2_FILIAL - "1110" - M0_CODFIL = "1110010166"
	EndIf

	SE2->(DbGoto(nRecSE2))
	AAdd(aSE2450, {SE2->E2_FILIAL+SE2->E2_PREFIXO+SE2->E2_NUM+SE2->E2_PARCELA+SE2->E2_TIPO+SE2->E2_FORNECE+SE2->E2_LOJA})
	If ascan(aFilCmp,SE2->E2_FILIAL) == 0
		Aadd(aFilCmp, SE2->E2_FILORIG) //Ex.: E2_FILIAL - "1110" - M0_CODFIL = "1110010166"
	EndIf

	//Ajuste realizado pelo chamado 000064
	dDtIni := IIf(SE1->E1_VENCREA < SE2->E2_VENCREA, SE1->E1_VENCREA, SE2->E2_VENCREA)
	dDtFim := IIf(SE1->E1_VENCREA > SE2->E2_VENCREA, SE1->E1_VENCREA, SE2->E2_VENCREA)

	IF lcontinua := fPreValid(aSE1450[1][1],aSE2450[1][1],@cMsgRet)


		GrvArqTxt(cArquivo, VarInfo("SE1",aSE1450))
		GrvArqTxt(cArquivo, "======================================")
		GrvArqTxt(cArquivo, VarInfo("SE2",aSE2450))
		GrvArqTxt(cArquivo, "======================================")
		GrvArqTxt(cArquivo, VarInfo("Filial",aFilCmp))

		aAutoCab := {	{"AUTDVENINI450", dDtIni 			, nil},;
			{"AUTDVENFIM450", dDtFim			, nil},;
			{"AUTNLIM450"   , SE1->E1_VALOR		, nil},;
			{"AUTCCLI450"   , SE1->E1_CLIENTE	, nil},;
			{"AUTCLJCLI"    , SE1->E1_LOJA		, nil},;
			{"AUTCFOR450"   , SE2->E2_FORNECE	, nil},;
			{"AUTCLJFOR"    , SE2->E2_LOJA		, nil},;
			{"AUTCMOEDA450" , "01"				, nil},;
			{"AUTNDEBCRED"  , 1					, nil},;
			{"AUTLTITFUTURO", .F.				, nil},;
			{"AUTARECCHAVE" , aSE1450			, nil},;
			{"AUTAPAGCHAVE" , aSE2450			, nil},;
			{"AUTAFILCOMP"  , aFilCmp			, nil}}

		//Fina450(nil, aAutoCab, 3)
		MSExecAuto({|x,y,z| Fina450(x,y,z)}, nil , aAutoCab , 3 )

		GrvArqTxt(cArquivo, "------------------------------------")

		SE1->(DbGoto(nRecSE1))
		SE2->(DbGoto(nRecSE2))
		Z02->(DbGoto(nRecZ02))

		If Empty(SE1->E1_BAIXA)
			lMsErroAuto := .T.
			cMsgErro := "Compensação não efetuada! Falso positivo"
		EndIf

		If !lMsErroAuto
			GrvArqTxt(cArquivo, "Titulo compensado com sucesso! "+ CRLF;
				+'Filial:    ' + Z02->Z02_FILSE1 + CRLF;
				+'Prefixo:   ' + Z02->Z02_PRESE1  + CRLF;
				+'Documento: ' + Z02->Z02_DOCSE1  + CRLF;
				+'Tipo:      ' + Z02->Z02_TIPSE1 + CRLF;
				+'Cliente:   ' + Z02->Z02_CLIENTE + CRLF;
				+'Loja Cli:  ' + Z02->Z02_LOJAC   + CRLF)
			// Contabilizacao: automatica via JOB, interativa via tela
			If lIsJob
				confirmsx8() // Confirma sem abrir tela de lancamentos contabeis
			Else
				confirmsx8()     // Abre tela de lancamentos contabeis (execucao manual)
			EndIf

			cRet:= '01' //Compensado com Sucesso

			RecLock('Z02', .F.)
			Z02->Z02_STATUS := cRet
			Z02->Z02_DSTATU:= "Lçto OK AR/AP"
			Z02->(DbDelete()) // Deleta o registro da Z02 ao compensar conforme gap id 228
			Z02->(MsUnlock())

		Else

			aLogErr  := GetAutoGRLog()
			aLogErr2 := TrataErro( aLogErr ) //Trata log a partir do erro do execauto
			If Empty(cMsgErro)
				cMsgErro := aLogErr2[1]
			EndIf

			GrvArqTxt(cArquivo, "Erro na Compensação!"+ CRLF;
				+'Filial:    ' + Z02->Z02_FILSE1 + CRLF;
				+'Prefixo:   ' + Z02->Z02_PRESE1  + CRLF;
				+'Documento: ' + Z02->Z02_DOCSE1  + CRLF;
				+'Tipo:      ' + Z02->Z02_TIPSE1 + CRLF;
				+'Cliente:   ' + Z02->Z02_CLIENTE + CRLF;
				+'Loja Cli:  ' + Z02->Z02_LOJAC   + CRLF)

			cMsgErro += '' + CRLF + "Erro na Compensação!"+ CRLF
			cMsgErro += 'Filial:    ' + Z02->Z02_FILSE1 + CRLF
			cMsgErro += 'Prefixo:   ' + Z02->Z02_PRESE1  + CRLF
			cMsgErro += 'Documento: ' + Z02->Z02_DOCSE1  + CRLF
			cMsgErro += 'Tipo:      ' + Z02->Z02_TIPSE1 + CRLF
			cMsgErro += 'Cliente:   ' + Z02->Z02_CLIENTE + CRLF
			cMsgErro += 'Loja Cli:  ' + Z02->Z02_LOJAC

			GrvArqTxt(cArquivo, "CAZ02 Log" )
			GrvArqTxt(cArquivo, cMsgErro)

			cRet := '03'

			RecLock('Z02', .F.)
			Z02->Z02_STATUS := cRet
			Z02->Z02_OBSAUT := cMsgErro
			Z02->Z02_DSTATU:= Z02_ERRO
			Z02->(MsUnlock())

			rollbacksx8()
			//MostraErro()
		EndIf

	Else
		//Em caso de erro na pre-validacao da placa
		SE1->(DbGoto(nRecSE1))
		SE2->(DbGoto(nRecSE2))
		Z02->(DbGoto(nRecZ02))

		cMsgErro += cMsgRet + CRLF + CRLF

		cMsgErro += '' + CRLF + "Erro na Compensação!"+ CRLF
		cMsgErro += 'Filial:    ' + Z02->Z02_FILSE1 + CRLF
		cMsgErro += 'Prefixo:   ' + Z02->Z02_PRESE1  + CRLF
		cMsgErro += 'Documento: ' + Z02->Z02_DOCSE1  + CRLF
		cMsgErro += 'Tipo:      ' + Z02->Z02_TIPSE1 + CRLF
		cMsgErro += 'Cliente:   ' + Z02->Z02_CLIENTE + CRLF
		cMsgErro += 'Loja Cli:  ' + Z02->Z02_LOJAC

		GrvArqTxt(cArquivo, "CAZ02 Log" + CRLF)
		GrvArqTxt(cArquivo, cMsgErro)

		RecLock('Z02', .F.)
		Z02->Z02_STATUS := '03' //Chamado 000729: Divergente - placa duplicada deve ser tratada manualmente no Cockpit
		Z02->Z02_OBSAUT := cMsgErro
		Z02->Z02_DSTATU := IIf("titulo a pagar" $ cMsgRet, Z02_DUPFOR, Z02_DUPCLI)
		Z02->(MsUnlock())

	Endif

	FWRestArea(aAreaSE1)
	FWRestArea(aAreaSE2)

Return


//------------------------------------------------------------------
/*/{Protheus.doc} POPUZ02
Popula a tabela Z02 com os titulos a pagar (SE2) e a receber (SE1) vinculados por placa de veiculo
@author     R.Melo - TOTVS
@since      03/10/2024
@version    1.0
@history    29/04/2026; Wanderley M Silva; Corrigido lIsJob para IsBlind(). Protecao contra registro vazio quando query retorna sem dados. RTRIM no filtro de filial Oracle. Removido (NOLOCK). RTRIM(SE1.E1_FILIAL) no JOIN.
@history    09/06/2026; Wanderley M Silva; Chamado 000750 - lIsJob agora recebido via aParXP[3], capturado no CAZ02Sch antes do PREPARE ENVIRONMENT.
@history    21/08/2026; Pedro Oliveira; Validacao de placas duplicadas CL/F na populacao. Status Placas iguais CL/F substitui o falso positivo Qualquer Diferente. Distincao Placa incorreta vs Lcto somente fornec por CNPJ (fBuscaSE1).
@history    17/09/2026; Pedro Oliveira; Prioridade DUPFOR/DUPCLI sobre SOFOR/PLINC. Duas placas iguais no SE2 sem SE1 classificam DUPFOR. fCargaDup SE2 ignora titulo bloqueado (E2_XBLOCKP).
@type       User function
/*/
//------------------------------------------------------------------
User Function POPUZ02(aParXP)

	Local lIsJob 	:= .T.
	Local cTabSe2	:= ''
	Local cNum		:= ''
	Local cPlaca	:= ''
	Local cNumE1	:= ''
	Local lReclock	:= .T.
	Local lDuplic	:= .F.
	Local aAreaZ02	:= {}
	Local cEmpresa	:= ""
	Local cFilPar	:= ""
	Local cStatus	:= ""
	Local cDStatus	:= ""
	Local nRecnoZ02	:= 0
	Local aCargaDup	:= {}
	Local aDupCli	:= {}
	Local aDupFor	:= {}
	Local lDupCli	:= .F.
	Local lDupFor	:= .F.
	Local nRecSE1	:= 0
	Local aAreaSE1	:= {}
	Local cDir 		:= SuperGetMv("FS_C012281",.F.,"\system\log\")
	Local cArquivo 	:= cDir + dtos(date()) + "Log_CockPitUsadoTroca.txt"
	Local nLidos	:= 0 //Chamado 000991: titulos a pagar lidos, para o resumo do acionamento pela tela
	DEFAULT aParXP := {'01','2010022001',.F.}//Filial Anapolis

	lIsJob := aParXP[3] //Chamado 000750: recebido do CAZ02Sch capturado antes do PREPARE ENVIRONMENT

	GrvArqTxt(cArquivo, "POPUZ02")
	GrvArqTxt(cArquivo, FunName())
	GrvArqTxt(cArquivo, cValToChar(lIsJob))
	GrvArqTxt(cArquivo, "Filial: " + cValToChar(aParXP[2]))

	If lIsJob
		cEmpresa:= aParXP[1]
		cFilPar := aParXP[2]

		//RpcSetType(3)
		//PREPARE ENVIRONMENT EMPRESA cEmpresa FILIAL cFilPar

	Endif

	aAreaZ02 := Z02->(FWGetArea())
	cTabSe2	 := GetNextAlias()

	Z02->(DBSetOrder(1)) //Z02_FILSE2+Z02_FORNEC+Z02_LOJAF+Z02_DOCSE2

	//Ajuste chamado CAZ02: RTRIM no filtro de filial para Oracle (banco sem padding)
	//                      Removido (NOLOCK) invalido no Oracle
	//                      E5_IDENTEE/E5_MOTBX mantidos no ON do SE5 - correto para LEFT JOIN
	//                      Adicionado filtro SE1.E1_FILIAL para nao trazer SE1 de outras filiais

	BeginSql Alias cTabSe2

        SELECT DISTINCT
			   SE2.R_E_C_N_O_ AS RECNOSE2, SE2.E2_FILIAL, SE2.E2_XPLACA,
			   SE2.E2_PREFIXO, SE2.E2_TIPO, SE2.E2_NUM, SE2.E2_PARCELA,
               SE2.E2_FORNECE, SE2.E2_LOJA, SE2.E2_NOMFOR, SE2.E2_VALOR, SE2.E2_EMISSAO,
               SE1.R_E_C_N_O_ AS RECNOSE1, SE1.E1_FILIAL, SE1.E1_XPLACA,
			   SE1.E1_PREFIXO, SE1.E1_TIPO, SE1.E1_NUM, SE1.E1_PARCELA,
               SE1.E1_CLIENTE, SE1.E1_LOJA, SE1.E1_NOMCLI, SE1.E1_VALOR, SE1.E1_EMISSAO,
               SE5.E5_MOTBX, SE5.E5_SITUACA, SE2.E2_FILORIG, SE1.E1_FILORIG
        FROM %Table:SE2% SE2

        LEFT JOIN %Table:SE1% SE1
		ON SE1.E1_XPLACA          = SE2.E2_XPLACA
		AND RTRIM(SE1.E1_FILIAL)  = RTRIM(SE2.E2_FILIAL)
		AND SE1.E1_BAIXA          = ' '
	  //AND SE1.E1_XBLQREC		  = ' '//Denis Rodrigues 29/05/2026 - Ocorrência 000750
	                                   //Gilvan Reis     10/11/2026 - Ocorrencia 000940
		AND SE1.%NotDel%

		LEFT JOIN %Table:SE5% SE5
		ON SE5.E5_FILIAL  = SE2.E2_FILIAL
		AND SE5.E5_PREFIXO = SE2.E2_PREFIXO
		AND SE5.E5_NUMERO  = SE2.E2_NUM
		AND SE5.E5_TIPO    = SE2.E2_TIPO
		AND SE5.E5_FORNECE = SE2.E2_FORNECE
		AND SE5.E5_LOJA    = SE2.E2_LOJA
		AND SE5.E5_IDENTEE <> ' '
		AND SE5.E5_MOTBX   = 'CEC'
        AND SE5.%NotDel%

        WHERE RTRIM(SE2.E2_FILIAL) = RTRIM(%Exp:FwXFilial("SE2")%)
          AND SE2.E2_XPLACA  <> ' '
          AND SE2.E2_BAIXA   = ' '
		  //Chamado 000991: titulo de integracao (AUTOWARE/DEALERNET) entra com bloqueio A (Bloq. Analise Fiscal)
		  //e passa a F (Analise Fiscal Efetuada); os demais bloqueios de pagamento continuam fora do Cockpit
		  AND SE2.E2_XBLOCKP IN (' ','A','F')
		  AND SE2.E2_FILORIG = %Exp:aParXP[2]%
          AND SE2.%NotDel%
		ORDER BY SE2.E2_FILIAL, SE2.E2_XPLACA

	EndSql

	// Validacao: nao processar se a query nao retornou registros (evita registro vazio na Z02)
	If (cTabSe2)->(EOF())
		(cTabSe2)->(DbCloseArea())
		FWRestArea(aAreaZ02)
		Return nLidos
	EndIf

	// Precarrega placas duplicadas no SE1 (cliente) e no SE2 (fornecedor)
	aCargaDup := fCargaDup()
	aDupCli   := aCargaDup[1]
	aDupFor   := aCargaDup[2]

	While (cTabSe2)->(!EOF())

		nLidos++
		lReclock	:= .T.
		lDuplic 	:= .F.
		lDupCli		:= lPlacaDup(aDupCli, (cTabSe2)->E1_XPLACA)
		lDupFor		:= lPlacaDup(aDupFor, (cTabSe2)->E2_XPLACA)
		nRecSE1		:= (cTabSe2)->RECNOSE1
		// JOIN por placa nao achou SE1: busca AR do mesmo CNPJ com placa diferente
		If Empty((cTabSe2)->E1_XPLACA)
			nRecSE1 := fBuscaSE1((cTabSe2)->E2_FILIAL, (cTabSe2)->E2_FORNECE, (cTabSe2)->E2_LOJA, (cTabSe2)->E2_XPLACA, (cTabSe2)->E2_VALOR)
		EndIf
		nRecnoZ02	:= z02Found( (cTabSe2)->RECNOSE2, nRecSE1 )
		if nRecnoZ02 > 0
			Z02->(DbGoto(nRecnoZ02))
		end
		If !Empty(cNum) .And. !Empty(cPlaca)
			If cNum <> (cTabSe2)->E2_NUM
				If AllTrim(cPlaca) == AllTrim((cTabSe2)->E2_XPLACA)
					If nRecnoZ02 > 0
						lReclock	:= .F.
						lDuplic 	:= .T.
						If lDupFor
							cStatus	:= '03'
							cDStatus:= Z02_DUPFOR
						ElseIf lDupCli
							cStatus	:= '03'
							cDStatus:= Z02_DUPCLI
						ElseIf (cTabSe2)->E2_VALOR <> (cTabSe2)->E1_VALOR .Or. (cTabSe2)->E2_FILIAL <>  (cTabSe2)->E1_FILIAL
							cStatus := '02'
							cDStatus:= Z02_VLDIF
						ElseIf (cTabSe2)->E2_VALOR == (cTabSe2)->E1_VALOR .AND. (cTabSe2)->E2_FILIAL == (cTabSe2)->E1_FILIAL .And. cNumE1 <> (cTabSe2)->E1_NUM
							cStatus	:= '04'
							cDStatus:="Aguarda Compensação"
						Else
							cStatus	:= '03'
							cDStatus:= Z02_ERRO
						EndIf
					EndIf
				EndIf
			EndIf
		EndIf

		If !lDuplic
			If cNum <> (cTabSe2)->E2_NUM
				cNum 	:= (cTabSe2)->E2_NUM
				cPlaca	:= (cTabSe2)->E1_XPLACA
				cNumE1	:= (cTabSe2)->E1_NUM
			EndIf

			If nRecnoZ02 > 0
				lReclock:= .F.
			EndIf
			//Ajuste realizado pelo chamado 000064
			Do Case
			Case !Empty((cTabSe2)->E5_MOTBX) .And. Empty((cTabSe2)->E5_SITUACA) //Cancelados não são considerado compensados
				cStatus:= '01'
				cDStatus:="Não considera comp."
			Case lDupFor
				cStatus:= '03'
				cDStatus:= Z02_DUPFOR
			Case lDupCli
				cStatus:= '03'
				cDStatus:= Z02_DUPCLI
			Case Empty((cTabSe2)->E1_XPLACA)
				If nRecSE1 > 0
					cStatus:= '03'
					cDStatus:= Z02_SOFOR
				Else
					cStatus:= '03'
					cDStatus:= Z02_SOFOR
				EndIf
			Case (cTabSe2)->E1_VALOR == 0
				cStatus:= '03'
				cDStatus:= Z02_SOFOR
			Case (cTabSe2)->E2_VALOR == (cTabSe2)->E1_VALOR .AND. (cTabSe2)->E2_FILIAL == (cTabSe2)->E1_FILIAL .AND. AllTrim((cTabSe2)->E1_XPLACA) == AllTrim((cTabSe2)->E2_XPLACA)
				cStatus:= '04'
				cDStatus:= "Aguarda Compensação"
			Case (cTabSe2)->E2_VALOR <> (cTabSe2)->E1_VALOR .OR. (cTabSe2)->E2_FILIAL <>  (cTabSe2)->E1_FILIAL
				cStatus:= '02'
				cDStatus:= Z02_VLDIF
			Otherwise
				cStatus:= '03'
				cDStatus:= Z02_ERRO
			Endcase

		EndIf

		If nRecnoZ02 > 0
			lReclock:= .F.
		EndIf

		If nRecSE1 > 0
			aAreaSE1 := SE1->(FWGetArea())
			SE1->(DbGoto(nRecSE1))
		EndIf
		GrvArqTxt(cArquivo, "Linha: 539 gravando registros na Z02" )
		GrvArqTxt(cArquivo, cValToChar(lReclock))
		GrvArqTxt(cArquivo, "titulos SE2: " + (cTabSe2)->E2_NUM + " titulo SE1: " + IIf(nRecSE1 > 0, SE1->E1_NUM, (cTabSe2)->E1_NUM))
		RecLock('Z02',lReclock)
		If lReclock
			Z02->Z02_FILIAL:= FWxFilial("Z02")
		EndIf
		Z02->Z02_STATUS:= cStatus
		Z02->Z02_FORNEC:= (cTabSe2)->E2_FORNECE
		Z02->Z02_LOJAF := (cTabSe2)->E2_LOJA
		Z02->Z02_NOMEF := (cTabSe2)->E2_NOMFOR
		Z02->Z02_FILSE2:= (cTabSe2)->E2_FILIAL
		Z02->Z02_DOCSE2:= (cTabSe2)->E2_NUM
		Z02->Z02_DTDOCP:= STOD((cTabSe2)->E2_EMISSAO)
		Z02->Z02_PLACAF:= (cTabSe2)->E2_XPLACA
		Z02->Z02_VALORF:= (cTabSe2)->E2_VALOR
		Z02->Z02_RECSE2:= (cTabSe2)->RECNOSE2
		Z02->Z02_TIPSE2:= (cTabSe2)->E2_TIPO
		Z02->Z02_PRESE2:= (cTabSe2)->E2_PREFIXO
		If nRecSE1 > 0
			Z02->Z02_CLIENT:= SE1->E1_CLIENTE
			Z02->Z02_LOJAC := SE1->E1_LOJA
			Z02->Z02_NOMEC := SE1->E1_NOMCLI
			Z02->Z02_FILSE1:= SE1->E1_FILIAL
			Z02->Z02_DOCSE1:= SE1->E1_NUM
			Z02->Z02_DTDOCR:= SE1->E1_EMISSAO
			Z02->Z02_PLACAC:= SE1->E1_XPLACA
			Z02->Z02_VALORC:= SE1->E1_VALOR
			Z02->Z02_RECSE1:= nRecSE1
			Z02->Z02_TIPSE1:= SE1->E1_TIPO
			Z02->Z02_PRESE1:= SE1->E1_PREFIXO
			Z02->Z02_E1FORI:= SE1->E1_FILORIG
		Else
			Z02->Z02_CLIENT:= (cTabSe2)->E1_CLIENTE
			Z02->Z02_LOJAC := (cTabSe2)->E1_LOJA
			Z02->Z02_NOMEC := (cTabSe2)->E1_NOMCLI
			Z02->Z02_FILSE1:= (cTabSe2)->E1_FILIAL
			Z02->Z02_DOCSE1:= (cTabSe2)->E1_NUM
			Z02->Z02_DTDOCR:= STOD((cTabSe2)->E1_EMISSAO)
			Z02->Z02_PLACAC:= (cTabSe2)->E1_XPLACA
			Z02->Z02_VALORC:= (cTabSe2)->E1_VALOR
			Z02->Z02_RECSE1:= (cTabSe2)->RECNOSE1
			Z02->Z02_TIPSE1:= (cTabSe2)->E1_TIPO
			Z02->Z02_PRESE1:= (cTabSe2)->E1_PREFIXO
			Z02->Z02_E1FORI:= (cTabSe2)->E1_FILORIG
		EndIf
		Z02->Z02_DSTATU:= cDStatus
		Z02->Z02_E2FORI:= (cTabSe2)->E2_FILORIG
		Z02->(MsUnlock())
		If nRecSE1 > 0
			FWRestArea(aAreaSE1)
		EndIf

		(cTabSe2)->(DbSkip())

	Enddo
	(cTabSe2)->(DbCloseArea())
	FWRestArea(aAreaZ02)

Return nLidos

//------------------------------------------------------------------
/*/{Protheus.doc} TrataErro
Trata o log de erros do ExecAuto em formato legivel para gravacao em Z02_OBSAUT
@author     R.Melo - TOTVS
@since      03/10/2024
@version    1.0
@type       Static function
/*/
//------------------------------------------------------------------
Static Function TrataErro( aErr )
	Local lHelp   := .F.
	Local lTabela := .F.
	Local cLinha  := ""
	Local aRet    := {}
	Local nI      := 0

	Default aErr:= {}

	For nI := 1 to LEN( aErr)
		cLinha  := UPPER( aErr[nI] )
		cLinha  := STRTRAN( cLinha,CHR(13), " " )
		cLinha  := STRTRAN( cLinha,CHR(10), " " )

		If SUBS( cLinha, 1, 4 ) $ 'HELP;AJUD'
			lHelp := .T.
		EndIf

		If SUBS( cLinha, 1, 6 ) == 'TABELA'
			lHelp   := .F.
			lTabela := .T.
		EndIf

		If  lHelp .or. ( lTabela .AND. '< -- INVALIDO' $  cLinha )
			aAdd( aRet,  cLinha )
		EndIf
	Next

	If Empty(aRet)
		aAdd( aRet,  "Indeterminado - " + Procname() )
	EndIf

Return aRet


//------------------------------------------------------------------
/*/{Protheus.doc} CAZ02Sch
Schedule/JOB para execucao automatica da compensacao de trocas.
Deve ser configurado no Configurador > Ambiente > Schedule.
Parametros: aParam[1]=Empresa, aParam[2]=Filial
@author     Wanderley M Silva
@since      29/04/2026
@version    1.0
@history    09/06/2026; Wanderley M Silva; Chamado 000750 - Adicionado RpcSetType(3) e PREPARE ENVIRONMENT. lIsJob capturado antes do PREPARE ENVIRONMENT e passado via array para POPUZ02 e CAZ02X, evitando falso negativo causado pela abertura da SX2 pelo ambiente.
@history    19/11/2026; Joni; Chamado 000991 - Acionamento pela tela (Executar Scheduler) usa a empresa logada e popula o Z02 de cada filial do grupo, como o agendamento faz (uma execucao por filial), e depois compensa. Antes usava a filial fixa 2010011001 do DEFAULT.
@type       User function
/*/
//------------------------------------------------------------------
User Function CAZ02Sch(aParam)

	Local cEmpresa	:= ""
	Local cFilSch	:= "" // Renomeado: cFilial e palavra reservada do Protheus
	Local lIsJob	:= .F.
	Local aFilSch	:= {}
	Local cResumo	:= ""

	// Parametros passados pelo Schedule
	DEFAULT aParam := {'01','2010011001'}

	cEmpresa := aParam[1]
	cFilSch  := aParam[2]

	// Captura lIsJob ANTES do PREPARE ENVIRONMENT (SX2 ainda nao aberta pelo ambiente)
	lIsJob := !(Select('SX2') > 0)
	
		If lIsJob
			// Prepara o ambiente da thread do JOB com empresa e filial corretas
			RpcSetType(3)
			PREPARE ENVIRONMENT EMPRESA cEmpresa FILIAL cFilSch
			//Chamado 001026: no job o FunName() e "RPC" e o FINA450 grava essa origem (FK1/FK2_ORIGEM, E5_ORIGEM).
			//Com CAZ02 a origem fica igual a da compensacao pela tela. O EvalTrigger do padrao executa
			//ExecBlock(FunName()) = U_CAZ02, que retorna sem abrir a tela (FWIsInCallStack("EVALTRIGGER")).
			SetFunName("CAZ02")
			If LockByName(LOCK_NAME, .T., .T.)
				// Passo 1: Popular/atualizar a tabela Z02 com os dados de SE1/SE2
				U_POPUZ02({cEmpresa, cFilSch, lIsJob})
				// Passo 2: Executar a compensacao automatica dos registros com status '04' (Aguardando)
				U_CAZ02X({cEmpresa, cFilSch, lIsJob})
				UnLockByName(LOCK_NAME, .T., .T.)	
			else
				ExibeHelp('CAZ02','Job ja em execucao: ' + LOCK_NAME + ' - ' + DToC(dDataBase) + ' ' + Time())
			end
		else
			//Chamado 000991: pela tela o ambiente ja esta aberto e nao vem aParam (fica o DEFAULT 2010011001).
			//O agendamento roda uma vez por filial do grupo; aqui se faz o mesmo para todas as filiais da empresa logada.
			cEmpresa := cEmpAnt
			aFilSch  := fFilGrupo(cEmpresa)
			If LockByName(LOCK_NAME, .T., .T.)
				FWMsgRun(, {|oSay| cResumo := fPopTela(oSay, cEmpresa, aFilSch, lIsJob) },'Atualização de Dados','Atualizando dados, aguarde...')
				FWMsgRun(, {|| U_CAZ02X({cEmpresa, cFilAnt, lIsJob, cResumo}) },'Compensação de Trocas','Compensando trocas, aguarde...')
				UnLockByName(LOCK_NAME, .T., .T.)
			else
				ExibeHelp('CAZ02','Job ja em execucao: ' + LOCK_NAME + ' - ' + DToC(dDataBase) + ' ' + Time())
			end
		EndIf

Return NIL

//------------------------------------------------------------------
/*/{Protheus.doc} fFilGrupo
Filiais da empresa (grupo) informada, na ordem do SIGAMAT.
@author     Joni
@since      19/11/2026
@version    1.0
@param      cEmpresa, character, Grupo de empresas (cEmpAnt)
@return     array, codigos das filiais (M0_CODFIL)
@history    19/11/2026; Joni; Chamado 000991
@type       Static function
/*/
//------------------------------------------------------------------
Static Function fFilGrupo(cEmpresa)

	Local aSM0	:= FWLoadSM0()
	Local aRet	:= {}
	Local nI	:= 0

	For nI := 1 To Len(aSM0)
		If AllTrim(aSM0[nI][1]) == AllTrim(cEmpresa) .And. AScan(aRet, aSM0[nI][2]) == 0
			AAdd(aRet, aSM0[nI][2])
		EndIf
	Next

	If Empty(aRet)
		AAdd(aRet, cFilAnt)
	EndIf

Return aRet

//------------------------------------------------------------------
/*/{Protheus.doc} fPopTela
Atualiza o Z02 filial a filial no acionamento pela tela (Executar Scheduler), como o agendamento.
@author     Joni
@since      19/11/2026
@version    1.0
@param      oSay, object, Texto do FWMsgRun
@param      cEmpresa, character, Grupo de empresas
@param      aFilSch, array, Filiais a processar
@param      lIsJob, logical, .F. (tela)
@return     character, resumo para a mensagem final
@history    19/11/2026; Joni; Chamado 000991
@type       Static function
/*/
//------------------------------------------------------------------
Static Function fPopTela(oSay, cEmpresa, aFilSch, lIsJob)

	Local nI	:= 0
	Local nLid	:= 0
	Local nTot	:= 0
	Local xRet	:= Nil

	For nI := 1 To Len(aFilSch)
		If ValType(oSay) == "O"
			oSay:SetText("Atualizando dados da filial " + AllTrim(aFilSch[nI]) + " (" + cValToChar(nI) + " de " + cValToChar(Len(aFilSch)) + "), aguarde...")
			ProcessMessages()
		EndIf
		xRet := U_POPUZ02({cEmpresa, aFilSch[nI], lIsJob})
		nLid := IIf(ValType(xRet) == "N", xRet, 0)
		nTot += nLid
	Next

Return "Filiais atualizadas: " + cValToChar(Len(aFilSch)) + " - títulos a pagar com placa analisados: " + cValToChar(nTot) + ". "

//------------------------------------------------------------------
/*/{Protheus.doc} fPreValid
Pre-valida as informacoes antes de efetuar a compensacao.
Regra: nao deve haver dois titulos com a mesma placa (E1_XPLACA / E2_XPLACA).
@author     R.Melo - TOTVS
@since      03/10/2024
@version    1.0
@history    29/04/2026; Wanderley M Silva; RTRIM no filtro de filial para Oracle. Removido (NOLOCK).
@history    13/05/2026; Wanderley M Silva; Chamado 000729 - Adicionado filtro E1_BAIXA/E2_BAIXA nas queries de validacao de placa duplicada.
@history    09/06/2026; Wanderley M Silva; Chamado 000729 - Adicionado protecao If select() no fechamento do alias VldPlacaE2, evitando erro em runtime quando dbSeek nao encontra registros. Titulos ja baixados nao devem ser contabilizados na verificacao, evitando falso positivo que bloqueava a compensacao dos titulos MAN em aberto.
@type       Static function
/*/
//------------------------------------------------------------------
Static Function fPreValid(_FilSE1, _FilSE2, cMsgRet)

	Local VldPlacaE1 := GetNextAlias()
	Local VldPlacaE2 := GetNextAlias()
	Local lRet       := .T.
	local cDir 		:= SuperGetMv("FS_C012281",.F.,"\system\log\")
	local cArquivo 	:= cDir + dtos(date()) + "Log_CockPitUsadoTroca.txt"

	GrvArqTxt(cArquivo, "fPreValid")
	GrvArqTxt(cArquivo, cValToChar(_FilSE1))
	GrvArqTxt(cArquivo, cValToChar(_FilSE2))

	dbSelectArea("SE1")
	SE1->(DBSetOrder(1))
	If dbSeek(_FilSE1)

		BeginSql Alias VldPlacaE1

			SELECT COUNT(*) as QTD
			FROM %Table:SE1% SE1
			WHERE E1_FILIAL = %Exp:SE1->E1_FILIAL%
			  AND E1_XPLACA = %Exp:SE1->E1_XPLACA%
			  AND E1_BAIXA  = ' '
			  AND SE1.%NotDel%

		EndSql

		If (VldPlacaE1)->(QTD) > 1

			lRet := .F.

			cMsgRet += "A placa "+Alltrim(SE1->E1_XPLACA)+" foi encontrada cadastrada em mais de um titulo a receber, verifique."+ CRLF

		Endif
	Endif

	dbSelectArea("SE2")
	SE2->(DBSetOrder(1))
	If dbSeek(_FilSE2)

		BeginSql Alias VldPlacaE2

			SELECT COUNT(*) as QTD
			FROM %Table:SE2% SE2
			WHERE E2_FILIAL = %Exp:SE2->E2_FILIAL%
			  AND E2_XPLACA = %Exp:SE2->E2_XPLACA%
			  AND E2_BAIXA  = ' '
			  AND SE2.%NotDel%

		EndSql

		If (VldPlacaE2)->(QTD) > 1

			lRet := .F.

			cMsgRet += "A placa "+Alltrim(SE2->E2_XPLACA)+" foi encontrada cadastrada em mais de um titulo a pagar, verifique."+ CRLF

		Endif

	Endif

	If select(VldPlacaE1) <> 0
		(VldPlacaE1)->(DbCloseArea())
	EndIf
	If select(VldPlacaE2) <> 0
		(VldPlacaE2)->(DbCloseArea())
	EndIf

Return lRet
//------------------------------------------------------------------
/*/{Protheus.doc} fCargaDup
Carrega as placas com mais de um titulo em aberto no SE1 (cliente) e no SE2 (fornecedor).
Retorna array { aDupCli, aDupFor } para classificar o status sem consultar no loop.
@author     Pedro Oliveira
@since      21/08/2026
@version    1.0
@return     array, [1]=placas duplicadas no SE1, [2]=placas duplicadas no SE2
@type       Static function
/*/
//------------------------------------------------------------------
Static Function fCargaDup()

	Local aDupCli := {}
	Local aDupFor := {}
	Local cAlias  := ""
	Local cFilSE1 := FwXFilial("SE1")
	Local cFilSE2 := FwXFilial("SE2")

	cAlias := GetNextAlias()

	BeginSql Alias cAlias

		SELECT E1_XPLACA AS PLACA
		FROM %Table:SE1% SE1
		WHERE RTRIM(E1_FILIAL) = RTRIM(%Exp:cFilSE1%)
		  AND E1_XPLACA <> ' '
		  AND E1_BAIXA  = ' '
		  AND SE1.%NotDel%
		GROUP BY E1_XPLACA
		HAVING COUNT(*) > 1

	EndSql

	While (cAlias)->(!Eof())
		AAdd(aDupCli, AllTrim((cAlias)->PLACA))
		(cAlias)->(DbSkip())
	EndDo
	(cAlias)->(DbCloseArea())

	cAlias := GetNextAlias()

	BeginSql Alias cAlias

		SELECT E2_XPLACA AS PLACA
		FROM %Table:SE2% SE2
		WHERE RTRIM(E2_FILIAL) = RTRIM(%Exp:cFilSE2%)
		  AND E2_XPLACA <> ' '
		  AND E2_BAIXA  = ' '
		  AND SE2.%NotDel%
		GROUP BY E2_XPLACA
		HAVING COUNT(*) > 1

	EndSql

	While (cAlias)->(!Eof())
		AAdd(aDupFor, AllTrim((cAlias)->PLACA))
		(cAlias)->(DbSkip())
	EndDo
	(cAlias)->(DbCloseArea())

Return { aDupCli, aDupFor }

//------------------------------------------------------------------
/*/{Protheus.doc} lPlacaDup
Verifica se a placa informada esta na lista de placas duplicadas (cliente ou fornecedor).
@author     Pedro Oliveira
@since      21/08/2026
@version    1.0
@param      aDupPlaca, array, Lista de placas duplicadas (SE1 ou SE2)
@param      cPlaca, character, Placa a validar
@return     logical, .T. se a placa possui mais de um titulo em aberto
@type       Static function
/*/
//------------------------------------------------------------------
Static Function lPlacaDup(aDupPlaca, cPlaca)

	Local lRet := .F.

	Default aDupPlaca := {}
	Default cPlaca    := ""

	If !Empty(cPlaca)
		lRet := AScan(aDupPlaca, AllTrim(cPlaca)) > 0
	EndIf

Return lRet

//------------------------------------------------------------------
/*/{Protheus.doc} fBuscaSE1
Busca titulo a receber em aberto do mesmo CNPJ do fornecedor, com placa diferente da do SE2.
Usado quando o JOIN por placa nao encontra SE1, para distinguir Placa incorreta de Lcto somente fornec.
@author     Pedro Oliveira
@since      21/08/2026
@version    1.0
@param      cFilSE2, character, Filial do titulo a pagar
@param      cFornece, character, Codigo do fornecedor (SE2)
@param      cLoja, character, Loja do fornecedor (SE2)
@param      cPlacaE2, character, Placa do titulo a pagar
@param      nValorE2, numeric, Valor do titulo a pagar (desempate)
@return     numeric, Recno do SE1 encontrado ou 0
@type       Static function
/*/
//------------------------------------------------------------------
Static Function fBuscaSE1(cFilSE2, cFornece, cLoja, cPlacaE2, nValorE2)

	Local nRecSE1 := 0
	Local cAlias  := ""
	Local cFilSA1 := FwXFilial("SA1")
	local cCgcSA2 := ""
	Default cFilSE2  := ""
	Default cFornece := ""
	Default cLoja    := ""
	Default cPlacaE2 := ""
	Default nValorE2 := 0

	cCgcSA2 := Posicione("SA2",1,xfilial("SA2")+cFornece+cLoja,"A2_CGC")

	cAlias := GetNextAlias()

	BeginSql Alias cAlias
		SELECT SE1.R_E_C_N_O_ AS RECNOSE1
		FROM %Table:SA1% SA1
		INNER JOIN %Table:SE1% SE1
			ON SE1.E1_CLIENTE = SA1.A1_COD
			AND SE1.E1_LOJA    = SA1.A1_LOJA
			AND SE1.E1_FILIAL = %Exp:cFilSE2%
			AND SE1.E1_BAIXA   = ' '
			AND SE1.E1_XPLACA  <> ' '
			AND SE1.E1_XPLACA <> %Exp:cPlacaE2%
			AND SE1.E1_VALOR = %Exp:nValorE2%
			AND SE1.%NotDel%
		WHERE SA1.A1_CGC = %Exp:cCgcSA2%
		  AND SA1.A1_FILIAL = %Exp:cFilSA1%
		  AND SA1.%NotDel%
	EndSql

	If (cAlias)->(!Eof()) .And. (cAlias)->RECNOSE1 > 0
		nRecSE1 := (cAlias)->RECNOSE1
	EndIf

	(cAlias)->(DbCloseArea())

Return nRecSE1

//------------------------------------------------------------------
/*/{Protheus.doc} z02Found
Verifica se o registro Z02 ja existe para o registro SE2 e SE1
@author     Pedro Oliveira
@since      10/08/2026
@version    1.0
@type       Static function
/*/
//------------------------------------------------------------------
Static Function z02Found(nRecSE2, nRecSE1)

	local cTabZ02 := GetNextAlias()
	local nRecnoZ02 := 0

	BeginSql Alias cTabZ02

	SELECT DISTINCT R_E_C_N_O_ as RECNOZ02 
	FROM %Table:Z02% Z02
	WHERE Z02_RECSE2 = %Exp:nRecSE2%
	AND Z02_RECSE1 IN ( %Exp:nRecSE1% , 0)
	AND Z02_FILIAL = %Exp:FWxFilial("Z02")%
	AND Z02.%NotDel%

	EndSql

	If (cTabZ02)->RECNOZ02 > 0
		nRecnoZ02 := (cTabZ02)->RECNOZ02
	EndIf

	(cTabZ02)->(DbCloseArea())

return nRecnoZ02
Static Function GrvArqTxt(cArquivo,cLinha)

	local nHandle2 := 0
	If ! File(cArquivo)
		If (nHandle2 := MSFCreate(cArquivo,0)) == -1
			ExibeHelp('CAZ02','Erro ao criar arquivo '+cArquivo)
			Return
		EndIf
	Else
		If (nHandle2 := FOpen(cArquivo,2)) == -1
			ExibeHelp('CAZ02','Erro ao abrir arquivo '+cArquivo)
			Return
		EndIf
	EndIf
	FSeek(nHandle2,0,2)
	FWrite(nHandle2,cLinha+CRLF)
	FClose(nHandle2)

Return
//------------------------------------------------------------------
/*/{Protheus.doc} CAZ02Act
Atualiza a tela ou os filtros do Browse
@author     Pedro Oliveira
@since      10/08/2026
@version    1.0
@type       User function
/*/
//------------------------------------------------------------------
User Function CAZ02Act(nOpcao)

	Local oBrowse := FWmBrwActive()
	If nOpcao == 1
		oBrowse:Refresh()
	Else
		fCAZ02Refresh(oBrowse)
	EndIf
return
