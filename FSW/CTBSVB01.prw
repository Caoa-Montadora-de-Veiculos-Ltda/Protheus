#Include "Protheus.ch"
#Include "FWMVCDef.ch"

#Define ORI_SF1    1
#Define ORI_SF2    2
#Define ORI_SE1    3
#Define ORI_SE2    4
#Define ORI_SE5    5

#Define SIT_LIVRE  "1"
#Define SIT_ORFA   "2"
#Define SIT_CT2    "3"
#Define SIT_FECHA  "4"

#Define RET_LIMPO  1
#Define RET_IGNOR  2
#Define RET_ERRO   3

#Define CAOA_LFLAG  "FS_LCTBSV1"
#Define PAR_GRUPO  "FS_CCTBSV1"
#Define LOG_PFX    "[CTBSVB01] "
#Define TAM_MARCA  2
#Define TAM_RECNO  17
#Define QTD_LOTEIN 500

Static oBrwSvb
Static oTmpSvb
Static cTmpSvb := ""
Static nOriSvb := 0
Static aFltSvb
Static dIniSvb
Static dFimSvb
Static dLimSvb
Static lPendSvb := .T.

/*/{Protheus.doc} CTBSVB01
Limpeza pontual do flag de contabilizacao de documentos de Compras,
Faturamento e Financeiro para posterior reprocessamento contabil.
@type function
@version 1212510
@author Saulo Colpa
@since 28/10/2026
@return Nil
/*/
User Function CTBSVB01()

	Local aArea   := GetArea()
	Local aParOri := {}
	Local aRetOri := {}
	Local aParFlt := {}
	Local aRetFlt := {}
	Local nReg    := 0
	Local lSai    := .F.

	Private cCadastro := "Limpeza de Flag de Contabilizacao"

	SvbLog("Inicio - empresa " + cEmpAnt + " filial " + cFilAnt + " modulo " + cModulo)

	If !SvbAces()
		RestArea(aArea)
		Return Nil
	EndIf

	While !lSai

		aParOri := {}
		aRetOri := {}
		aAdd(aParOri, {2, "Origem da contabilizacao", Max(nOriSvb, 1), SvbOris(), 120, ".T.", .T.})

		If !ParamBox(aParOri, cCadastro, @aRetOri, , , .T.)
			lSai := .T.
			Loop
		EndIf

		nOriSvb := SvbOSel(aRetOri[1])
		If nOriSvb == 0
			Loop
		EndIf

		aParFlt := SvbParam(nOriSvb)
		aRetFlt := {}

		If !ParamBox(aParFlt, cCadastro + " - " + SvbDOri(nOriSvb), @aRetFlt, , , .T., , , , "CTBSVB01" + SvbAlias(nOriSvb), .T., .T.)
			Loop
		EndIf

		If !SvbVFlt(aRetFlt)
			Loop
		EndIf

		nReg := 0
		FWMsgRun(, {|oSay| nReg := SvbCarga(.T., oSay)}, cCadastro, "Consultando documentos com flag de contabilizacao...")

		If nReg == 0
			Help(,, "CTBSVB01VAZ",, "A pesquisa nao retornou documentos com flag de contabilizacao no periodo e filtros informados.", 1, 0,,,,,, ;
				{"Revise o periodo, os filtros e a opcao Exibir. Somente documentos marcados como contabilizados na origem sao apresentados."})
			SvbEnce()
			Loop
		EndIf

		SvbBrw()
		SvbEnce()

	EndDo

	RestArea(aArea)

Return Nil

/*/{Protheus.doc} CTBSVB02
Limpa o flag de contabilizacao dos documentos marcados no browse.
@type function
@version 1212510
@author Saulo Colpa
@since 28/10/2026
@return Nil
/*/
User Function CTBSVB02()

	Local aRes  := {0, 0, 0}
	Local nMarc := SvbQMrc()
	Local cMsg  := ""

	If nMarc == 0
		Help(,, "CTBSVB01MRC",, "Nenhum documento marcado para limpeza.", 1, 0,,,,,, ;
			{"Marque os documentos liberados (verde ou amarelo) e acione novamente a opcao."})
		Return Nil
	EndIf

	cMsg := "Confirma a limpeza do flag de contabilizacao de " + cValToChar(nMarc) + " documento(s)?" + CRLF + CRLF
	cMsg += "Os documentos voltarao a ser considerados pela contabilizacao off-line. "
	cMsg += "Documentos com rastreio sem lancamento na CT2 terao as linhas de rastreio (CV3/CTK) excluidas."

	If !MsgYesNo(cMsg, cCadastro)
		Return Nil
	EndIf

	SvbLog("Inicio da limpeza - " + cValToChar(nMarc) + " documento(s) marcado(s) em " + SvbAlias(nOriSvb))

	FWMsgRun(, {|oSay| aRes := SvbProc(oSay, nMarc)}, cCadastro, "Limpando flag de contabilizacao...")

	SvbLog("Fim da limpeza - limpos " + cValToChar(aRes[1]) + " | ignorados " + cValToChar(aRes[2]) + " | nao processados " + cValToChar(aRes[3]))

	FWMsgRun(, {|oSay| SvbCarga(.F., oSay)}, cCadastro, "Atualizando a consulta...")
	oBrwSvb:Refresh(.T.)

	cMsg := "Documentos limpos: " + cValToChar(aRes[1]) + CRLF
	cMsg += "Ignorados (situacao alterada apos a consulta): " + cValToChar(aRes[2]) + CRLF
	cMsg += "Nao processados (registro em uso ou falha na gravacao): " + cValToChar(aRes[3]) + CRLF + CRLF
	cMsg += "Detalhes no console do servidor (" + AllTrim(LOG_PFX) + ")."

	MsgInfo(cMsg, cCadastro)

Return Nil

/*/{Protheus.doc} CTBSVB03
Reexecuta a consulta e atualiza o browse.
@type function
@version 1212510
@author Saulo Colpa
@since 28/10/2026
@return Nil
/*/
User Function CTBSVB03()

	FWMsgRun(, {|oSay| SvbCarga(.F., oSay)}, cCadastro, "Atualizando a consulta...")
	oBrwSvb:Refresh(.T.)

Return Nil

/*/{Protheus.doc} CTBSVB04
Entrada pelo Programa Inicial do SmartClient (-P=U_CTBSVB04): prepara o
ambiente com login, empresa e filial e executa a rotina sem entrada no menu.
@type function
@version 1212510
@author Saulo Colpa
@since 28/10/2026
@return Nil
/*/
User Function CTBSVB04()

	Local oApp := MsApp():New("SIGACTB")

	ConOut(LOG_PFX + "CTBSVB04 - inicio pelo Programa Inicial")

	oApp:cModDesc    := "Contabilidade Gerencial"
	oApp:cInternet   := Nil
	oApp:lMessageBar := .T.
	oApp:lMdi        := .T.
	oApp:cStartProg  := "U_CTBSVB01"
	oApp:CreateEnv()
	oApp:Activate()

	ConOut(LOG_PFX + "CTBSVB04 - retorno do Activate")

Return Nil

/*/{Protheus.doc} MenuDef
Opcoes do browse de limpeza.
@type function
@version 1212510
@author Saulo Colpa
@since 28/10/2026
@return Array, aRotina
/*/
Static Function MenuDef()

	Local aRotina := {}

	ADD OPTION aRotina TITLE "Limpar Flags" ACTION "U_CTBSVB02" OPERATION 4 ACCESS 0
	ADD OPTION aRotina TITLE "Atualizar"    ACTION "U_CTBSVB03" OPERATION 2 ACCESS 0

Return aRotina

