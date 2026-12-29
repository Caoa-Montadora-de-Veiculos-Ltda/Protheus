#Include 'TOTVS.CH'

/*/{Protheus.doc} AF240CLA
Ponto de entrada na rotina ATFA240 
Classificação de Compras, que possui o código ATFA240 (localizada no módulo Ativo Fixo - SIGAATF em Atualizações > Movimentos > Classificação de Compras
@type       User Function
@author     Renato B
@since      12/08/2026
@project    CAOA
@history    10/11/2026, Odair Junior, Chamado 000956 - O tipo do ativo nao e mais alterado para "03" automaticamente
            quando a TES da NF e componente. Bem em Construcao (N1_SLBMCON = D1_ITEMCTA) e Item do Bem em
            Construcao (N1_CDCONTR = "0001") passam a ser gravados somente quando o Tipo Ativo informado for "03",
            independente de a TES ser componente.
@history    19/11/2026, Joni, Chamado 000989 - Bem em Construcao (N1_SLBMCON) passa a usar o item contabil
            (D1_ITEMCTA) da linha da propria NF do bem: filial + doc + serie + fornecedor + loja + produto e,
            de preferencia, o item da NF (N1_NFITEM). Antes a busca usava so doc + serie e gravava o item
            contabil da primeira linha que viesse, que podia ser de outra NF com o mesmo numero ou de outro
            item da mesma NF. Sem a NF do bem, mantem o valor da tela.
@history    14/12/2026, Joni, Chamado 001072 - A classificacao nao grava mais Bem em Construcao (N1_SLBMCON) nem
            Item do Bem em Construcao (N1_CDCONTR) no Tipo Ativo "03"; esses campos ficam para o Agrupamento de Bem
            em Construcao padrao. F240CLA_Verif deixa de exigir/avisar o Bem em Construcao.
/*/
User Function AF240CLA()
	Local cQuery		:=	""
	Local aParSql		:= {}
	Local cTbTmp		:=	GetNextAlias() as character
	Local cTbTmp4		:=	GetNextAlias() as character
	Local nTenta      	:= 0
	Local nTamGrp     	:= GetSx3Cache("N1_GRUPO","X3_TAMANHO")
	Local nTamCbase   	:= GetSx3Cache("N1_CBASE","X3_TAMANHO")
	Local cErroRot    	:= ""
	Local cBase       	:= ""
	Local cGrupo      	:= ""
	Local cLockNm     	:= ""
	Local lLocked     	:= .F.

	// RRD - TOTVS - FSW - ID245 - Atualiza o campo N1_SLBMCON com o valor do campo D1_ITEMCTA da tabela SD1
	// Chamado 000989 - A busca continua pela NF (filial + doc + serie), mas as linhas sao ordenadas pela
	// coluna ORDEM: 0 = linha da propria NF do bem (fornecedor + loja + produto) e do item da NF (N1_NFITEM,
	// nunca o N1_ITEM, que e o item do bem); 1 = mesma NF e produto, outro item; 2 ou mais = outra NF com o
	// mesmo numero/serie ou outro produto. Chamado 001072: o item contabil nao e mais gravado no
	// Bem em Construcao; a query segue posicionando o movimento (RENON3) do bem.
	// A ordem dos "?" segue a ordem do texto da query.
	cQuery += "SELECT DISTINCT SN3.R_E_C_N_O_ RENON3, N3_TIPO, D1_ITEMCTA, " + CRLF
	cQuery += "	CASE WHEN SD1.D1_FORNECE = ? AND SD1.D1_LOJA = ? THEN 0 ELSE 4 END + " + CRLF
	aAdd( aParSql, SN1->N1_FORNEC)
	aAdd( aParSql, SN1->N1_LOJA)
	cQuery += "	CASE WHEN SD1.D1_COD = ? THEN 0 ELSE 2 END + " + CRLF
	aAdd( aParSql, SN1->N1_PRODUTO)
	cQuery += "	CASE WHEN SD1.D1_ITEM = ? THEN 0 ELSE 1 END ORDEM " + CRLF
	aAdd( aParSql, SN1->N1_NFITEM)
	cQuery += "FROM "+RetSqlName("SD1") + " SD1 " + CRLF
	cQuery += "INNER JOIN "+RetSqlName("SN3") + " SN3 " + CRLF
	cQuery += "	ON SN3.N3_FILIAL = ? " + CRLF
	aAdd( aParSql, SN1->N1_FILIAL)
	cQuery += "	AND SN3.N3_CBASE = ? " + CRLF
	aAdd( aParSql, SN1->N1_CBASE)
	cQuery += "	AND SN3.N3_ITEM = ? " + CRLF
	aAdd( aParSql, SN1->N1_ITEM)
	cQuery += "	AND SN3.D_E_L_E_T_ = ? " + CRLF
	aAdd( aParSql, ' ')

	cQuery += " INNER JOIN " + RetSQLName("SF4") + " SF4 " + CRLF
	cQuery += "	ON  SF4.F4_FILIAL  = '" + FWxFilial('SF4') + "' " + CRLF
	cQuery += "	AND SF4.F4_CODIGO  = SD1.D1_TES  " + CRLF
	cQuery += "	AND SF4.D_E_L_E_T_ = ? " + CRLF
	aAdd( aParSql, ' ')

	cQuery += "WHERE SD1.D1_FILIAL = ? " + CRLF
	aAdd( aParSql, SN1->N1_FILIAL)
	cQuery += "AND SD1.D1_DOC = ? " + CRLF
	aAdd( aParSql, SN1->N1_NFISCAL)
	cQuery += "AND SD1.D1_SERIE = ? " + CRLF
	aAdd( aParSql, SN1->N1_NSERIE)
	cQuery += "AND SD1.D_E_L_E_T_ = ? " + CRLF
	aAdd( aParSql, ' ')
	cQuery += "ORDER BY ORDEM, RENON3 " + CRLF

	Abre_a_Query( cQuery, @cTbTmp, aParSql, "")
	(cTbTmp)->(DBGoTop())

	//Numeracao unica por Grupo do Bem (sem filtro de filial).
	//Lock por grupo: serializa a alocacao entre o Schedule de
	//uma filial e o botao manual (AF240) de outra, evitando que
	//duas execucoes concorrentes gerem o mesmo codigo.
	If !Empty(SN1->N1_GRUPO)
		cGrupo := SN1->N1_GRUPO
	Else
		cGrupo := POSICIONE('SB1',1,PadR(SubStr(SN1->N1_FILIAL,1,6),10)+SN1->N1_PRODUTO,"B1_XGPBEM")
	EndIf
	cLockNm := "AF240CLA_" + AllTrim(cGrupo)

	For nTenta := 1 To 30
		If LockByName(cLockNm, .F., .F., .F.)
			lLocked := .T.
			Exit
		EndIf
		//Sleep(1000)
	Next nTenta

	If !lLocked
		cErroRot += "["+AllTrim(SN1->N1_CBASE)+"-"+AllTrim(SN1->N1_ITEM)+"] Timeout ao obter lock de numeracao do grupo " + AllTrim(cGrupo) + Chr ( 13 ) + Chr ( 10 )
	Else
		cBase := fNxtBase(cGrupo, nTamGrp, nTamCbase)
	EndIf

	If Empty(cBase)
		If lLocked
			cErroRot += "["+AllTrim(SN1->N1_CBASE)+"-"+AllTrim(SN1->N1_ITEM)+"] Falha ao obter a classificacao do ativo. " + Chr ( 13 ) + Chr ( 10 )
			UnLockByName(cLockNm, .F., .F., .F.)
			lLocked := .F.
		EndIf
	Else
		SN3->( DBGOTO( (cTbTmp)->RENON3))

		// Chamado 000956 - O tipo do ativo nao e mais alterado para "03" automaticamente (antes: TES componente
		// + tipo "01").

		aParSql	:= {}
		cQuery := "SELECT DISTINCT SN4.R_E_C_N_O_ RECNON4 " + CRLF
		cQuery += " FROM "+RetSqlName("SN4") + " SN4 " + CRLF
		cQuery += "	WHERE SN4.N4_FILIAL = ? " + CRLF
		aAdd( aParSql, SN1->N1_FILIAL)
		cQuery += "	AND SN4.N4_CBASE = ? " + CRLF
		aAdd( aParSql, SN1->N1_CBASE)
		cQuery += "	AND SN4.N4_ITEM = ? " + CRLF
		aAdd( aParSql, SN1->N1_ITEM)
		cQuery += "	AND SN4.D_E_L_E_T_ = ? " + CRLF
		aAdd( aParSql, ' ')
		Abre_a_Query( cQuery, @cTbTmp4, aParSql, "")

		(cTbTmp4)->(DBGoTop())
		While ! (cTbTmp4)->(Eof())
			SN4->(dbGoTo( (cTbTmp4)->RECNON4))
			RecLock("SN4", .F.)
			SN4->N4_CBASE   := cBase
			SN4->N4_ITEM    := '0001'
			SN4->(MsUnLock())
			(cTbTmp4)->(DBSkip())
		EndDo
		(cTbTmp4)->(DBCloseArea())
		//Ajustar o CBASE classificado, o grupo e o status nos registros do ativo (SN1) e movimento (SN3)
		RecLock("SN1",.F.)
		SN1->N1_CHAPA	:= SN1->N1_CBASE
		SN1->N1_CBASE   := cBase
		SN1->N1_ITEM    := '0001'
		SN1->N1_GRUPO   := cGrupo
		SN1->N1_STATUS  := '1' //Classificado

		// Chamado 001072 - Com Tipo Ativo = "03" a classificacao nao grava mais o Bem em Construcao
		// (N1_SLBMCON = D1_ITEMCTA, ID245 / chamados 000956 e 000989) nem o Item do Bem em Construcao
		// (N1_CDCONTR = "0001"): esses campos ficam para o processo padrao de Agrupamento de Bem em Construcao.
		SN1->(MsUnLock())

