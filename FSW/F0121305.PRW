#Include "Totvs.ch"

/* ----------------------------------------------------------------------
User Function C68ESTOR
Estorno controlado de operacoes do painel FEBA (xCADZI0/xResZI0).
MIT044/GAP019 (ID213) - Premissa 004: "A rotina xCADZI0 [...] devera
permitir o estorno controlado das operacoes realizadas a partir do
tratamento do retorno bancario [...] baixa manual, baixa originada
pelo retorno CNAB, geracao de RA, geracao ou vinculacao de credito/
NCC [...] impedir duplicidade de baixa, duplicidade de credito ou
inconsistencia contabil, e registrar LOG completo".

Opera sobre o titulo atualmente posicionado no alias ZI1 (mesmo
padrao ja usado por BXTIT/INCTIT neste fonte).

@param cTipoOp  "BAIXA_MAN" | "BAIXA_CNAB" | "RA" | "NCC"
@param cJustif  Justificativa do usuario (obrigatoria)
@return .T. se o estorno foi realizado com sucesso

@type   Function
@author Wanderley M Silva
@since  01/09/2026
@see    MIT044/GAP019 (ID213) - 3.10 - Estorno de operacoes no FEBA
@see    F0106102.PRW - mecanismos de referencia (FinA070 op.5, MaIntBxCR op.3)
---------------------------------------------------------------------- */
User Function C68ESTOR(cTipoOp, cJustif)
	Local lRet      := .F.
	Local lAbriuSE1 := .F.
	Local cStAnt    := ""

	If Empty(AllTrim(cJustif))
		MsgAlert("Justificativa obrigatória para o estorno.", "Estorno FEBA")
		Return .F.
	EndIf

	If Select("SE1") == 0
		ChkFile("SE1")
		lAbriuSE1 := .T.
	EndIf

	SE1->(DbSetOrder(1))

	If !SE1->(MsSeek(xFilial("SE1") + AllTrim(ZI1->ZI1_PREFIX) + AllTrim(ZI1->ZI1_NUM) + AllTrim(ZI1->ZI1_PARCEL)))
		MsgAlert("Título não localizado na SE1.", "Estorno FEBA")
		If lAbriuSE1
			SE1->(DbCloseArea())
		EndIf
		Return .F.
	EndIf

	// MIT044/ID213 - "impedir duplicidade de baixa, duplicidade de
	// credito ou inconsistencia contabil": nao permite estornar a
	// mesma operacao duas vezes para o mesmo titulo.
	If fJaEstornado(cTipoOp)
		MsgAlert("Esta operação já foi estornada anteriormente para este título.", "Estorno FEBA")
		If lAbriuSE1
			SE1->(DbCloseArea())
		EndIf
		Return .F.
	EndIf

	cStAnt := AllTrim(ZI1->ZI1_XCODST)

	Do Case
		Case cTipoOp == "BAIXA_MAN" .Or. cTipoOp == "BAIXA_CNAB"
			// Mesmo mecanismo para as duas origens (manual ou via retorno
			// CNAB) - ambas geram registro de baixa na SE5, revertido da
			// mesma forma.
			lRet := fEstornaBaixa()

		Case cTipoOp == "RA"
			lRet := fEstornaRA()

		Case cTipoOp == "NCC"
			lRet := fEstornaNCC()

		OtherWise
			MsgAlert("Tipo de operação inválido: " + cTipoOp, "Estorno FEBA")
			lRet := .F.

	EndCase

	If lRet
		fGravaLogEstorno(cTipoOp, cJustif, cStAnt)
	EndIf

	If lAbriuSE1
		SE1->(DbCloseArea())
	EndIf

Return lRet