/*/{Protheus.doc} SvbAces
Valida ativacao da rotina e grupo do usuario.
@type function
@version 1212510
@author Saulo Colpa
@since 28/10/2026
@return Logical, .T. se o usuario pode executar
/*/
Static Function SvbAces()

	Local lRet    := .T.
	Local cGrupos := AllTrim(SuperGetMV(PAR_GRUPO, .F., ""))
	Local aGrpUsr := {}
	Local nX      := 0

	SvbLog("Acesso - " + CAOA_LFLAG + " = " + IIf(SuperGetMV(CAOA_LFLAG, .F., .F.), ".T.", ".F.") + ;
		" | " + PAR_GRUPO + " = '" + cGrupos + "'")

	If !SuperGetMV(CAOA_LFLAG, .F., .F.)
		Help(,, "CTBSVB01OFF",, "A rotina de limpeza de flag de contabilizacao esta desativada.", 1, 0,,,,,, ;
			{"Solicite a ativacao do parametro " + CAOA_LFLAG + " a equipe do projeto."})
		lRet := .F.
	ElseIf !Empty(cGrupos)
		aGrpUsr := AllGroups()
		lRet    := .F.
		For nX := 1 To Len(aGrpUsr)
			If AllTrim(aGrpUsr[nX]) $ cGrupos
				lRet := .T.
				Exit
			EndIf
		Next nX
		If !lRet
			Help(,, "CTBSVB01GRP",, "Usuario sem permissao para executar a limpeza de flag de contabilizacao.", 1, 0,,,,,, ;
				{"O acesso e restrito aos grupos relacionados no parametro " + PAR_GRUPO + "."})
		EndIf
	EndIf

Return lRet

/*/{Protheus.doc} SvbOris
Lista de origens disponiveis para o combo.
@type function
@version 1212510
@author Saulo Colpa
@since 28/10/2026
@return Array, descricoes das origens
/*/
Static Function SvbOris()

	Local aLst := {}

	aAdd(aLst, "Documento de Entrada (SF1)")
	aAdd(aLst, "Documento de Saida (SF2)")
	aAdd(aLst, "Contas a Receber (SE1)")
	aAdd(aLst, "Contas a Pagar (SE2)")
	aAdd(aLst, "Movimentacao Bancaria (SE5)")

Return aLst

/*/{Protheus.doc} SvbOSel
Converte o retorno do combo do ParamBox (posicao ou texto) na origem.
@type function
@version 1212510
@author Saulo Colpa
@since 28/10/2026
@param xRet, Variant, retorno do ParamBox (numerico ou caractere)
@return Numeric, origem (0 se nao identificada)
/*/
Static Function SvbOSel(xRet)

	Local nOri := 0
	Local aLst := SvbOris()
	Local cRet := ""

	If ValType(xRet) == "N"
		nOri := xRet
	ElseIf ValType(xRet) == "C"
		cRet := AllTrim(xRet)
		nOri := aScan(aLst, {|x| AllTrim(x) == cRet})
		If nOri == 0
			nOri := Val(cRet)
		EndIf
	EndIf

	If nOri < 1 .Or. nOri > Len(aLst)
		nOri := 0
	EndIf

Return nOri

/*/{Protheus.doc} SvbDOri
Descricao de uma origem.
@type function
@version 1212510
@author Saulo Colpa
@since 28/10/2026
@param nOri, Numeric, origem
@return Character, descricao
/*/
Static Function SvbDOri(nOri)

	Local aLst := SvbOris()

Return aLst[nOri]

/*/{Protheus.doc} SvbAlias
Alias da tabela de origem.
@type function
@version 1212510
@author Saulo Colpa
@since 28/10/2026
@param nOri, Numeric, origem
@return Character, alias
/*/
Static Function SvbAlias(nOri)

	Local aAli := {"SF1", "SF2", "SE1", "SE2", "SE5"}

Return aAli[nOri]

/*/{Protheus.doc} SvbFlag
Campo que sinaliza a contabilizacao na origem.
@type function
@version 1212510
@author Saulo Colpa
@since 28/10/2026
@param nOri, Numeric, origem
@return Character, nome do campo
/*/
Static Function SvbFlag(nOri)

	Local aFlg := {"F1_DTLANC", "F2_DTLANC", "E1_LA", "E2_LA", "E5_LA"}

Return aFlg[nOri]

/*/{Protheus.doc} SvbCpoDt
Campo de data usado no filtro de periodo e na validacao de periodo fechado.
@type function
@version 1212510
@author Saulo Colpa
@since 28/10/2026
@param nOri, Numeric, origem
@return Character, nome do campo
/*/
Static Function SvbCpoDt(nOri)

	Local aDt := {"F1_DTDIGIT", "F2_EMISSAO", "E1_EMIS1", "E2_EMIS1", "E5_DATA"}

Return aDt[nOri]

/*/{Protheus.doc} SvbCFlt
Campos de filtro (chave) da origem. O primeiro e sempre a filial.
@type function
@version 1212510
@author Saulo Colpa
@since 28/10/2026
@param nOri, Numeric, origem
@return Array, campos
/*/
Static Function SvbCFlt(nOri)

	Local aCpo := {}

	Do Case
		Case nOri == ORI_SF1
			aCpo := {"F1_FILIAL", "F1_DOC", "F1_SERIE", "F1_FORNECE", "F1_LOJA"}
		Case nOri == ORI_SF2
			aCpo := {"F2_FILIAL", "F2_DOC", "F2_SERIE", "F2_CLIENTE", "F2_LOJA"}
		Case nOri == ORI_SE1
			aCpo := {"E1_FILIAL", "E1_PREFIXO", "E1_NUM", "E1_PARCELA", "E1_TIPO", "E1_CLIENTE", "E1_LOJA"}
		Case nOri == ORI_SE2
			aCpo := {"E2_FILIAL", "E2_PREFIXO", "E2_NUM", "E2_PARCELA", "E2_TIPO", "E2_FORNECE", "E2_LOJA"}
		Case nOri == ORI_SE5
			aCpo := {"E5_FILIAL", "E5_BANCO", "E5_AGENCIA", "E5_CONTA", "E5_NUMERO", "E5_PREFIXO", "E5_CLIFOR", "E5_LOJA"}
	EndCase

Return aCpo

/*/{Protheus.doc} SvbCBrw
Campos apresentados no browse.
@type function
@version 1212510
@author Saulo Colpa
@since 28/10/2026
@param nOri, Numeric, origem
@return Array, campos
/*/
Static Function SvbCBrw(nOri)

	Local aCpo := {}

	Do Case
		Case nOri == ORI_SF1
			aCpo := {"F1_FILIAL", "F1_DOC", "F1_SERIE", "F1_FORNECE", "F1_LOJA", "F1_EMISSAO", "F1_DTDIGIT", "F1_VALBRUT", "F1_DTLANC"}
		Case nOri == ORI_SF2
			aCpo := {"F2_FILIAL", "F2_DOC", "F2_SERIE", "F2_CLIENTE", "F2_LOJA", "F2_EMISSAO", "F2_VALBRUT", "F2_DTLANC"}
		Case nOri == ORI_SE1
			aCpo := {"E1_FILIAL", "E1_PREFIXO", "E1_NUM", "E1_PARCELA", "E1_TIPO", "E1_CLIENTE", "E1_LOJA", "E1_EMISSAO", "E1_EMIS1", "E1_VENCREA", "E1_VALOR", "E1_SALDO"}
		Case nOri == ORI_SE2
			aCpo := {"E2_FILIAL", "E2_PREFIXO", "E2_NUM", "E2_PARCELA", "E2_TIPO", "E2_FORNECE", "E2_LOJA", "E2_EMISSAO", "E2_EMIS1", "E2_VENCREA", "E2_VALOR", "E2_SALDO"}
		Case nOri == ORI_SE5
			aCpo := {"E5_FILIAL", "E5_DATA", "E5_BANCO", "E5_AGENCIA", "E5_CONTA", "E5_NUMERO", "E5_PREFIXO", "E5_PARCELA", "E5_TIPO", "E5_CLIFOR", "E5_LOJA", "E5_RECPAG", "E5_TIPODOC", "E5_VALOR", "E5_DTDIGIT"}
	EndCase

Return aCpo