//		SN3->( DBGOTO( (cTbTmp)->RENON3))
		RecLock("SN3", .F.)
		SN3->N3_HISTOR	:=  SN1->N1_DESCRIC
		SN3->N3_CCDESP	:=  SN3->N3_CUSTBEM
		SN3->N3_CCCDEP	:=  SN3->N3_CUSTBEM
		SN3->N3_CCCDES	:=  SN3->N3_CUSTBEM
		SN3->N3_CCCORR	:=  SN3->N3_CUSTBEM
		SN3->N3_SUBCTA	:=  SN3->N3_SUBCCON
		SN3->N3_SUBCDEP	:=  SN3->N3_SUBCCON
		SN3->N3_SUBCCDE	:=  SN3->N3_SUBCCON
		SN3->N3_SUBCDES	:=  SN3->N3_SUBCCON
		SN3->N3_SUBCCOR	:=  SN3->N3_SUBCCON
		SN3->N3_CLVL	:=  SN3->N3_CLVLCON
		SN3->N3_CLVLDEP	:=  SN3->N3_CLVLCON
		SN3->N3_CLVLCDE	:=  SN3->N3_CLVLCON
		SN3->N3_CLVLDES	:=  SN3->N3_CLVLCON
		SN3->N3_CLVLCOR	:=  SN3->N3_CLVLCON
		SN3->N3_CBASE   := cBase
		SN3->N3_ITEM    := '0001'
		SN3->( MsUnLock())
		//lFlag := .T.
	Endif
	
	//Libera o lock somente apos gravar o codigo definitivo
	If lLocked
		UnLockByName(cLockNm, .F., .F., .F.)
		lLocked := .F.
	EndIf
	If ! Empty(cErroRot)
		MsgAlert(cErroRot)
	EndIf
	( cTbTmp)->(DbCloseArea())