/* ----------------------------------------------------------------------
Static Function fEstornaBaixa
Estorna a baixa (manual ou via CNAB) do titulo posicionado na SE1,
via FinA070 operacao 5 (Estornar Baixa) - mesmo mecanismo confirmado
no F0106102.PRW (fProcessa, _nTipo==1).
---------------------------------------------------------------------- */
Static Function fEstornaBaixa()
	Local lRet       := .T.
	Local nRecSE5    := 0
	Local lAbriuSE5  := .F.
	Local aBaixa     := {}

	If Select("SE5") == 0
		ChkFile("SE5")
		lAbriuSE5 := .T.
	EndIf

	nRecSE5 := fBuscaBaixa(SE1->E1_PREFIXO, SE1->E1_NUM, SE1->E1_PARCELA, SE1->E1_CLIENTE, SE1->E1_LOJA, SE1->E1_FILIAL)

	If nRecSE5 == 0

		MsgAlert("Não foi localizada baixa para este título - nada a estornar.", "Estorno FEBA")
		lRet := .F.

	Else

		SE5->(DbGoTo(nRecSE5))

		Private lMsErroAuto := .F.

		aBaixa := {	{"E1_PREFIXO"  ,SE1->E1_PREFIXO       ,Nil}, ;
					{"E1_NUM"      ,SE1->E1_NUM            ,Nil}, ;
					{"E1_PARCELA"  ,SE1->E1_PARCELA        ,Nil}, ;
					{"E1_TIPO"     ,SE1->E1_TIPO           ,Nil}, ;
					{"AUTMOTBX"    ,SE5->E5_MOTBX          ,Nil}, ;
					{"AUTBANCO"    ,SE5->E5_BANCO          ,Nil}, ;
					{"AUTAGENCIA"  ,SE5->E5_AGENCIA        ,Nil}, ;
					{"AUTCONTA"    ,SE5->E5_CONTA          ,Nil}, ;
					{"AUTDTBAIXA"  ,dDataBase              ,Nil}, ;
					{"AUTDTCREDITO",dDataBase              ,Nil}, ;
					{"AUTHIST"     ,"ESTORNO VIA PAINEL FEBA (xCADZI0)", Nil}, ;
					{"AUTJUROS"    ,0                      ,Nil,.T.}, ;
					{"AUTVALREC"   ,SE1->E1_VALOR          ,Nil}}

		MSExecAuto({|x,y| Fina070(x,y)}, aBaixa, 5)

		lRet := !lMsErroAuto

		If !lRet
			MsgAlert("Falha ao estornar a baixa. Consulte GetAutoGRLog().", "Estorno FEBA")
		EndIf

	EndIf

	If lAbriuSE5
		SE5->(DbCloseArea())
	EndIf

Return lRet

/* ----------------------------------------------------------------------
Static Function fBuscaBaixa
Localiza o RECNO da baixa (SE5) referente ao titulo informado. Mesmo
criterio do BUSBAIXA do F0106102.PRW.
---------------------------------------------------------------------- */
Static Function fBuscaBaixa(cPref, cNum, cParc, cCli, cLoja, cFilAux)
	Local cAlias := GetNextAlias()
	Local nRet   := 0

	BeginSQL Alias cAlias
		SELECT R_E_C_N_O_ AS RECSE5
		FROM %Table:SE5% SE5
		WHERE SE5.%NotDel%
		AND   SE5.E5_PREFIXO = %Exp:cPref%
		AND   SE5.E5_NUMERO  = %Exp:cNum%
		AND   SE5.E5_PARCELA = %Exp:cParc%
		AND   SE5.E5_CLIFOR  = %Exp:cCli%
		AND   SE5.E5_LOJA    = %Exp:cLoja%
		AND   SE5.E5_FILIAL  = %Exp:cFilAux%
		AND   SE5.E5_RECPAG  = 'R'
		AND   SE5.E5_TIPODOC <> 'VA'
		ORDER BY SE5.E5_DATA DESC
		FETCH FIRST 1 ROWS ONLY
	EndSQL

	(cAlias)->(DbGoTop())

	If (cAlias)->(!Eof())
		nRet := (cAlias)->RECSE5
	EndIf

	(cAlias)->(DbCloseArea())

Return nRet

/* ----------------------------------------------------------------------
Static Function fEstornaRA
Estorna a geracao de um titulo tipo RA (Recebimento Antecipado),
excluindo-o via FINA040 operacao 5. So permite quando o titulo ainda
nao teve nenhuma movimentacao (saldo == valor original), mesmo criterio
usado no filtro de "Exclusao de Titulos" do F0106102.PRW.
---------------------------------------------------------------------- */
Static Function fEstornaRA()
	Local lRet   := .T.
	Local aArray := {}

	If AllTrim(SE1->E1_TIPO) <> "RA"
		MsgAlert("O título posicionado não é do tipo RA.", "Estorno FEBA")
		Return .F.
	EndIf

	If SE1->E1_SALDO <> SE1->E1_VALOR
		MsgAlert("Este RA já possui movimentação (saldo diferente do valor original) - não pode ser excluído diretamente. Trate a movimentação antes de estornar.", "Estorno FEBA")
		Return .F.
	EndIf

	Private lMsErroAuto := .F.

	aArray := {	{"E1_FILIAL"  , SE1->E1_FILIAL   , Nil}, ;
				{"E1_PREFIXO" , SE1->E1_PREFIXO  , Nil}, ;
				{"E1_NUM"     , SE1->E1_NUM      , Nil}, ;
				{"E1_PARCELA" , SE1->E1_PARCELA  , Nil}, ;
				{"E1_TIPO"    , SE1->E1_TIPO     , Nil}, ;
				{"E1_NATUREZ" , SE1->E1_NATUREZ  , Nil}, ;
				{"E1_CLIENTE" , SE1->E1_CLIENTE  , Nil}, ;
				{"E1_LOJA"    , SE1->E1_LOJA     , Nil}, ;
				{"E1_EMISSAO" , SE1->E1_EMISSAO  , Nil}, ;
				{"E1_VENCTO"  , SE1->E1_VENCTO   , Nil}, ;
				{"E1_VENCREA" , SE1->E1_VENCREA  , Nil}, ;
				{"E1_VALOR"   , SE1->E1_VALOR    , Nil}}

	MsExecAuto({|x,y| FINA040(x,y)}, aArray, 5)

	lRet := !lMsErroAuto

	If !lRet
		MsgAlert("Falha ao excluir o RA. Consulte GetAutoGRLog().", "Estorno FEBA")
	EndIf