/*/{Protheus.doc} SvbDet
Tabela de detalhe da origem (itens ou rateio) e amarracao com o cabecalho.
Cada par e {campo do detalhe, campo do cabecalho}; cabecalho entre aspas
simples e valor fixo.
@type function
@version 1212510
@author Saulo Colpa
@since 28/10/2026
@param nOri, Numeric, origem
@return Array, {alias do detalhe, pares de amarracao}; alias vazio = sem detalhe
/*/
Static Function SvbDet(nOri)

	Local aDet := {"", {}}

	Do Case
		Case nOri == ORI_SF1
			aDet := {"SD1", {{"D1_FILIAL", "F1_FILIAL"}, {"D1_DOC", "F1_DOC"}, {"D1_SERIE", "F1_SERIE"}, ;
			                 {"D1_FORNECE", "F1_FORNECE"}, {"D1_LOJA", "F1_LOJA"}}}
		Case nOri == ORI_SF2
			aDet := {"SD2", {{"D2_FILIAL", "F2_FILIAL"}, {"D2_DOC", "F2_DOC"}, {"D2_SERIE", "F2_SERIE"}, ;
			                 {"D2_CLIENTE", "F2_CLIENTE"}, {"D2_LOJA", "F2_LOJA"}}}
		Case nOri == ORI_SE1
			aDet := {"SEV", {{"EV_FILIAL", "E1_FILIAL"}, {"EV_PREFIXO", "E1_PREFIXO"}, {"EV_NUM", "E1_NUM"}, ;
			                 {"EV_PARCELA", "E1_PARCELA"}, {"EV_TIPO", "E1_TIPO"}, {"EV_CLIFOR", "E1_CLIENTE"}, ;
			                 {"EV_LOJA", "E1_LOJA"}, {"EV_RECPAG", "'R'"}}}
		Case nOri == ORI_SE2
			aDet := {"SEV", {{"EV_FILIAL", "E2_FILIAL"}, {"EV_PREFIXO", "E2_PREFIXO"}, {"EV_NUM", "E2_NUM"}, ;
			                 {"EV_PARCELA", "E2_PARCELA"}, {"EV_TIPO", "E2_TIPO"}, {"EV_CLIFOR", "E2_FORNECE"}, ;
			                 {"EV_LOJA", "E2_LOJA"}, {"EV_RECPAG", "'P'"}}}
	EndCase

Return aDet

/*/{Protheus.doc} SvbDetJn
Condicao SQL de amarracao detalhe x cabecalho.
@type function
@version 1212510
@author Saulo Colpa
@since 28/10/2026
@param aDet, Array, retorno de SvbDet
@param lLit, Logical, .T. usa o conteudo do registro posicionado; .F. correlaciona com o alias T
@param cAlias, Character, alias do cabecalho posicionado (quando lLit)
@return Character, condicao SQL com o alias D para o detalhe
/*/
Static Function SvbDetJn(aDet, lLit, cAlias)

	Local cJoin := ""
	Local cDet  := ""
	Local cHdr  := ""
	Local cVal  := ""
	Local nX    := 0

	For nX := 1 To Len(aDet[2])
		cDet := aDet[2, nX, 1]
		cHdr := aDet[2, nX, 2]
		If Left(cHdr, 1) == "'"
			cVal := cHdr
		ElseIf lLit
			If "_FILIAL" $ cDet
				cVal := "'" + xFilial(aDet[1], (cAlias)->&(cHdr)) + "'"
			Else
				cVal := "'" + (cAlias)->&(cHdr) + "'"
			EndIf
		Else
			cVal := "T." + cHdr
		EndIf
		cJoin += IIf(nX > 1, " AND ", "") + "D." + cDet + " = " + cVal
	Next nX

Return cJoin

/*/{Protheus.doc} SvbSFlg
Condicao SQL portavel (Oracle/SQL Server) de flag de contabilizacao marcado.
@type function
@version 1212510
@author Saulo Colpa
@since 28/10/2026
@param nOri, Numeric, origem
@return Character, condicao SQL
/*/
Static Function SvbSFlg(nOri)

	Local cFlag := SvbFlag(nOri)
	Local cCond := ""

	If nOri == ORI_SF1 .Or. nOri == ORI_SF2
		cCond := "(T." + cFlag + " <> ' ' AND RTRIM(T." + cFlag + ") IS NOT NULL) "
	Else
		cCond := "T." + cFlag + " = 'S' "
	EndIf

Return cCond

/*/{Protheus.doc} SvbSqlCh
Expressao SQL que converte um recno numerico em caractere no formato gravado
nos campos de rastreio (17 posicoes), conforme o banco.
@type function
@version 1212510
@author Saulo Colpa
@since 28/10/2026
@param cExpr, Character, expressao numerica
@return Character, expressao caractere
/*/
Static Function SvbSqlCh(cExpr)

	If "ORACLE" $ Upper(TcGetDb())
		Return "RPAD(TO_CHAR(" + cExpr + "), " + cValToChar(TAM_RECNO) + ")"
	EndIf

Return "CAST(" + cExpr + " AS VARCHAR(" + cValToChar(TAM_RECNO) + "))"

/*/{Protheus.doc} SvbSqlNu
Expressao SQL que converte um recno gravado em caractere para numero,
conforme o banco. Conteudo em branco resulta em nulo.
@type function
@version 1212510
@author Saulo Colpa
@since 28/10/2026
@param cExpr, Character, expressao caractere
@return Character, expressao numerica
/*/
Static Function SvbSqlNu(cExpr)

	If "ORACLE" $ Upper(TcGetDb())
		Return "TO_NUMBER(RTRIM(" + cExpr + "))"
	EndIf

Return "CAST(NULLIF(RTRIM(" + cExpr + "), '') AS BIGINT)"

/*/{Protheus.doc} SvbSqlCv
Subconsulta escalar que conta as linhas de rastreio (CV3) de uma origem,
opcionalmente so as que apontam para lancamento vivo na CT2.
@type function
@version 1212510
@author Saulo Colpa
@since 28/10/2026
@param cTab, Character, alias de origem gravado em CV3_TABORI
@param cRecExp, Character, expressao caractere do recno de origem (ex.: RPAD(TO_CHAR(T.R_E_C_N_O_),17))
@param lCt2, Logical, .T. exige CT2 viva
@param cDetFrm, Character, tabela de detalhe com alias D e sua condicao WHERE (vazio = cabecalho)
@return Character, subconsulta entre parenteses
/*/
Static Function SvbSqlCv(cTab, cRecExp, lCt2, cDetFrm)

	Local cSql := ""

	Default cDetFrm := ""

	cSql := "(SELECT COUNT(*) FROM "
	If Empty(cDetFrm)
		cSql += RetSqlName("CV3") + " V "
		cSql += "WHERE V.CV3_TABORI = '" + cTab + "' AND V.D_E_L_E_T_ = ' ' "
		cSql +=   "AND V.CV3_RECORI = " + cRecExp + " "
	Else
		cSql += cDetFrm + " "
		cSql += "INNER JOIN " + RetSqlName("CV3") + " V "
		cSql +=    "ON V.CV3_TABORI = '" + cTab + "' AND V.D_E_L_E_T_ = ' ' "
		cSql +=   "AND V.CV3_RECORI = " + cRecExp + " "
		cSql += "WHERE D.D_E_L_E_T_ = ' ' "
	EndIf
	If lCt2
		cSql += "AND EXISTS (SELECT 1 FROM " + RetSqlName("CT2") + " L "
		cSql +=              "WHERE L.R_E_C_N_O_ = " + SvbSqlNu("V.CV3_RECDES") + " AND L.D_E_L_E_T_ = ' ') "
	EndIf
	cSql += ")"

Return cSql

/*/{Protheus.doc} SvbSqlDt
Subconsulta escalar do detalhe: itens ou rateio do documento (alias D,
amarrados ao cabecalho T) unidos por join a CV3.
@type function
@version 1212510
@author Saulo Colpa
@since 28/10/2026
@param aDet, Array, retorno de SvbDet
@param cRecExp, Character, expressao caractere do recno do detalhe
@param lCt2, Logical, .T. exige CT2 viva
@return Character, subconsulta entre parenteses
/*/
Static Function SvbSqlDt(aDet, cRecExp, lCt2)

	Local cSql := SvbSqlCv(aDet[1], cRecExp, lCt2, RetSqlName(aDet[1]) + " D")

	cSql := Left(cSql, Len(cSql) - 1) + "AND " + SvbDetJn(aDet, .F., "") + ")"