Return Nil


/*/{Protheus.doc} fNxtBase
    Retorna o proximo codigo do bem (N1_CBASE) para o Grupo do Bem informado.
    Unicidade sem filtro de filial: considera todas as filiais e, via CMV_ATF001,
    todas as empresas do escopo (UNION). Registros deletados sao considerados,
    para nao reaproveitar numeracao.
@type       static function
@author     Wanderley
@since      27/07/2026
@param      cGrupo   , character, Grupo do Bem (B1_XGPBEM / N1_GRUPO)
@param      nTamGrp  , numeric  , Tamanho do campo N1_GRUPO
@param      nTamCbase, numeric  , Tamanho do campo N1_CBASE
@return     character, Codigo do bem, ou vazio em caso de falha
/*/
Static Function fNxtBase(cGrupo, nTamGrp, nTamCbase)
	Local aTab  := fTabSN1()
	Local cQry  := ""
	Local cAls  := GetNextAlias()
	Local cRet  := ""
	Local cGrp  := AllTrim(cGrupo)
	Local nIni  := nTamGrp + 1
	Local nSeq  := 0
	Local nI    := 0

	If Len(aTab) == 0
		Return ""
	EndIf

	cQry += "SELECT MAX(MAXSEQ) MAXSEQ FROM ( " + Chr(13) + Chr(10)

	For nI := 1 To Len(aTab)
		If nI > 1
			cQry += " UNION ALL " + Chr(13) + Chr(10)
		EndIf
		cQry += "SELECT MAX(SUBSTR(N1_CBASE," + cValToChar(nIni) + ",6)) MAXSEQ "                   + Chr(13) + Chr(10)
		cQry += "  FROM " + aTab[nI] + " "                                                          + Chr(13) + Chr(10)
		cQry += " WHERE N1_CBASE LIKE '" + cGrp + "%' "                                             + Chr(13) + Chr(10)
		cQry += "   AND LENGTH(RTRIM(N1_CBASE)) = " + cValToChar(nIni + 5) + " "                    + Chr(13) + Chr(10)
		cQry += "   AND SUBSTR(N1_CBASE," + cValToChar(nIni) + ",6) BETWEEN '000000' AND '999999' " + Chr(13) + Chr(10)
	Next nI

	cQry += ") "

	cQry := ChangeQuery(cQry)
	MPSysOpenQuery(cQry, cAls)

	If !(cAls)->(EoF())
		nSeq := Val((cAls)->MAXSEQ)
	EndIf

	(cAls)->(DbCloseArea())

	nSeq++

	If nSeq <= 999999
		cRet := PadR(cGrp + StrZero(nSeq, 6), nTamCbase)
	EndIf