Return lRet

/* ----------------------------------------------------------------------
Static Function fEstornaNCC
Estorna a compensacao (vinculacao NCC x NF / RA x NF) do titulo
posicionado, via MaIntBxCR operacao 3 - mesmo mecanismo confirmado no
F0106102.PRW (ESTORCMP).
---------------------------------------------------------------------- */
Static Function fEstornaNCC()
	Local lRet      := .T.
	Local oMovements
	Local cIdComp   := ""
	Local aEstorno  := {}
	Local nRecSE5   := 0
	Local aSE1Rec   := {SE1->(Recno())}
	Local lAbriuSE5 := .F.

	If Select("SE5") == 0
		ChkFile("SE5")
		lAbriuSE5 := .T.
	EndIf

	nRecSE5 := fBuscaCompensacao(SE1->E1_PREFIXO + SE1->E1_NUM + SE1->E1_PARCELA + SE1->E1_TIPO + SE1->E1_LOJA, SE1->E1_FILIAL, SE1->E1_TIPO)

	If nRecSE5 == 0

		MsgAlert("Não foi localizada compensação vinculada a este título - nada a estornar.", "Estorno FEBA")
		lRet := .F.

	Else

		SE5->(DbGoTo(nRecSE5))

		If FindClass('totvs.protheus.backoffice.fin.movements.Movements')
			oMovements := totvs.protheus.backoffice.fin.movements.Movements():New()
			cIdComp    := oMovements:getIdComp(aSE1Rec[1], "R", SE5->E5_SEQ)
			oMovements:clear()
		EndIf

		If !Empty(cIdComp)
			AAdd(aEstorno, {"", "", cIdComp})
		Else
			AAdd(aEstorno, {SE5->E5_DOCUMEN, SE5->E5_SEQ})
		EndIf

		Begin Transaction

			If MaIntBxCR(3, aSE1Rec, , , , {.T.,.F.,.F.,.F.,.F.,.F.}, , aEstorno)
				lRet := .T.
			Else
				lRet := .F.
				DisarmTransaction()
				MsgAlert("Falha ao estornar a compensação.", "Estorno FEBA")
			EndIf

		End Transaction

	EndIf

	If lAbriuSE5
		SE5->(DbCloseArea())
	EndIf

Return lRet

/* ----------------------------------------------------------------------
Static Function fBuscaCompensacao
Localiza o RECNO do registro de compensacao (SE5, E5_MOTBX='CMP') mais
recente vinculado ao "documento" do titulo informado. Preserva as
mesmas protecoes anti-duplicidade do getDocumen original (F0106102):
ignora historico ja marcado como CANCEL./ESTORNO, e ignora sequencias
que ja tenham contrapartida de pagamento (E5_RECPAG='P').
---------------------------------------------------------------------- */
Static Function fBuscaCompensacao(cDocSE1, cFilAux, cTipo)
	Local cAlias := GetNextAlias()
	Local nRet   := 0

	BeginSQL Alias cAlias
		SELECT SE5.R_E_C_N_O_ AS RECSE5
		FROM %Table:SE5% SE5
		WHERE SE5.%NotDel%
		AND   SE5.E5_DOCUMEN  = %Exp:cDocSE1%
		AND   SE5.E5_TIPO    <> %Exp:cTipo%
		AND   SE5.E5_FILIAL   = %Exp:cFilAux%
		AND   SE5.E5_MOTBX    = 'CMP'
		AND   SE5.E5_TIPODOC  = 'CP'
		AND   SE5.E5_RECPAG   = 'R'
		AND   NOT REGEXP_LIKE(SE5.E5_HISTOR, 'CANCEL.|ESTORNO', 'i')
		AND   SE5.E5_SEQ NOT IN (
		          SELECT S5.E5_SEQ FROM %Table:SE5% S5
		          WHERE S5.E5_FILIAL  = %Exp:cFilAux%
		          AND   S5.E5_DOCUMEN = %Exp:cDocSE1%
		          AND   S5.E5_RECPAG  = 'P'
		          AND   S5.%NotDel%
		      )
		ORDER BY SE5.E5_DATA DESC
		FETCH FIRST 1 ROWS ONLY
	EndSQL

	(cAlias)->(DbGoTop())

	If (cAlias)->(!Eof())
		nRet := (cAlias)->RECSE5
	EndIf

	(cAlias)->(DbCloseArea())