Return cSql

/*/{Protheus.doc} SvbParam
Monta os parametros de filtro da origem a partir do dicionario.
@type function
@version 1212510
@author Saulo Colpa
@since 28/10/2026
@param nOri, Numeric, origem
@return Array, parametros do ParamBox
/*/
Static Function SvbParam(nOri)

	Local aParam := {}
	Local aCpo   := SvbCFlt(nOri)
	Local cCpoDt := SvbCpoDt(nOri)
	Local cTitDt := AllTrim(GetSx3Cache(cCpoDt, "X3_TITULO"))
	Local cCpo   := ""
	Local cTit   := ""
	Local cPict  := ""
	Local cF3    := ""
	Local nTam   := 0
	Local nX     := 0

	For nX := 1 To Len(aCpo)
		cCpo  := aCpo[nX]
		nTam  := GetSx3Cache(cCpo, "X3_TAMANHO")
		cTit  := AllTrim(GetSx3Cache(cCpo, "X3_TITULO"))
		cPict := AllTrim(GetSx3Cache(cCpo, "X3_PICTURE"))
		cF3   := AllTrim(GetSx3Cache(cCpo, "X3_F3"))
		aAdd(aParam, {1, cTit, Space(nTam), IIf(Empty(cPict), "@!", cPict), ".T.", cF3, ".T.", Max(nTam * 5, 40), .F.})
	Next nX

	aAdd(aParam, {1, cTitDt + " de" , CToD(""), "", ".T.", "", ".T.", 50, .T.})
	aAdd(aParam, {1, cTitDt + " ate", CToD(""), "", ".T.", "", ".T.", 50, .T.})
	aAdd(aParam, {2, "Exibir", 1, SvbExiLs(), 120, ".T.", .T.})

Return aParam

/*/{Protheus.doc} SvbExiLs
Opcoes de exibicao do browse.
@type function
@version 1212510
@author Saulo Colpa
@since 28/10/2026
@return Array, descricoes
/*/
Static Function SvbExiLs()

	Local aLst := {}

	aAdd(aLst, "Somente pendentes (sem lancamento)")
	aAdd(aLst, "Todos com flag de contabilizacao")

Return aLst

/*/{Protheus.doc} SvbVFlt
Consiste o periodo e guarda os filtros informados.
@type function
@version 1212510
@author Saulo Colpa
@since 28/10/2026
@param aRet, Array, retorno do ParamBox
@return Logical, .T. se os filtros sao validos
/*/
Static Function SvbVFlt(aRet)

	Local lRet  := .T.
	Local aCpo  := SvbCFlt(nOriSvb)
	Local xExib := Nil
	Local nX    := 0

	aFltSvb := {}
	For nX := 1 To Len(aCpo)
		If !Empty(aRet[nX])
			aAdd(aFltSvb, {aCpo[nX], aRet[nX]})
		EndIf
	Next nX

	dIniSvb := aRet[Len(aCpo) + 1]
	dFimSvb := aRet[Len(aCpo) + 2]

	xExib := aRet[Len(aCpo) + 3]
	If ValType(xExib) == "N"
		lPendSvb := (xExib == 1)
	Else
		lPendSvb := (aScan(SvbExiLs(), {|x| AllTrim(x) == AllTrim(xExib)}) != 2)
	EndIf

	If Empty(dIniSvb) .Or. Empty(dFimSvb) .Or. dFimSvb < dIniSvb
		Help(,, "CTBSVB01DAT",, "Periodo invalido.", 1, 0,,,,,, ;
			{"Informe a data inicial e a data final, com a final maior ou igual a inicial."})
		lRet := .F.
	EndIf

Return lRet

/*/{Protheus.doc} SvbDtLim
Data limite de periodo fechado (maior entre MV_ULMES e MV_DATAFIN).
@type function
@version 1212510
@author Saulo Colpa
@since 28/10/2026
@return Date, data limite
/*/
Static Function SvbDtLim()

	Local dUlmes := SuperGetMV("MV_ULMES"  , .F., CToD(""))
	Local dDtFin := SuperGetMV("MV_DATAFIN", .F., CToD(""))

Return IIf(dDtFin > dUlmes, dDtFin, dUlmes)

/*/{Protheus.doc} SvbQuery
Monta a consulta dos documentos com flag e a contagem de rastreio (CV3) e de
lancamentos vivos (CT2) do cabecalho e do detalhe.
@type function
@version 1212510
@author Saulo Colpa
@since 28/10/2026
@param aCpoBrw, Array, campos do browse
@return Character, consulta SQL
/*/
Static Function SvbQuery(aCpoBrw)

	Local cAlias  := SvbAlias(nOriSvb)
	Local aDet    := SvbDet(nOriSvb)
	Local lDet    := !Empty(aDet[1])
	Local cCpoDt  := SvbCpoDt(nOriSvb)
	Local aCpoFlt := SvbCFlt(nOriSvb)
	Local cHdrExp := SvbSqlCh("T.R_E_C_N_O_")
	Local cDetExp := SvbSqlCh("D.R_E_C_N_O_")
	Local cDetFrm := ""
	Local cQry    := ""
	Local nX      := 0

	If lDet
		cDetFrm := RetSqlName(aDet[1]) + " D"
	EndIf

	cQry := "SELECT * FROM (SELECT "
	For nX := 1 To Len(aCpoBrw)
		cQry += "T." + aCpoBrw[nX] + ", "
	Next nX
	cQry += "T." + cCpoDt + " DTDOC, T.R_E_C_N_O_ REC, "
	cQry += "(" + SvbSqlCv(cAlias, cHdrExp, .F.) + IIf(lDet, " + " + SvbSqlDt(aDet, cDetExp, .F.), "") + ") QCV3, "
	cQry += "(" + SvbSqlCv(cAlias, cHdrExp, .T.) + IIf(lDet, " + " + SvbSqlDt(aDet, cDetExp, .T.), "") + ") QCT2 "
	cQry += "FROM " + RetSqlName(cAlias) + " T "
	cQry += "WHERE T.D_E_L_E_T_ = ' ' "
	cQry += "AND " + SvbSFlg(nOriSvb)
	cQry += "AND T." + cCpoDt + " BETWEEN '" + DToS(dIniSvb) + "' AND '" + DToS(dFimSvb) + "' "

	For nX := 1 To Len(aFltSvb)
		cQry += "AND T." + aFltSvb[nX, 1] + " = '" + aFltSvb[nX, 2] + "' "
	Next nX

	cQry += ") X "

	If lPendSvb
		cQry += "WHERE X.QCT2 = 0 "
	EndIf

	cQry += "ORDER BY "
	For nX := 1 To Len(aCpoFlt)
		cQry += "X." + aCpoFlt[nX] + IIf(nX < Len(aCpoFlt), ", ", " ")
	Next nX

Return cQry