Return cRet

/*/{Protheus.doc} fTabSN1
    Retorna as tabelas fisicas da SN1 no escopo da unicidade do codigo do bem.
    A SN1 e exclusiva: cada empresa possui tabela propria e o RetSqlName resolve
    apenas pela empresa aberta. O parametro CMV_ATF001 lista as empresas do
    escopo (separadas por "/"), permitindo estender a unicidade a outras empresas
    (ex.: grupo 02) sem alteracao de codigo. Vazio = apenas a empresa corrente.
@type       static function
@author     Wanderley
@since      27/07/2026
@return     array, Nomes de tabela validos no banco
/*/
Static Function fTabSN1()
	Local aRet  := {}
	Local aEmp  := {}
	Local cEmps := AllTrim(SuperGetMV("CMV_ATF001", .F., "01"))
	Local cTab  := ""
	Local nI    := 0

	If !Empty(cEmps)
		aEmp := StrTokArr(cEmps, "/")
	Else
		aEmp := { cEmpAnt }
	EndIf

	For nI := 1 To Len(aEmp)
		cTab := "SN1" + AllTrim(aEmp[nI]) + "0"
		//Valida existencia para nao derrubar a query com ORA-00942
		If TCCanOpen(cTab) .And. AScan(aRet, {|x| x == cTab}) == 0
			AAdd(aRet, cTab)
		EndIf
	Next nI

	//Garante a empresa corrente na lista
	cTab := RetSqlName("SN1")
	If AScan(aRet, {|x| x == cTab}) == 0
		AAdd(aRet, cTab)
	EndIf

Return aRet

Static Function Abre_a_Query( cQuery, cAliasX, aParSql, _cMemo)
	Local nCtt
	Local __cRetQry as character

	cQuery  := ChangeQuery(cQuery)
	oExec := FWExecStatement():New(cQuery)
	For nCtt :=1 to Len( aParSql)
		If ValType(aParSql[nCtt]) == "A"
			oExec:SetIn( nCtt,aParSql[nCtt])
		ElseIf ValType(aParSql[nCtt]) == "C"
			oExec:SetString( nCtt,aParSql[nCtt])
		ElseIf ValType(aParSql[nCtt]) == "N"
			oExec:SetNumeric( nCtt,aParSql[nCtt])
		Endif
	Next
	__cRetQry := oExec:GetFixQuery()
	oExec:OpenAlias(@cAliasX,'300','120')
	oExec:Destroy()
	oExec := nil

	If ! Empty( _cMemo)
		MemoWrite( _cMemo, __cRetQry)
	Endif

Return Nil


/*/{Protheus.doc} F240CLA_Verif()
Verificar se o Bem pode sofrer a classificacao de acordo com regra especifica
@type       USER function
@author     RENATO B
@since      19/08/2026
@return     array, Nomes de tabela validos no banco
/*/
User Function F240CLA_Verif()
	Local _nOpca := 0

	// Chamado 001072 - O Bem em Construção (N1_SLBMCON) deixou de fazer parte da classificação (não é mais
	// gravado pela customização; fica para o Agrupamento de Bem em Construção padrão). A verificação que
	// condicionava a classificação a esse campo, com o aviso "Bem em Andamento, informar o Bem em Construção",
	// foi retirada: a classificação segue direto para a rotina padrão.
	_nOpca := AF240Class("SN1")

Return _nOpca