Return nRet

/* ----------------------------------------------------------------------
Static Function fJaEstornado
Verifica no Z20_LOG do titulo se ja existe um registro de estorno do
mesmo tipo de operacao (cTipoOp), para impedir duplicidade.
---------------------------------------------------------------------- */
Static Function fJaEstornado(cTipoOp)
	Local lRet      := .F.
	Local lAbriuZ20 := .F.

	If Select("Z20") == 0
		ChkFile("Z20")
		lAbriuZ20 := .T.
	EndIf

	Z20->(DbSetOrder(1)) // Z20_FILIAL+Z20_TITULO

	If Z20->(MsSeek(xFilial("Z20") + SE1->E1_NUM))
		While Z20->(!Eof()) .And. Z20->Z20_FILIAL == xFilial("Z20") .And. Z20->Z20_TITULO == SE1->E1_NUM
			If Z20->Z20_PARCEL == SE1->E1_PARCELA .And. Z20->Z20_PREFIX == SE1->E1_PREFIXO .And. Z20->Z20_TIPO == SE1->E1_TIPO
				lRet := ("ESTORNO [" + cTipoOp + "]" $ Z20->Z20_LOG)
				Exit
			EndIf
			Z20->(DbSkip())
		EndDo
	EndIf

	If lAbriuZ20
		Z20->(DbCloseArea())
	EndIf

Return lRet

/* ----------------------------------------------------------------------
Static Function fGravaLogEstorno
Grava o log estruturado do estorno na Z20 (MIT044/ID213: operacao
original, titulo, arquivo de retorno, usuario, data/hora, justificativa,
status anterior/novo, reflexos) e reflete o novo status no ZI1_XCODST
do painel FEBA (volta para "0 - Entrada Confirmada", reabrindo o
titulo para nova tratativa).
---------------------------------------------------------------------- */
Static Function fGravaLogEstorno(cTipoOp, cJustif, cStAnt)
	Local lAbriuZ20 := .F.
	Local cNovoSt   := "0"
	Local cArqCnab  := ""

	If Select("Z20") == 0
		ChkFile("Z20")
		lAbriuZ20 := .T.
	EndIf

	Z20->(DbSetOrder(1))

	If Z20->(MsSeek(xFilial("Z20") + SE1->E1_NUM))
		While Z20->(!Eof()) .And. Z20->Z20_FILIAL == xFilial("Z20") .And. Z20->Z20_TITULO == SE1->E1_NUM
			If Z20->Z20_PARCEL == SE1->E1_PARCELA .And. Z20->Z20_PREFIX == SE1->E1_PREFIXO .And. Z20->Z20_TIPO == SE1->E1_TIPO

				cArqCnab := AllTrim(Z20->Z20_ARQCNA)

				RecLock("Z20", .F.)
					Z20->Z20_LOG := AllTrim(Z20->Z20_LOG) + CRLF + ;
						"ESTORNO [" + cTipoOp + "] - título " + AllTrim(SE1->E1_NUM) + "/" + AllTrim(SE1->E1_PARCELA) + CRLF + ;
						"  Arquivo de retorno: " + cArqCnab + CRLF + ;
						"  Usuário: " + AllTrim(cUserName) + " em " + DtoC(Date()) + " " + Time() + CRLF + ;
						"  Justificativa: " + AllTrim(cJustif) + CRLF + ;
						"  Status anterior: " + cStAnt + " -> Status novo: " + cNovoSt + CRLF + ;
						"  Reflexo: título reaberto para nova tratativa (baixa/compensação/RA revertido)."
					Z20->Z20_STATUS := cNovoSt
				Z20->(MsUnLock())

				Exit
			EndIf
			Z20->(DbSkip())
		EndDo
	EndIf

	// Reflete no painel FEBA (ZI1) - titulo posicionado
	If Select("ZI1") > 0
		RecLock("ZI1", .F.)
			ZI1->ZI1_XCODST := cNovoSt
		ZI1->(MsUnLock())
	EndIf

	If lAbriuZ20
		Z20->(DbCloseArea())
	EndIf

Return