/*/{Protheus.doc} SvbCarga
Cria ou limpa a tabela temporaria e carrega os documentos da consulta.
@type function
@version 1212510
@author Saulo Colpa
@since 28/10/2026
@param lNovo, Logical, .T. cria a temporaria; .F. apenas recarrega
@param oSay, Object, label do FWMsgRun para andamento (opcional)
@return Numeric, quantidade de documentos carregados
/*/
Static Function SvbCarga(lNovo, oSay)

	Local aFields := {}
	Local aCpoBrw := SvbCBrw(nOriSvb)
	Local aCpoFlt := SvbCFlt(nOriSvb)
	Local cAliasQ := GetNextAlias()
	Local cChave  := ""
	Local cSit    := ""
	Local dDoc    := CToD("")
	Local nReg    := 0
	Local nSeg    := 0
	Local nX      := 0

	dLimSvb := SvbDtLim()

	If lNovo
		SvbEnce()

		aAdd(aFields, {"ZMARK"  , "C", TAM_MARCA, 0})
		aAdd(aFields, {"ZSIT"   , "C", 1 , 0})
		aAdd(aFields, {"ZSITDES", "C", 30, 0})
		For nX := 1 To Len(aCpoBrw)
			aAdd(aFields, {aCpoBrw[nX], GetSx3Cache(aCpoBrw[nX], "X3_TIPO"), GetSx3Cache(aCpoBrw[nX], "X3_TAMANHO"), GetSx3Cache(aCpoBrw[nX], "X3_DECIMAL")})
		Next nX
		aAdd(aFields, {"ZQCV3" , "N", 6  , 0})
		aAdd(aFields, {"ZQCT2" , "N", 6  , 0})
		aAdd(aFields, {"ZREC"  , "N", 15 , 0})
		aAdd(aFields, {"ZCHAVE", "C", 120, 0})

		cTmpSvb := GetNextAlias()
		oTmpSvb := FWTemporaryTable():New(cTmpSvb)
		oTmpSvb:SetFields(aFields)
		oTmpSvb:AddIndex("1", {"ZCHAVE"})
		oTmpSvb:Create()
	Else
		SvbZap()
	EndIf

	SvbMsg(oSay, "Consultando " + SvbDOri(nOriSvb) + " de " + DToC(dIniSvb) + " a " + DToC(dFimSvb) + "... aguarde")

	nSeg := Seconds()
	MPSysOpenQuery(SvbQuery(aCpoBrw), cAliasQ)
	nSeg := Seconds() - nSeg

	While !(cAliasQ)->(Eof())

		If nReg % 100 == 0
			SvbMsg(oSay, "Carregando " + cValToChar(nReg) + " documento(s)...")
		EndIf

		dDoc   := SToD((cAliasQ)->DTDOC)
		cSit   := SvbSitua((cAliasQ)->QCV3, (cAliasQ)->QCT2, dDoc)
		cChave := ""
		For nX := 1 To Len(aCpoFlt)
			cChave += (cAliasQ)->&(aCpoFlt[nX])
		Next nX
		cChave += StrZero((cAliasQ)->REC, 15)

		RecLock(cTmpSvb, .T.)
		(cTmpSvb)->ZMARK   := Space(TAM_MARCA)
		(cTmpSvb)->ZSIT    := cSit
		(cTmpSvb)->ZSITDES := SvbSDes(cSit)
		For nX := 1 To Len(aCpoBrw)
			If GetSx3Cache(aCpoBrw[nX], "X3_TIPO") == "D"
				(cTmpSvb)->&(aCpoBrw[nX]) := SToD((cAliasQ)->&(aCpoBrw[nX]))
			Else
				(cTmpSvb)->&(aCpoBrw[nX]) := (cAliasQ)->&(aCpoBrw[nX])
			EndIf
		Next nX
		(cTmpSvb)->ZQCV3  := (cAliasQ)->QCV3
		(cTmpSvb)->ZQCT2  := (cAliasQ)->QCT2
		(cTmpSvb)->ZREC   := (cAliasQ)->REC
		(cTmpSvb)->ZCHAVE := cChave
		(cTmpSvb)->(MsUnlock())

		nReg++
		(cAliasQ)->(DbSkip())
	EndDo

	(cAliasQ)->(DbCloseArea())
	(cTmpSvb)->(DbGoTop())

	SvbLog("Consulta " + SvbAlias(nOriSvb) + " periodo " + DToC(dIniSvb) + " a " + DToC(dFimSvb) + ;
		" limite " + DToC(dLimSvb) + IIf(lPendSvb, " somente pendentes", " todos com flag") + ;
		" - " + cValToChar(nReg) + " documento(s) - consulta em " + cValToChar(Round(nSeg, 1)) + " s")

Return nReg

/*/{Protheus.doc} SvbSitua
Classifica o documento conforme rastreio, lancamento vivo e periodo.
@type function
@version 1212510
@author Saulo Colpa
@since 28/10/2026
@param nQCv3, Numeric, linhas de rastreio (CV3) do documento
@param nQCt2, Numeric, linhas de rastreio com lancamento vivo na CT2
@param dDoc, Date, data do documento
@return Character, codigo da situacao
/*/
Static Function SvbSitua(nQCv3, nQCt2, dDoc)

	Local cSit := SIT_LIVRE

	If nQCt2 > 0
		cSit := SIT_CT2
	ElseIf !Empty(dLimSvb) .And. dDoc <= dLimSvb
		cSit := SIT_FECHA
	ElseIf nQCv3 > 0
		cSit := SIT_ORFA
	EndIf

Return cSit

/*/{Protheus.doc} SvbSDes
Descricao da situacao.
@type function
@version 1212510
@author Saulo Colpa
@since 28/10/2026
@param cSit, Character, codigo da situacao
@return Character, descricao
/*/
Static Function SvbSDes(cSit)

	Local cDes := ""

	Do Case
		Case cSit == SIT_LIVRE
			cDes := "Sem lancamento - liberado"
		Case cSit == SIT_ORFA
			cDes := "Rastreio sem CT2 - liberado"
		Case cSit == SIT_CT2
			cDes := "Lancamento CT2 - bloqueado"
		Case cSit == SIT_FECHA
			cDes := "Periodo fechado - bloqueado"
	EndCase

Return cDes

/*/{Protheus.doc} SvbCols
Colunas do browse.
@type function
@version 1212510
@author Saulo Colpa
@since 28/10/2026
@return Array, colunas FWBrwColumn
/*/
Static Function SvbCols()

	Local aCols := {}
	Local aCpo  := SvbCBrw(nOriSvb)
	Local nX    := 0

	aAdd(aCols, SvbCol("ZSITDES", "Situacao", "C", 30, 0, ""))
	For nX := 1 To Len(aCpo)
		aAdd(aCols, SvbCol(aCpo[nX], AllTrim(GetSx3Cache(aCpo[nX], "X3_TITULO")), GetSx3Cache(aCpo[nX], "X3_TIPO"), ;
			GetSx3Cache(aCpo[nX], "X3_TAMANHO"), GetSx3Cache(aCpo[nX], "X3_DECIMAL"), AllTrim(GetSx3Cache(aCpo[nX], "X3_PICTURE"))))
	Next nX
	aAdd(aCols, SvbCol("ZQCV3", "Linhas CV3", "N", 6, 0, "@E 999999"))
	aAdd(aCols, SvbCol("ZQCT2", "CT2 vivas" , "N", 6, 0, "@E 999999"))

Return aCols

/*/{Protheus.doc} SvbCol
Cria uma coluna do browse.
@type function
@version 1212510
@author Saulo Colpa
@since 28/10/2026
@param cCampo, Character, campo da temporaria
@param cTitulo, Character, titulo
@param cTipo, Character, tipo
@param nTam, Numeric, tamanho
@param nDec, Numeric, decimais
@param cPict, Character, picture
@return Object, FWBrwColumn
/*/
Static Function SvbCol(cCampo, cTitulo, cTipo, nTam, nDec, cPict)

	Local oCol := FWBrwColumn():New()

	oCol:SetData(&("{|| " + cTmpSvb + "->" + cCampo + "}"))
	oCol:SetTitle(cTitulo)
	oCol:SetType(cTipo)
	oCol:SetSize(nTam)
	oCol:SetDecimal(nDec)
	oCol:SetPicture(cPict)

Return oCol

/*/{Protheus.doc} SvbBrw
Monta e ativa o browse de marcacao.
@type function
@version 1212510
@author Saulo Colpa
@since 28/10/2026
@return Nil
/*/
Static Function SvbBrw()

	oBrwSvb := FWMarkBrowse():New()
	oBrwSvb:SetAlias(cTmpSvb)
	oBrwSvb:SetTemporary(.T.)
	oBrwSvb:SetDescription(cCadastro + " - " + SvbDOri(nOriSvb))
	oBrwSvb:SetFieldMark("ZMARK")
	oBrwSvb:SetCustomMarkRec({|| SvbMarca()})
	oBrwSvb:SetAllMark({|| SvbMkTd()})
	oBrwSvb:SetColumns(SvbCols())
	oBrwSvb:AddLegend(SvbRegLg(SIT_LIVRE), "GREEN" , "Sem lancamento contabil - liberado")
	oBrwSvb:AddLegend(SvbRegLg(SIT_ORFA) , "YELLOW", "Rastreio (CV3/CTK) sem lancamento na CT2 - liberado, rastreio sera excluido")
	oBrwSvb:AddLegend(SvbRegLg(SIT_CT2)  , "RED"   , "Lancamento contabil existente na CT2 - bloqueado")
	oBrwSvb:AddLegend(SvbRegLg(SIT_FECHA), "BLACK" , "Periodo fechado - bloqueado")
	oBrwSvb:SetMenuDef("CTBSVB01")
	oBrwSvb:DisableReport()
	oBrwSvb:DisableDetails()
	oBrwSvb:Activate()

	oBrwSvb := Nil

Return Nil

/*/{Protheus.doc} SvbRegLg
Expressao de regra da legenda para uma situacao.
@type function
@version 1212510
@author Saulo Colpa
@since 28/10/2026
@param cSit, Character, codigo da situacao
@return Character, expressao logica avaliada pelo browse
/*/
Static Function SvbRegLg(cSit)
Return cTmpSvb + "->ZSIT == '" + cSit + "'"

/*/{Protheus.doc} SvbMarca
Marca ou desmarca o documento posicionado, somente se liberado.
@type function
@version 1212510
@author Saulo Colpa
@since 28/10/2026
@return Logical, .T.
/*/
Static Function SvbMarca()

	Local cMark := oBrwSvb:Mark()

	If (cTmpSvb)->ZSIT $ SIT_LIVRE + SIT_ORFA
		RecLock(cTmpSvb, .F.)
		(cTmpSvb)->ZMARK := IIf((cTmpSvb)->ZMARK == cMark, Space(TAM_MARCA), cMark)
		(cTmpSvb)->(MsUnlock())
		oBrwSvb:Refresh()
	Else
		Help(,, "CTBSVB01BLQ",, "Documento bloqueado para limpeza: " + AllTrim((cTmpSvb)->ZSITDES) + ".", 1, 0,,,,,, ;
			{"Documento com lancamento contabil gravado ou em periodo fechado nao pode ter o flag limpo. " + ;
			 "Se o lancamento precisar ser refeito, utilize o estorno pela rotina padrao."})
	EndIf

Return .T.

/*/{Protheus.doc} SvbMkTd
Marca todos os documentos liberados; se todos ja estiverem marcados, desmarca.
@type function
@version 1212510
@author Saulo Colpa
@since 28/10/2026
@return Logical, .T.
/*/
Static Function SvbMkTd()

	Local cMark   := oBrwSvb:Mark()
	Local lMarcar := .F.
	Local nRecAtu := (cTmpSvb)->(Recno())

	(cTmpSvb)->(DbGoTop())
	While !(cTmpSvb)->(Eof())
		If (cTmpSvb)->ZSIT $ SIT_LIVRE + SIT_ORFA .And. (cTmpSvb)->ZMARK != cMark
			lMarcar := .T.
			Exit
		EndIf
		(cTmpSvb)->(DbSkip())
	EndDo

	(cTmpSvb)->(DbGoTop())
	While !(cTmpSvb)->(Eof())
		If (cTmpSvb)->ZSIT $ SIT_LIVRE + SIT_ORFA
			RecLock(cTmpSvb, .F.)
			(cTmpSvb)->ZMARK := IIf(lMarcar, cMark, Space(TAM_MARCA))
			(cTmpSvb)->(MsUnlock())
		EndIf
		(cTmpSvb)->(DbSkip())
	EndDo

	(cTmpSvb)->(DbGoto(nRecAtu))
	oBrwSvb:Refresh()

Return .T.

/*/{Protheus.doc} SvbQMrc
Quantidade de documentos marcados e liberados.
@type function
@version 1212510
@author Saulo Colpa
@since 28/10/2026
@return Numeric, quantidade
/*/
Static Function SvbQMrc()

	Local cMark   := oBrwSvb:Mark()
	Local nQtd    := 0
	Local nRecAtu := (cTmpSvb)->(Recno())

	(cTmpSvb)->(DbGoTop())
	While !(cTmpSvb)->(Eof())
		If (cTmpSvb)->ZMARK == cMark .And. (cTmpSvb)->ZSIT $ SIT_LIVRE + SIT_ORFA
			nQtd++
		EndIf
		(cTmpSvb)->(DbSkip())
	EndDo
	(cTmpSvb)->(DbGoto(nRecAtu))

Return nQtd

/*/{Protheus.doc} SvbProc
Percorre os documentos marcados e executa a limpeza.
@type function
@version 1212510
@author Saulo Colpa
@since 28/10/2026
@param oSay, Object, label do FWMsgRun para andamento (opcional)
@param nTotal, Numeric, quantidade de documentos marcados
@return Array, {limpos, ignorados, nao processados}
/*/
Static Function SvbProc(oSay, nTotal)

	Local aRes  := {0, 0, 0}
	Local cMark := oBrwSvb:Mark()
	Local nRet  := 0
	Local nAtu  := 0

	Default nTotal := 0

	(cTmpSvb)->(DbGoTop())
	While !(cTmpSvb)->(Eof())
		If (cTmpSvb)->ZMARK == cMark .And. (cTmpSvb)->ZSIT $ SIT_LIVRE + SIT_ORFA
			nAtu++
			SvbMsg(oSay, "Limpando documento " + cValToChar(nAtu) + " de " + cValToChar(nTotal) + "...")
			nRet := SvbLimpa((cTmpSvb)->ZREC, (cTmpSvb)->ZSIT, AllTrim((cTmpSvb)->ZCHAVE))
			aRes[nRet]++
		EndIf
		(cTmpSvb)->(DbSkip())
	EndDo

Return aRes

/*/{Protheus.doc} SvbLimpa
Limpa o flag de um documento, excluindo o rastreio orfao (CV3/CTK) quando houver.
@type function
@version 1212510
@author Saulo Colpa
@since 28/10/2026
@param nRec, Numeric, recno do documento na origem
@param cSit, Character, situacao apurada na consulta
@param cChave, Character, chave para o log
@return Numeric, RET_LIMPO, RET_IGNOR ou RET_ERRO
/*/
Static Function SvbLimpa(nRec, cSit, cChave)

	Local cAlias  := SvbAlias(nOriSvb)
	Local cFlag   := SvbFlag(nOriSvb)
	Local aCpoFlt := SvbCFlt(nOriSvb)
	Local cIdLog  := cAlias + " rec " + cValToChar(nRec) + " " + cChave
	Local aLin    := {}
	Local nVivo   := 0
	Local nRet    := RET_LIMPO
	Local nPosFlg := 0
	Local nX      := 0
	Local lOk     := .T.

	DbSelectArea(cAlias)
	(cAlias)->(DbGoto(nRec))

	If (cAlias)->(Eof()) .Or. (cAlias)->(Recno()) != nRec .Or. (cAlias)->(Deleted())
		SvbLog(cIdLog + " - ignorado: registro inexistente ou excluido")
		Return RET_IGNOR
	EndIf

	If !SvbTFlg(cAlias, cFlag)
		SvbLog(cIdLog + " - ignorado: flag ja estava limpo")
		Return RET_IGNOR
	EndIf

	aLin := SvbCv3Dc(nOriSvb)
	For nX := 1 To Len(aLin)
		If aLin[nX, 5]
			nVivo++
		EndIf
	Next nX

	If nVivo > 0
		SvbLog(cIdLog + " - ignorado: " + cValToChar(nVivo) + " lancamento(s) vivo(s) na CT2 localizado(s) no momento da gravacao")
		Return RET_IGNOR
	EndIf

	nPosFlg := (cAlias)->(FieldPos(cFlag))

	Begin Transaction

		If Len(aLin) > 0
			lOk := SvbDOrf(aLin, xFilial("CTK", (cAlias)->&(aCpoFlt[1])), cIdLog)
		EndIf

		If lOk
			DbSelectArea(cAlias)
			If RecLock(cAlias, .F.)
				If ValType((cAlias)->(FieldGet(nPosFlg))) == "D"
					(cAlias)->(FieldPut(nPosFlg, CToD("")))
				Else
					(cAlias)->(FieldPut(nPosFlg, Space(Len((cAlias)->(FieldGet(nPosFlg))))))
				EndIf
				(cAlias)->(MsUnlock())
			Else
				lOk := .F.
				SvbLog(cIdLog + " - nao processado: registro em uso")
			EndIf
		EndIf

		If lOk .And. (cAlias == "SE1" .Or. cAlias == "SE2")
			lOk := SvbLSev(cAlias, cIdLog)
		EndIf

		If !lOk
			DisarmTransaction()
			nRet := RET_ERRO
		EndIf

	End Transaction

	If nRet == RET_LIMPO
		SvbLog(cIdLog + " - " + SvbSDes(cSit) + " - flag " + cFlag + " limpo" + ;
			IIf(Len(aLin) > 0, " - " + cValToChar(Len(aLin)) + " linha(s) de rastreio excluida(s)", ""))
	EndIf

Return nRet

/*/{Protheus.doc} SvbTFlg
Verifica se o flag de contabilizacao esta marcado no registro posicionado.
@type function
@version 1212510
@author Saulo Colpa
@since 28/10/2026
@param cAlias, Character, alias da origem
@param cFlag, Character, campo do flag
@return Logical, .T. se marcado
/*/
Static Function SvbTFlg(cAlias, cFlag)

	Local xVal := (cAlias)->&(cFlag)

	If ValType(xVal) == "D"
		Return !Empty(xVal)
	EndIf

Return xVal == "S"

/*/{Protheus.doc} SvbDetRc
Recnos (em caractere) do detalhe do documento posicionado.
@type function
@version 1212510
@author Saulo Colpa
@since 28/10/2026
@param nOri, Numeric, origem
@return Array, recnos como caractere
/*/
Static Function SvbDetRc(nOri)

	Local aRecs   := {}
	Local aDet    := SvbDet(nOri)
	Local cAlias  := SvbAlias(nOri)
	Local cAliasQ := GetNextAlias()
	Local cQry    := ""

	If Empty(aDet[1])
		Return aRecs
	EndIf

	cQry := "SELECT D.R_E_C_N_O_ REC FROM " + RetSqlName(aDet[1]) + " D "
	cQry += "WHERE " + SvbDetJn(aDet, .T., cAlias) + " AND D.D_E_L_E_T_ = ' '"

	MPSysOpenQuery(cQry, cAliasQ)
	While !(cAliasQ)->(Eof())
		aAdd(aRecs, cValToChar((cAliasQ)->REC))
		(cAliasQ)->(DbSkip())
	EndDo
	(cAliasQ)->(DbCloseArea())

	DbSelectArea(cAlias)

Return aRecs

/*/{Protheus.doc} SvbInLst
Lista de literais para clausula IN a partir de um trecho do array.
@type function
@version 1212510
@author Saulo Colpa
@since 28/10/2026
@param aVals, Array, valores caractere
@param nIni, Numeric, posicao inicial
@param nFim, Numeric, posicao final
@return Character, lista separada por virgula
/*/
Static Function SvbInLst(aVals, nIni, nFim)

	Local cLst := ""
	Local nX   := 0

	For nX := nIni To nFim
		cLst += IIf(nX > nIni, ",", "") + "'" + aVals[nX] + "'"
	Next nX

Return cLst

/*/{Protheus.doc} SvbCv3Dc
Linhas de rastreio (CV3) do documento posicionado, cabecalho e detalhe,
com a verificacao de lancamento vivo na CT2.
@type function
@version 1212510
@author Saulo Colpa
@since 28/10/2026
@param nOri, Numeric, origem
@return Array, {recno CV3, recno CT2, data seq, sequencia, lancamento vivo}
/*/
Static Function SvbCv3Dc(nOri)

	Local aLin    := {}
	Local aOrig   := {}
	Local aRecs   := {}
	Local cAlias  := SvbAlias(nOri)
	Local aDet    := SvbDet(nOri)
	Local cAliasQ := ""
	Local cQry    := ""
	Local nRecDes := 0
	Local nIni    := 0
	Local nFim    := 0
	Local nX      := 0

	aAdd(aOrig, {cAlias, {cValToChar((cAlias)->(Recno()))}})

	If !Empty(aDet[1])
		aRecs := SvbDetRc(nOri)
		If Len(aRecs) > 0
			aAdd(aOrig, {aDet[1], aRecs})
		EndIf
	EndIf

	For nX := 1 To Len(aOrig)
		nIni := 1
		While nIni <= Len(aOrig[nX, 2])
			nFim    := Min(nIni + QTD_LOTEIN - 1, Len(aOrig[nX, 2]))
			cAliasQ := GetNextAlias()
			cQry := "SELECT V.R_E_C_N_O_ REC, V.CV3_RECDES, V.CV3_DTSEQ, V.CV3_SEQUEN FROM " + RetSqlName("CV3") + " V "
			cQry += "WHERE V.CV3_TABORI = '" + aOrig[nX, 1] + "' "
			cQry +=   "AND V.CV3_RECORI IN (" + SvbInLst(aOrig[nX, 2], nIni, nFim) + ") "
			cQry +=   "AND V.D_E_L_E_T_ = ' '"
			MPSysOpenQuery(cQry, cAliasQ)
			While !(cAliasQ)->(Eof())
				nRecDes := SvbVal((cAliasQ)->CV3_RECDES)
				aAdd(aLin, {(cAliasQ)->REC, nRecDes, SvbStr((cAliasQ)->CV3_DTSEQ), AllTrim(SvbStr((cAliasQ)->CV3_SEQUEN)), SvbVivo(nRecDes)})
				(cAliasQ)->(DbSkip())
			EndDo
			(cAliasQ)->(DbCloseArea())
			nIni := nFim + 1
		EndDo
	Next nX

	DbSelectArea(cAlias)

Return aLin

/*/{Protheus.doc} SvbVivo
Verifica se o recno aponta para lancamento vivo na CT2.
@type function
@version 1212510
@author Saulo Colpa
@since 28/10/2026
@param nRec, Numeric, recno da CT2
@return Logical, .T. se existe e nao esta excluido
/*/
Static Function SvbVivo(nRec)

	Local lRet := .F.

	If nRec > 0
		DbSelectArea("CT2")
		CT2->(DbGoto(nRec))
		lRet := !CT2->(Eof()) .And. CT2->(Recno()) == nRec .And. !CT2->(Deleted())
	EndIf

Return lRet

/*/{Protheus.doc} SvbDOrf
Exclui as linhas de rastreio orfas (CTK e CV3) do documento.
@type function
@version 1212510
@author Saulo Colpa
@since 28/10/2026
@param aLin, Array, linhas retornadas por SvbCv3Dc
@param cFilCtk, Character, filial da CTK para o documento
@param cIdLog, Character, identificacao para o log
@return Logical, .T. se todas as linhas foram excluidas
/*/
Static Function SvbDOrf(aLin, cFilCtk, cIdLog)

	Local lRet := .T.
	Local nX   := 0

	For nX := 1 To Len(aLin)

		lRet := SvbDCtk(aLin[nX, 1], aLin[nX, 3], aLin[nX, 4], cFilCtk, cIdLog)

		If lRet
			DbSelectArea("CV3")
			CV3->(DbGoto(aLin[nX, 1]))
			If CV3->(Eof()) .Or. CV3->(Deleted())
				SvbLog(cIdLog + " - CV3 rec " + cValToChar(aLin[nX, 1]) + " ja excluida")
			ElseIf RecLock("CV3", .F.)
				CV3->(DbDelete())
				CV3->(MsUnlock())
			Else
				lRet := .F.
				SvbLog(cIdLog + " - nao processado: CV3 rec " + cValToChar(aLin[nX, 1]) + " em uso")
			EndIf
		EndIf

		If !lRet
			Exit
		EndIf
	Next nX

Return lRet

/*/{Protheus.doc} SvbDCtk
Exclui as linhas da CTK vinculadas a uma linha de rastreio (CV3), localizadas
pela sequencia (CTK_FILIAL + CTK_DATA + CTK_SEQUEN) e confirmadas pelo CTK_RECCV3.
@type function
@version 1212510
@author Saulo Colpa
@since 28/10/2026
@param nRecCv3, Numeric, recno da CV3
@param cDtSeq, Character, data da sequencia (AAAAMMDD)
@param cSequen, Character, sequencia
@param cFilCtk, Character, filial da CTK
@param cIdLog, Character, identificacao para o log
@return Logical, .T. se nenhuma linha ficou em uso
/*/
Static Function SvbDCtk(nRecCv3, cDtSeq, cSequen, cFilCtk, cIdLog)

	Local lRet    := .T.
	Local aRec    := {}
	Local cAliasQ := GetNextAlias()
	Local cQry    := ""
	Local nX      := 0

	cQry := "SELECT K.R_E_C_N_O_ REC FROM " + RetSqlName("CTK") + " K "
	cQry += "WHERE K.CTK_FILIAL = '" + cFilCtk + "' AND K.CTK_DATA = '" + cDtSeq + "' "
	cQry +=   "AND K.CTK_SEQUEN = '" + cSequen + "' AND K.CTK_RECCV3 = '" + cValToChar(nRecCv3) + "' "
	cQry +=   "AND K.D_E_L_E_T_ = ' '"

	MPSysOpenQuery(cQry, cAliasQ)
	While !(cAliasQ)->(Eof())
		aAdd(aRec, (cAliasQ)->REC)
		(cAliasQ)->(DbSkip())
	EndDo
	(cAliasQ)->(DbCloseArea())

	If Len(aRec) == 0
		SvbLog(cIdLog + " - CTK nao localizada para CV3 rec " + cValToChar(nRecCv3) + " (filial " + cFilCtk + " data " + cDtSeq + " seq " + cSequen + ")")
	EndIf

	DbSelectArea("CTK")
	For nX := 1 To Len(aRec)
		CTK->(DbGoto(aRec[nX]))
		If RecLock("CTK", .F.)
			CTK->(DbDelete())
			CTK->(MsUnlock())
		Else
			lRet := .F.
			SvbLog(cIdLog + " - nao processado: CTK rec " + cValToChar(aRec[nX]) + " em uso")
			Exit
		EndIf
	Next nX

Return lRet

/*/{Protheus.doc} SvbLSev
Limpa o flag de contabilizacao do rateio de multiplas naturezas do titulo posicionado.
@type function
@version 1212510
@author Saulo Colpa
@since 28/10/2026
@param cAlias, Character, SE1 ou SE2
@param cIdLog, Character, identificacao para o log
@return Logical, .T. se todos os rateios foram limpos
/*/
Static Function SvbLSev(cAlias, cIdLog)

	Local lRet    := .T.
	Local aRec    := {}
	Local cAliasQ := GetNextAlias()
	Local cPfx    := IIf(cAlias == "SE1", "E1_", "E2_")
	Local cCliFor := IIf(cAlias == "SE1", "E1_CLIENTE", "E2_FORNECE")
	Local cRecPag := IIf(cAlias == "SE1", "R", "P")
	Local cQry    := ""
	Local nX      := 0

	cQry := "SELECT V.R_E_C_N_O_ REC FROM " + RetSqlName("SEV") + " V "
	cQry += "WHERE V.EV_FILIAL = '"  + xFilial("SEV", (cAlias)->&(cPfx + "FILIAL")) + "' "
	cQry +=   "AND V.EV_PREFIXO = '" + (cAlias)->&(cPfx + "PREFIXO") + "' "
	cQry +=   "AND V.EV_NUM = '"     + (cAlias)->&(cPfx + "NUM")     + "' "
	cQry +=   "AND V.EV_PARCELA = '" + (cAlias)->&(cPfx + "PARCELA") + "' "
	cQry +=   "AND V.EV_TIPO = '"    + (cAlias)->&(cPfx + "TIPO")    + "' "
	cQry +=   "AND V.EV_CLIFOR = '"  + (cAlias)->&(cCliFor)          + "' "
	cQry +=   "AND V.EV_LOJA = '"    + (cAlias)->&(cPfx + "LOJA")    + "' "
	cQry +=   "AND V.EV_RECPAG = '"  + cRecPag + "' "
	cQry +=   "AND V.EV_LA = 'S' AND V.D_E_L_E_T_ = ' '"

	MPSysOpenQuery(cQry, cAliasQ)
	While !(cAliasQ)->(Eof())
		aAdd(aRec, (cAliasQ)->REC)
		(cAliasQ)->(DbSkip())
	EndDo
	(cAliasQ)->(DbCloseArea())

	If Len(aRec) > 0
		DbSelectArea("SEV")
		For nX := 1 To Len(aRec)
			SEV->(DbGoto(aRec[nX]))
			If RecLock("SEV", .F.)
				SEV->EV_LA := Space(Len(SEV->EV_LA))
				SEV->(MsUnlock())
			Else
				lRet := .F.
				SvbLog(cIdLog + " - nao processado: SEV rec " + cValToChar(aRec[nX]) + " em uso")
				Exit
			EndIf
		Next nX
		DbSelectArea(cAlias)
	EndIf

Return lRet

/*/{Protheus.doc} SvbVal
Converte conteudo de recno (numerico ou caractere) em numero.
@type function
@version 1212510
@author Saulo Colpa
@since 28/10/2026
@param xVal, Variant, conteudo
@return Numeric, valor
/*/
Static Function SvbVal(xVal)

	If ValType(xVal) == "N"
		Return xVal
	ElseIf ValType(xVal) == "C"
		Return Val(AllTrim(xVal))
	EndIf

Return 0

/*/{Protheus.doc} SvbStr
Converte conteudo de campo de consulta (data, numero ou caractere) em texto.
@type function
@version 1212510
@author Saulo Colpa
@since 28/10/2026
@param xVal, Variant, conteudo
@return Character, texto
/*/
Static Function SvbStr(xVal)

	If ValType(xVal) == "D"
		Return DToS(xVal)
	ElseIf ValType(xVal) == "N"
		Return cValToChar(xVal)
	ElseIf ValType(xVal) == "C"
		Return xVal
	EndIf

Return ""

/*/{Protheus.doc} SvbMsg
Atualiza o texto de andamento do FWMsgRun.
@type function
@version 1212510
@author Saulo Colpa
@since 28/10/2026
@param oSay, Object, label do FWMsgRun (pode ser nulo)
@param cTxt, Character, texto
@return Nil
/*/
Static Function SvbMsg(oSay, cTxt)

	If ValType(oSay) == "O"
		oSay:SetText(cTxt)
		oSay:Refresh()
		ProcessMessages()
	EndIf

Return Nil

/*/{Protheus.doc} SvbZap
Remove todos os registros da temporaria.
@type function
@version 1212510
@author Saulo Colpa
@since 28/10/2026
@return Nil
/*/
Static Function SvbZap()

	(cTmpSvb)->(DbGoTop())
	While !(cTmpSvb)->(Eof())
		RecLock(cTmpSvb, .F.)
		(cTmpSvb)->(DbDelete())
		(cTmpSvb)->(MsUnlock())
		(cTmpSvb)->(DbSkip())
	EndDo

Return Nil

/*/{Protheus.doc} SvbEnce
Elimina a tabela temporaria.
@type function
@version 1212510
@author Saulo Colpa
@since 28/10/2026
@return Nil
/*/
Static Function SvbEnce()

	If ValType(oTmpSvb) == "O"
		oTmpSvb:Delete()
		oTmpSvb := Nil
	EndIf
	cTmpSvb := ""

Return Nil

/*/{Protheus.doc} SvbLog
Registra a ocorrencia no console do servidor.
@type function
@version 1212510
@author Saulo Colpa
@since 28/10/2026
@param cMsg, Character, mensagem
@return Nil
/*/
Static Function SvbLog(cMsg)

	Local cUsr := IIf(Type("cUserName") == "C", AllTrim(cUserName), "")

	ConOut(LOG_PFX + DToC(Date()) + " " + Time() + " " + cUsr + " - " + cMsg)

Return Nil
