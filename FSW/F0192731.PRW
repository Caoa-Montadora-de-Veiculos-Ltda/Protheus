#Include "Totvs.ch"

#DEFINE PAR_ATIVA  "FS_TSCATV"
#DEFINE PAR_MOTCP  "FS_C019271"
#DEFINE PAR_MOTCR  "FS_C019272"
#DEFINE PFX_CP     "GCP"
#DEFINE PFX_CR     "GCR"

// posições do array de origens
#DEFINE O_REC    1
#DEFINE O_USAR   2
#DEFINE O_MOT    3
#DEFINE O_SALDO  4
#DEFINE O_ORDEM  5
#DEFINE O_FIL    6
#DEFINE O_PREF   7
#DEFINE O_NUM    8
#DEFINE O_PARC   9
#DEFINE O_TIPO   10
#DEFINE O_CLIFOR 11
#DEFINE O_LOJA   12
#DEFINE O_NOME   13
#DEFINE O_EMIS   14
#DEFINE O_LEFT   15
#DEFINE O_FORMA  16

// posições do array de destinos
#DEFINE D_FIL    1
#DEFINE D_CLIFOR 2
#DEFINE D_LOJA   3
#DEFINE D_NAT    4
#DEFINE D_TIPO   5
#DEFINE D_TPCAOA 6
#DEFINE D_VENC   7
#DEFINE D_VALOR  8
#DEFINE D_NOME   9
#DEFINE D_PREF   10
#DEFINE D_NUM    11
#DEFINE D_PARC   12
#DEFINE D_REC    13

// posições do array de pernas
#DEFINE L_PERNA  1
#DEFINE L_TPMOV  2
#DEFINE L_ORI    3
#DEFINE L_DES    4
#DEFINE L_VALOR  5
#DEFINE L_MOT    6
#DEFINE L_HIST   7
#DEFINE L_SEQBX  8
#DEFINE L_IDORIG 9

Static aTSCNomes := {}

/*/{Protheus.doc} F0192731
Transferência de Saldos entre Carteiras (TSC) - motor de geração, sem tela. Chamado 001054 (MIT031, cenário 246).
Recebe a operação montada pela tela (F0192730) ou pela bancada de teste e grava, em uma única transação:
os títulos de destino (FINA050 no Gerar CP, FINA040 no Gerar CR), uma baixa por perna em cada origem (FINA070 no
Gerar CP, FINA080 no Gerar CR) com o motivo do SX6 (FS_C019271/FS_C019272), a baixa adicional pelo motivo escolhido e
o vínculo nas tabelas ZT1 (transferência), ZT2 (destinos) e ZT3 (pernas, com E5_SEQ e E5_IDORIG da baixa).
Qualquer falha desfaz a operação inteira. Depois do commit confere de novo e só então envia os avisos DealerNet.
@type user function
@author Joni (TOTVS)
@since 09/12/2026
@version 12.1.2510
@param oOper, JsonObject, {"modal": "P"|"R", "hist": "", "origens": [{"rec", "usar", "motivo"}],
                           "destinos": [{"filial", "clifor", "loja", "natureza", "tipo", "tpcaoa", "vencto" (AAAAMMDD), "valor"}]}
@return JsonObject, {"ok", "id", "msg", "destinos": [...], "pernas": [...]}
/*/
User Function F0192731(oOper)
	Local oRet      := JsonObject():New()
	Local lCP       := .F.
	Local cMotTr    := ""
	Local aOri      := {}
	Local aDes      := {}
	Local aLeg      := {}
	Local cErro     := ""
	Local cId       := ""
	Local cHist     := ""
	Local cFilBkp   := cFilAnt
	Local lOk       := .T.
	Local aTrava    := {}
	Local nI        := 0
	Local aDestRet  := {}
	Local aLegRet   := {}
	Local oItem     := Nil
	Local cAlOri    := ""
	Local nTot      := {0, 0, 0, 0, 0} // saldo, utilizado, transferido, baixa adicional, em aberto

	Private lMsErroAuto    := .F.
	Private lMsHelpAuto    := .T.
	Private lAutoErrNoFile := .T.
	Private _aTSCDeal      := {}   // avisos DealerNet guardados pelos PEs durante a transação (R1)

	oRet["ok"]  := .F.
	oRet["id"]  := ""
	oRet["msg"] := ""

	If !SuperGetMV(PAR_ATIVA, .F., .F.)
		oRet["msg"] := "Transferência de Saldos entre Carteiras desligada (parâmetro " + PAR_ATIVA + ")."
		Return oRet
	EndIf
	If !FWAliasInDic("ZT1") .Or. !FWAliasInDic("ZT2") .Or. !FWAliasInDic("ZT3")
		oRet["msg"] := "Tabelas da TSC (ZT1, ZT2, ZT3) não estão no dicionário. Aplique o UPD do chamado 001054."
		Return oRet
	EndIf

	lCP    := oOper["modal"] == "P"
	cAlOri := Iif(lCP, "SE1", "SE2")
	cHist  := Iif(oOper["hist"] == Nil, "", AllTrim(oOper["hist"]))

	// 1. motivo da transferência (SX6, sem assumir DAC)
	cMotTr := U_F0192737(Iif(lCP, PAR_MOTCP, PAR_MOTCR), @cErro)

	// 2. origens e destinos relidos do banco e revalidados
	If Empty(cErro)
		cErro := fLeOri(oOper, lCP, @aOri, cMotTr)
	EndIf
	If Empty(cErro)
		cErro := fLeDes(oOper, lCP, @aDes)
	EndIf
	If Empty(cErro)
		cErro := fConfere(aOri, aDes)
	EndIf

	// 3. distribuição determinística e pernas
	If Empty(cErro)
		aLeg := fDistrib(@aOri, aDes, lCP, cMotTr)
		If Len(aLeg) == 0
			cErro := "Não há valores a transferir."
		EndIf
	EndIf

	// simulação (conferência da tela): devolve as pernas sem gravar nada
	If Empty(cErro) .And. ValType(oOper["simular"]) == "L" .And. oOper["simular"]
		Return fRetSim(aOri, aDes, aLeg)
	EndIf

	// 4. trava das origens (sem esperar): não conseguiu, não começa
	If Empty(cErro)
		For nI := 1 To Len(aOri)
			(cAlOri)->(DbGoTo(aOri[nI][O_REC]))
			If (cAlOri)->(SimpleLock())
				aAdd(aTrava, aOri[nI][O_REC])
			Else
				cErro := "O título " + fTitTxt(aOri[nI]) + " está em uso por outro usuário. Tente novamente."
				Exit
			EndIf
		Next nI
	EndIf

	If !Empty(cErro)
		fDestrava(cAlOri, aTrava)
		oRet["msg"] := cErro
		Return oRet
	EndIf

	// 5. gravação: uma transação para a operação inteira
	BEGIN TRANSACTION

		cId := fProxId(@cErro)
		lOk := !Empty(cId)

		For nI := 1 To Len(aDes)
			If !lOk
				Exit
			EndIf
			lOk := fIncDes(lCP, @aDes[nI], cId, nI, cHist, @cErro)
		Next nI

		For nI := 1 To Len(aLeg)
			If !lOk
				Exit
			EndIf
			aLeg[nI][L_HIST] := fHistBx(aLeg[nI], cHist, cId, lCP)
			lOk := fBaixa(lCP, aOri[aLeg[nI][L_ORI]], @aLeg[nI], @cErro)
		Next nI

		If lOk
			lOk := fGrvZT(lCP, cId, cHist, aOri, aDes, aLeg, @nTot, @cErro)
		EndIf

		If lOk
			lOk := fConfPos(lCP, aOri, aDes, aLeg, @cErro)
		EndIf

		If !lOk
			DisarmTransaction()
		EndIf

	END TRANSACTION

	cFilAnt := cFilBkp
	fLibNum()
	fDestrava(cAlOri, aTrava)

	If !lOk
		oRet["msg"] := "Transferência não gravada. Nenhum título foi gerado ou baixado." + CRLF + cErro
		Return oRet
	EndIf

	// 6. conferência depois do commit; divergência = integridade não confirmada (bloqueia cancelamento)
	cErro := ""
	ZT1->(DbSetOrder(1))
	If !ZT1->(DbSeek(xFilial("ZT1") + cId))
		oRet["msg"] := "Transferência não gravada: a operação foi desfeita pela rotina padrão durante a gravação. " + ;
		               "Nenhum título foi gerado ou baixado. Confira os títulos e tente novamente."
		Return oRet
	EndIf
	If !fConfPos(lCP, aOri, aDes, aLeg, @cErro)
		ZT1->(DbSetOrder(1))
		If ZT1->(DbSeek(xFilial("ZT1") + cId))
			RecLock("ZT1", .F.)
			ZT1->ZT1_STATUS := "I"
			ZT1->(MsUnlock())
		EndIf
		oRet["msg"] := "Transferência " + cId + " gravada, mas a conferência posterior divergiu: " + cErro + ;
		               " A transferência ficou como 'Integridade não confirmada' e não pode ser cancelada pela TSC."
	EndIf

	// 7. eventos externos adiados (DealerNet) só depois do commit conferido
	If Empty(cErro)
		fDealer()
	EndIf

	For nI := 1 To Len(aDes)
		oItem := JsonObject():New()
		oItem["seq"]    := StrZero(nI, 3)
		oItem["filial"] := aDes[nI][D_FIL]
		oItem["chave"]  := aDes[nI][D_PREF] + aDes[nI][D_NUM] + aDes[nI][D_PARC] + aDes[nI][D_TIPO]
		oItem["clifor"] := aDes[nI][D_CLIFOR] + "/" + aDes[nI][D_LOJA]
		oItem["valor"]  := aDes[nI][D_VALOR]
		oItem["rec"]    := aDes[nI][D_REC]
		aAdd(aDestRet, oItem)
	Next nI
	For nI := 1 To Len(aLeg)
		oItem := JsonObject():New()
		oItem["perna"]  := aLeg[nI][L_PERNA]
		oItem["tpmov"]  := aLeg[nI][L_TPMOV]
		oItem["origem"] := fTitTxt(aOri[aLeg[nI][L_ORI]])
		oItem["recori"] := aOri[aLeg[nI][L_ORI]][O_REC]
		oItem["destino"]:= Iif(aLeg[nI][L_DES] > 0, StrZero(aLeg[nI][L_DES], 3), "")
		oItem["valor"]  := aLeg[nI][L_VALOR]
		oItem["motivo"] := aLeg[nI][L_MOT]
		oItem["seqbx"]  := aLeg[nI][L_SEQBX]
		oItem["hist"]   := aLeg[nI][L_HIST]
		aAdd(aLegRet, oItem)
	Next nI

	oRet["ok"]       := .T.
	oRet["id"]       := cId
	oRet["destinos"] := aDestRet
	oRet["pernas"]   := aLegRet
	oRet["totais"]   := {nTot[1], nTot[2], nTot[3], nTot[4], nTot[5]}
	If Empty(oRet["msg"])
		oRet["msg"] := "Transferência " + cId + " gravada: " + cValToChar(Len(aOri)) + " origem(ns), " + ;
		               cValToChar(Len(aDes)) + " destino(s), " + cValToChar(Len(aLeg)) + " perna(s)."
	EndIf

Return oRet

/*/{Protheus.doc} F0192737
Motivo de baixa lido do parâmetro (FS_C019271 / FS_C019272) e conferido na F7G. Sem conteúdo ou não cadastrado:
devolve vazio e a mensagem (não assume DAC, conforme a MIT).
@type user function
@author Joni (TOTVS)
@since 09/12/2026
@param cParam, Character, nome do parâmetro
@param cErro, Character, mensagem (por referência)
@return Character, sigla do motivo
/*/
User Function F0192737(cParam, cErro)
	Local cMot := AllTrim(SuperGetMV(cParam, .F., ""))

	If Empty(cMot)
		cErro := "Parâmetro " + cParam + " sem conteúdo: informe a sigla do motivo de baixa da transferência."
		Return ""
	EndIf
	cMot := PadR(cMot, TamSX3("F7G_SIGLA")[1])
	F7G->(DbSetOrder(1))
	If !F7G->(DbSeek(xFilial("F7G") + cMot))
		cErro := "Motivo de baixa " + AllTrim(cMot) + " do parâmetro " + cParam + " não cadastrado (Motivos de Baixa)."
		Return ""
	EndIf

Return cMot

// Lê as origens do banco, posiciona e revalida (saldo, forma/tipo, workflow, borderô, motivo)
Static Function fLeOri(oOper, lCP, aOri, cMotTr)
	Local aIn     := oOper["origens"]
	Local cAlias  := Iif(lCP, "SE1", "SE2")
	Local cErro   := ""
	Local nI      := 0
	Local nUsar   := 0
	Local cMot    := ""
	Local cPfx    := Iif(lCP, "E1_", "E2_")
	Local cOrdem  := ""

	If ValType(aIn) <> "A" .Or. Len(aIn) == 0
		Return "Selecione ao menos um título de origem."
	EndIf

	For nI := 1 To Len(aIn)
		(cAlias)->(DbGoTo(aIn[nI]["rec"]))
		If (cAlias)->(Eof()) .Or. (cAlias)->(Deleted())
			Return "Título de origem não encontrado (registro " + cValToChar(aIn[nI]["rec"]) + ")."
		EndIf
		cErro := U_F0192738(lCP)
		If !Empty(cErro)
			Return fTitPos(lCP) + ": " + cErro
		EndIf

		nUsar := Round(aIn[nI]["usar"], 2)
		cMot  := Iif(aIn[nI]["motivo"] == Nil, "", AllTrim(aIn[nI]["motivo"]))

		If nUsar <= 0
			Return fTitPos(lCP) + ": saldo a utilizar deve ser maior que zero."
		EndIf
		If nUsar > Round((cAlias)->&(cPfx + "SALDO"), 2)
			Return fTitPos(lCP) + ": saldo a utilizar maior que o saldo atual (" + fVal((cAlias)->&(cPfx + "SALDO")) + ")."
		EndIf
		If nUsar == Round((cAlias)->&(cPfx + "SALDO"), 2)
			cMot := "" // sem diferença não há tratamento
		ElseIf !Empty(cMot)
			cErro := fVldMot(cMot, lCP, cMotTr)
			If !Empty(cErro)
				Return fTitPos(lCP) + ": " + cErro
			EndIf
		EndIf

		// ordem: emissão mais antiga e, no empate, a chave completa
		If lCP
			cOrdem := DToS(SE1->E1_EMISSAO) + SE1->(E1_FILIAL + E1_PREFIXO + E1_NUM + E1_PARCELA + E1_TIPO + E1_CLIENTE + E1_LOJA)
			aAdd(aOri, {SE1->(Recno()), nUsar, PadR(cMot, TamSX3("F7G_SIGLA")[1]), Round(SE1->E1_SALDO, 2), cOrdem, ;
			            SE1->E1_FILIAL, SE1->E1_PREFIXO, SE1->E1_NUM, SE1->E1_PARCELA, SE1->E1_TIPO, SE1->E1_CLIENTE, ;
			            SE1->E1_LOJA, fNomePart(.T., SE1->E1_CLIENTE, SE1->E1_LOJA, SE1->E1_NOMCLI), SE1->E1_EMISSAO, nUsar, ;
			            Iif(SE1->(FieldPos("E1_XFORMA")) > 0, SE1->E1_XFORMA, "")})
		Else
			cOrdem := DToS(SE2->E2_EMISSAO) + SE2->(E2_FILIAL + E2_PREFIXO + E2_NUM + E2_PARCELA + E2_TIPO + E2_FORNECE + E2_LOJA)
			aAdd(aOri, {SE2->(Recno()), nUsar, PadR(cMot, TamSX3("F7G_SIGLA")[1]), Round(SE2->E2_SALDO, 2), cOrdem, ;
			            SE2->E2_FILIAL, SE2->E2_PREFIXO, SE2->E2_NUM, SE2->E2_PARCELA, SE2->E2_TIPO, SE2->E2_FORNECE, ;
			            SE2->E2_LOJA, fNomePart(.F., SE2->E2_FORNECE, SE2->E2_LOJA, SE2->E2_NOMFOR), SE2->E2_EMISSAO, nUsar, ;
			            SE2->E2_TIPO})
		EndIf
		If aScan(aOri, {|x| x[O_REC] == aOri[Len(aOri)][O_REC]}) < Len(aOri)
			Return fTitPos(lCP) + ": título informado mais de uma vez."
		EndIf
	Next nI

	aSort(aOri, , , {|x, y| x[O_ORDEM] < y[O_ORDEM]})

Return ""

/*/{Protheus.doc} F0192738
Elegibilidade do título de origem posicionado (SE1 no Gerar CP, SE2 no Gerar CR). Usada na pesquisa, na seleção
e na revalidação da confirmação.
@type user function
@author Joni (TOTVS)
@since 09/12/2026
@param lCP, Logical, .T. = Gerar CP (origem SE1); .F. = Gerar CR (origem SE2)
@return Character, vazio se elegível; senão o motivo
/*/
User Function F0192738(lCP)
	Local cTipos := ""
	Local cRet   := ""

	If lCP
		cTipos := AllTrim(GetMV("ES_TIPOSCR", .F., "ACS;DPC;"))
		If SE1->(FieldPos("E1_XFORMA")) == 0 .Or. Empty(SE1->E1_XFORMA) .Or. !(AllTrim(SE1->E1_XFORMA) $ cTipos)
			cRet := "forma " + Iif(SE1->(FieldPos("E1_XFORMA")) > 0, AllTrim(SE1->E1_XFORMA), "") + " não permitida (ES_TIPOSCR: " + cTipos + ")"
		ElseIf SE1->(FieldPos("E1_XSTAPRO")) > 0 .And. SE1->E1_XSTAPRO == "P"
			cRet := "título em alçada de aprovação"
		ElseIf SE1->E1_SALDO <= 0
			cRet := "título sem saldo"
		ElseIf !Empty(SE1->E1_NUMBOR)
			cRet := "título em borderô " + AllTrim(SE1->E1_NUMBOR)
		ElseIf SE1->E1_MOEDA <> 1
			cRet := "título em moeda estrangeira"
		ElseIf SE1->E1_TIPO $ fMV("MVABATIM") .Or. SE1->E1_TIPO $ fMV("MVPROVIS")
			cRet := "tipo " + AllTrim(SE1->E1_TIPO) + " não pode ser origem"
		EndIf
	Else
		cTipos := AllTrim(SuperGetMV("FS_TSCFCP", .F., "*"))
		If SE2->(FieldPos("E2_XSTAPRO")) > 0 .And. SE2->E2_XSTAPRO == "P"
			cRet := "título em alçada de aprovação"
		ElseIf SE2->E2_SALDO <= 0
			cRet := "título sem saldo"
		ElseIf !Empty(SE2->E2_NUMBOR)
			cRet := "título em borderô " + AllTrim(SE2->E2_NUMBOR)
		ElseIf SE2->E2_MOEDA <> 1
			cRet := "título em moeda estrangeira"
		ElseIf SE2->E2_TIPO $ fMV("MVABATIM") .Or. SE2->E2_TIPO $ fMV("MVPROVIS") .Or. SE2->E2_TIPO $ fMV("MVPAGANT") + "|" + fMV("MV_CPNEG")
			cRet := "tipo " + AllTrim(SE2->E2_TIPO) + " não pode ser origem"
		ElseIf !(cTipos == "*" .Or. Empty(cTipos)) .And. !(AllTrim(SE2->E2_TIPO) $ cTipos)
			cRet := "tipo " + AllTrim(SE2->E2_TIPO) + " não permitido (FS_TSCFCP: " + cTipos + ")"
		EndIf
	EndIf

Return cRet

// Motivo de baixa adicional: Exibir na TSC = S, carteira da origem (ou A), sem movimento bancário, não é o motivo GCP/GCR
Static Function fVldMot(cMot, lCP, cMotTr)
	F7G->(DbSetOrder(1))
	If !F7G->(DbSeek(xFilial("F7G") + PadR(cMot, TamSX3("F7G_SIGLA")[1])))
		Return "motivo de baixa " + AllTrim(cMot) + " não cadastrado"
	EndIf
	If F7G->(FieldPos("F7G_XTSC")) == 0 .Or. F7G->F7G_XTSC <> "S"
		Return "motivo " + AllTrim(cMot) + " não está habilitado para a TSC (Exibir na TSC = Sim)"
	EndIf
	If !(F7G->F7G_CART $ Iif(lCP, "RA", "PA"))
		Return "motivo " + AllTrim(cMot) + " não é da carteira " + Iif(lCP, "a receber", "a pagar")
	EndIf
	If F7G->F7G_MOVBCO <> "N"
		Return "motivo " + AllTrim(cMot) + " gera movimento bancário"
	EndIf
	If AllTrim(cMot) == AllTrim(cMotTr)
		Return "motivo " + AllTrim(cMot) + " é o motivo da transferência"
	EndIf
Return ""

/*/{Protheus.doc} F0192739
Motivos de baixa elegíveis para a baixa adicional (coluna Tratamento / motivo), lidos da F7G.
@type user function
@author Joni (TOTVS)
@since 09/12/2026
@param lCP, Logical, .T. = origem a receber
@return Array, {{sigla, descrição}}
/*/
User Function F0192739(lCP)
	Local aRet   := {}
	Local cErro  := ""
	Local cMotTr := U_F0192737(Iif(lCP, PAR_MOTCP, PAR_MOTCR), @cErro)

	If F7G->(FieldPos("F7G_XTSC")) == 0
		Return aRet
	EndIf
	F7G->(DbSetOrder(1))
	F7G->(DbSeek(xFilial("F7G")))
	While F7G->(!Eof()) .And. F7G->F7G_FILIAL == xFilial("F7G")
		If Empty(fVldMot(F7G->F7G_SIGLA, lCP, cMotTr))
			aAdd(aRet, {F7G->F7G_SIGLA, AllTrim(F7G->F7G_DESCRI)})
		EndIf
		F7G->(DbSkip())
	EndDo
Return aRet

// Lê e valida os destinos
Static Function fLeDes(oOper, lCP, aDes)
	Local aIn    := oOper["destinos"]
	Local nI     := 0
	Local cFil   := ""
	Local cCF    := ""
	Local cLj    := ""
	Local cNat   := ""
	Local cTipo  := ""
	Local cTpC   := ""
	Local dVenc  := CToD("")
	Local nVal   := 0
	Local cLin   := ""
	Local cNome  := ""
	Local aFil   := U_F0192740()
	Local cBkp   := cFilAnt

	If ValType(aIn) <> "A" .Or. Len(aIn) == 0
		Return "Informe ao menos um título de destino."
	EndIf
	If Len(aIn) > 999
		Return "Limite de 999 destinos por operação."
	EndIf

	For nI := 1 To Len(aIn)
		cLin  := "Destino " + cValToChar(nI) + ": "
		cFil  := PadR(Iif(aIn[nI]["filial"] == Nil, cFilAnt, aIn[nI]["filial"]), Len(cFilAnt))
		cCF   := PadR(Iif(aIn[nI]["clifor"] == Nil, "", aIn[nI]["clifor"]), TamSX3(Iif(lCP, "E2_FORNECE", "E1_CLIENTE"))[1])
		cLj   := PadR(Iif(aIn[nI]["loja"] == Nil, "", aIn[nI]["loja"]), TamSX3(Iif(lCP, "E2_LOJA", "E1_LOJA"))[1])
		cNat  := PadR(Iif(aIn[nI]["natureza"] == Nil, "", aIn[nI]["natureza"]), TamSX3("ED_CODIGO")[1])
		cTipo := PadR(Iif(aIn[nI]["tipo"] == Nil, "", aIn[nI]["tipo"]), TamSX3("E1_TIPO")[1])
		cTpC  := Iif(aIn[nI]["tpcaoa"] == Nil, "", aIn[nI]["tpcaoa"])
		dVenc := Iif(aIn[nI]["vencto"] == Nil, CToD(""), SToD(aIn[nI]["vencto"]))
		nVal  := Round(Iif(aIn[nI]["valor"] == Nil, 0, aIn[nI]["valor"]), 2)

		If aScan(aFil, {|x| x[1] == cFil}) == 0
			Return cLin + "filial " + AllTrim(cFil) + " não autorizada ou de outra empresa."
		EndIf
		cFilAnt := cFil
		If Empty(cCF) .Or. Empty(cLj)
			cFilAnt := cBkp
			Return cLin + Iif(lCP, "fornecedor", "cliente") + " e loja são obrigatórios."
		EndIf
		If lCP
			SA2->(DbSetOrder(1))
			If !SA2->(DbSeek(xFilial("SA2") + cCF + cLj))
				cFilAnt := cBkp
				Return cLin + "fornecedor " + AllTrim(cCF) + "/" + AllTrim(cLj) + " não cadastrado."
			EndIf
			If SA2->(FieldPos("A2_MSBLQL")) > 0 .And. SA2->A2_MSBLQL == "1"
				cFilAnt := cBkp
				Return cLin + "fornecedor " + AllTrim(cCF) + "/" + AllTrim(cLj) + " bloqueado."
			EndIf
			cNome := AllTrim(SA2->A2_NOME)
		Else
			SA1->(DbSetOrder(1))
			If !SA1->(DbSeek(xFilial("SA1") + cCF + cLj))
				cFilAnt := cBkp
				Return cLin + "cliente " + AllTrim(cCF) + "/" + AllTrim(cLj) + " não cadastrado."
			EndIf
			If SA1->(FieldPos("A1_MSBLQL")) > 0 .And. SA1->A1_MSBLQL == "1"
				cFilAnt := cBkp
				Return cLin + "cliente " + AllTrim(cCF) + "/" + AllTrim(cLj) + " bloqueado."
			EndIf
			cNome := AllTrim(SA1->A1_NOME)
		EndIf
		SED->(DbSetOrder(1))
		If Empty(cNat) .Or. !SED->(DbSeek(xFilial("SED") + cNat))
			cFilAnt := cBkp
			Return cLin + "natureza " + AllTrim(cNat) + " não cadastrada."
		EndIf
		If SED->(FieldPos("ED_MSBLQL")) > 0 .And. SED->ED_MSBLQL == "1"
			cFilAnt := cBkp
			Return cLin + "natureza " + AllTrim(cNat) + " bloqueada."
		EndIf
		If Empty(cTipo) .Or. !fTipoOk(cTipo, lCP)
			cFilAnt := cBkp
			Return cLin + "tipo de título " + AllTrim(cTipo) + " inválido para a carteira de destino."
		EndIf
		If lCP .And. !Empty(cTpC) .And. FWAliasInDic("ZE8")
			ZE8->(DbSetOrder(1))
			If !ZE8->(DbSeek(xFilial("ZE8") + PadR(cTpC, 3)))
				cFilAnt := cBkp
				Return cLin + "Tipo CAOA " + AllTrim(cTpC) + " não cadastrado."
			EndIf
		EndIf
		cFilAnt := cBkp
		If Empty(dVenc)
			Return cLin + "vencimento é obrigatório."
		EndIf
		If dVenc < dDataBase
			Return cLin + "vencimento anterior à data-base (" + DToC(dDataBase) + ")."
		EndIf
		If nVal <= 0
			Return cLin + "valor deve ser maior que zero."
		EndIf
		aAdd(aDes, {cFil, cCF, cLj, cNat, cTipo, cTpC, dVenc, nVal, cNome, "", "", "", 0})
	Next nI

Return ""

// Tipo de título válido (SX5 tabela 05) e coerente com a carteira de destino
Static Function fTipoOk(cTipo, lCP)
	Local lRet := .T.
	SX5->(DbSetOrder(1))
	If !SX5->(DbSeek(xFilial("SX5") + "05" + cTipo))
		lRet := .F.
	ElseIf cTipo $ fMV("MVABATIM") .Or. cTipo $ fMV("MVPROVIS")
		lRet := .F.
	ElseIf lCP .And. (cTipo $ fMV("MVPAGANT") + "|" + fMV("MV_CPNEG"))
		lRet := .F.
	ElseIf !lCP .And. cTipo $ fMV("MVRECANT")
		// NCC (MV_CRNEG) é permitida: é o tipo do Gera CR atual (FS_TSCTCR)
		lRet := .F.
	EndIf
Return lRet

// A distribuir = 0,00 exato (centavos)
Static Function fConfere(aOri, aDes)
	Local nUsar := 0
	Local nDes  := 0
	Local nI    := 0
	For nI := 1 To Len(aOri)
		nUsar += aOri[nI][O_USAR]
	Next nI
	For nI := 1 To Len(aDes)
		nDes += aDes[nI][D_VALOR]
	Next nI
	If Round(nUsar, 2) <> Round(nDes, 2)
		Return "A distribuir diferente de zero: selecionado " + fVal(nUsar) + ", destinos " + fVal(nDes) + ;
		       " (diferença " + fVal(nUsar - nDes) + "). Não é permitida sobra ou excesso, nem de um centavo."
	EndIf
Return ""

/*/{Protheus.doc} fDistrib
Distribuição determinística: para cada destino (ordem de inclusão), consome as origens na ordem de emissão e chave.
Pernas de transferência numeradas por origem e, dentro dela, por destino; depois as de baixa adicional.
/*/
Static Function fDistrib(aOri, aDes, lCP, cMotTr)
	Local aMat  := Array(Len(aOri), Len(aDes))
	Local aLeg  := {}
	Local nI    := 0
	Local nJ    := 0
	Local nNeed := 0
	Local nAmt  := 0
	Local nSeq  := 0
	Local nDif  := 0

	For nI := 1 To Len(aOri)
		aFill(aMat[nI], 0)
		aOri[nI][O_LEFT] := aOri[nI][O_USAR]
	Next nI

	For nJ := 1 To Len(aDes)
		nNeed := aDes[nJ][D_VALOR]
		For nI := 1 To Len(aOri)
			nAmt := Round(Min(nNeed, Max(0, aOri[nI][O_LEFT])), 2)
			If nAmt > 0
				aMat[nI][nJ] += nAmt
				aOri[nI][O_LEFT] := Round(aOri[nI][O_LEFT] - nAmt, 2)
				nNeed := Round(nNeed - nAmt, 2)
			EndIf
			If nNeed <= 0
				Exit
			EndIf
		Next nI
	Next nJ

	For nI := 1 To Len(aOri)
		For nJ := 1 To Len(aDes)
			If aMat[nI][nJ] > 0
				nSeq++
				aAdd(aLeg, {StrZero(nSeq, 3), "T", nI, nJ, aMat[nI][nJ], cMotTr, "", "", ""})
			EndIf
		Next nJ
	Next nI
	For nI := 1 To Len(aOri)
		nDif := Round(aOri[nI][O_SALDO] - aOri[nI][O_USAR], 2)
		If nDif > 0 .And. !Empty(aOri[nI][O_MOT])
			nSeq++
			aAdd(aLeg, {StrZero(nSeq, 3), "R", nI, 0, nDif, aOri[nI][O_MOT], "", "", ""})
		EndIf
	Next nI

Return aLeg

// Próximo ID da transferência (por empresa), reservado até o fim da transação
Static Function fProxId(cErro)
	Local cAlias := GetNextAlias()
	Local cId    := ""
	Local nTent  := 0

	While !LockByName("TSCID" + cEmpAnt, .T., .F.)
		nTent++
		If nTent > 120
			cErro := "Não foi possível reservar o ID da transferência (outra transferência em gravação). Tente novamente."
			Return ""
		EndIf
		Sleep(500)
	EndDo
	aAdd(_aTSCNum(), "TSCID" + cEmpAnt)

	BeginSql Alias cAlias
		SELECT MAX(ZT1_ID) ULTIMO
		  FROM %Table:ZT1% ZT1
		 WHERE ZT1_FILIAL = %xFilial:ZT1%
	EndSql
	cId := StrZero(Val((cAlias)->ULTIMO) + 1, TamSX3("ZT1_ID")[1])
	(cAlias)->(DbCloseArea())

Return cId

// Lista de nomes travados por LockByName nesta operação (liberados depois do commit)
Static Function _aTSCNum()
	If ValType(aTSCNomes) <> "A"
		aTSCNomes := {}
	EndIf
Return aTSCNomes

Static Function fLibNum()
	Local aN := _aTSCNum()
	Local nI := 0
	For nI := 1 To Len(aN)
		UnLockByName(aN[nI], .T., .F.)
	Next nI
	aSize(aN, 0)
Return Nil

// Próximo número DDMMAA + 3 dígitos do prefixo (empresa + modalidade, todas as filiais, inclusive excluídos)
Static Function fProxNum(lCP, cPref, cErro)
	Local cRaiz  := StrZero(Day(dDataBase), 2) + StrZero(Month(dDataBase), 2) + Right(StrZero(Year(dDataBase), 4), 2)
	Local cAlias := GetNextAlias()
	Local cNome  := "TSCN" + cEmpAnt + cPref + cRaiz
	Local cMax   := ""
	Local nSeq   := 0
	Local nTent  := 0
	Local cLike  := cRaiz + "%"
	Local cPfx   := PadR(cPref, TamSX3("E1_PREFIXO")[1])

	If aScan(_aTSCNum(), cNome) == 0
		While !LockByName(cNome, .T., .F.)
			nTent++
			If nTent > 120
				cErro := "Não foi possível reservar a numeração " + cPref + " " + cRaiz + " (outra transferência em gravação). Tente novamente."
				Return ""
			EndIf
			Sleep(500)
		EndDo
		aAdd(_aTSCNum(), cNome)
	EndIf

	If lCP
		BeginSql Alias cAlias
			SELECT MAX(E2_NUM) ULTIMO
			  FROM %Table:SE2% SE2
			 WHERE E2_PREFIXO = %Exp:cPfx%
			   AND E2_NUM LIKE %Exp:cLike%
		EndSql
	Else
		BeginSql Alias cAlias
			SELECT MAX(E1_NUM) ULTIMO
			  FROM %Table:SE1% SE1
			 WHERE E1_PREFIXO = %Exp:cPfx%
			   AND E1_NUM LIKE %Exp:cLike%
		EndSql
	EndIf
	cMax := AllTrim((cAlias)->ULTIMO)
	(cAlias)->(DbCloseArea())
	nSeq := Iif(Len(cMax) >= 9, Val(SubStr(cMax, 7, 3)), 0)

	cAlias := GetNextAlias()
	BeginSql Alias cAlias
		SELECT MAX(ZT2_NUM) ULTIMO
		  FROM %Table:ZT2% ZT2
		 WHERE ZT2_PREFIX = %Exp:cPfx%
		   AND ZT2_NUM LIKE %Exp:cLike%
	EndSql
	cMax := AllTrim((cAlias)->ULTIMO)
	(cAlias)->(DbCloseArea())
	nSeq := Max(nSeq, Iif(Len(cMax) >= 9, Val(SubStr(cMax, 7, 3)), 0)) + 1

	If nSeq > 999
		cErro := "Limite de 999 títulos " + cPref + " no dia " + DToC(dDataBase) + " atingido."
		Return ""
	EndIf

Return PadR(cRaiz + StrZero(nSeq, 3), TamSX3("E1_NUM")[1])

/*/{Protheus.doc} F0192741
Número provisório que a tela mostra para cada destino (o definitivo é atribuído na gravação).
@type user function
@author Joni (TOTVS)
@since 09/12/2026
@param lCP, Logical, .T. = Gerar CP
@param nLinha, Numeric, posição do destino
@return Character, número DDMMAA + 3 dígitos
/*/
User Function F0192741(lCP, nLinha)
	Local cRaiz  := StrZero(Day(dDataBase), 2) + StrZero(Month(dDataBase), 2) + Right(StrZero(Year(dDataBase), 4), 2)
	Local cAlias := GetNextAlias()
	Local cPfx   := PadR(Iif(lCP, PFX_CP, PFX_CR), TamSX3("E1_PREFIXO")[1])
	Local cLike  := cRaiz + "%"
	Local cMax   := ""

	If lCP
		BeginSql Alias cAlias
			SELECT MAX(E2_NUM) ULTIMO FROM %Table:SE2% SE2 WHERE E2_PREFIXO = %Exp:cPfx% AND E2_NUM LIKE %Exp:cLike%
		EndSql
	Else
		BeginSql Alias cAlias
			SELECT MAX(E1_NUM) ULTIMO FROM %Table:SE1% SE1 WHERE E1_PREFIXO = %Exp:cPfx% AND E1_NUM LIKE %Exp:cLike%
		EndSql
	EndIf
	cMax := AllTrim((cAlias)->ULTIMO)
	(cAlias)->(DbCloseArea())

Return cRaiz + StrZero(Iif(Len(cMax) >= 9, Val(SubStr(cMax, 7, 3)), 0) + nLinha, 3)

// Inclusão do título de destino pela rotina padrão, na filial do destino
Static Function fIncDes(lCP, aD, cId, nSeq, cHist, cErro)
	Local aVet   := {}
	Local cPref  := Iif(lCP, PFX_CP, PFX_CR)
	Local cNum   := ""
	Local cParc  := Space(TamSX3("E1_PARCELA")[1])
	Local cHisT  := Iif(Empty(cHist), "TSC " + Iif(lCP, PFX_CP, PFX_CR) + " " + cId, cHist)
	Local lRet   := .F.
	Local cFilB  := cFilAnt

	cFilAnt := aD[D_FIL]
	cNum    := fProxNum(lCP, cPref, @cErro)
	If Empty(cNum)
		cFilAnt := cFilB
		Return .F.
	EndIf
	cPref := PadR(cPref, TamSX3("E1_PREFIXO")[1])

	lMsErroAuto := .F.
	If lCP
		aAdd(aVet, {"E2_FILIAL" , xFilial("SE2"), Nil})
		aAdd(aVet, {"E2_PREFIXO", cPref         , Nil})
		aAdd(aVet, {"E2_NUM"    , cNum          , Nil})
		aAdd(aVet, {"E2_PARCELA", cParc         , Nil})
		aAdd(aVet, {"E2_TIPO"   , aD[D_TIPO]    , Nil})
		If SE2->(FieldPos("E2_XTPSAP")) > 0
			aAdd(aVet, {"E2_XTPSAP", aD[D_TPCAOA], Nil})
		EndIf
		aAdd(aVet, {"E2_NATUREZ", aD[D_NAT]     , Nil})
		aAdd(aVet, {"E2_FORNECE", aD[D_CLIFOR]  , Nil})
		aAdd(aVet, {"E2_LOJA"   , aD[D_LOJA]    , Nil})
		aAdd(aVet, {"E2_EMISSAO", dDataBase     , Nil})
		aAdd(aVet, {"E2_VENCTO" , aD[D_VENC]    , Nil})
		aAdd(aVet, {"E2_VALOR"  , aD[D_VALOR]   , Nil})
		aAdd(aVet, {"E2_HIST"   , PadR(cHisT, TamSX3("E2_HIST")[1]), Nil})
		MSExecAuto({|x, y, z| FINA050(x, y, z)}, aVet, Nil, 3)
	Else
		aAdd(aVet, {"E1_FILIAL" , xFilial("SE1"), Nil})
		aAdd(aVet, {"E1_PREFIXO", cPref         , Nil})
		aAdd(aVet, {"E1_NUM"    , cNum          , Nil})
		aAdd(aVet, {"E1_PARCELA", cParc         , Nil})
		aAdd(aVet, {"E1_TIPO"   , aD[D_TIPO]    , Nil})
		aAdd(aVet, {"E1_NATUREZ", aD[D_NAT]     , Nil})
		aAdd(aVet, {"E1_CLIENTE", aD[D_CLIFOR]  , Nil})
		aAdd(aVet, {"E1_LOJA"   , aD[D_LOJA]    , Nil})
		aAdd(aVet, {"E1_EMISSAO", dDataBase     , Nil})
		aAdd(aVet, {"E1_VENCTO" , aD[D_VENC]    , Nil})
		aAdd(aVet, {"E1_VALOR"  , aD[D_VALOR]   , Nil})
		aAdd(aVet, {"E1_HIST"   , PadR(cHisT, TamSX3("E1_HIST")[1]), Nil})
		If SE1->(FieldPos("E1_XFORMA")) > 0
			aAdd(aVet, {"E1_XFORMA", PadR(SuperGetMV("FS_TSCFCR", .F., "VEA"), TamSX3("E1_XFORMA")[1]), Nil})
		EndIf
		If SE1->(FieldPos("E1_XEMP")) > 0
			aAdd(aVet, {"E1_XEMP", aD[D_FIL], Nil})
		EndIf
		If SE1->(FieldPos("E1_XFIL")) > 0
			aAdd(aVet, {"E1_XFIL", SubStr(aD[D_FIL], 6, 4), Nil})
		EndIf
		MSExecAuto({|x, y| FINA040(x, y)}, aVet, 3)
	EndIf

	If lMsErroAuto
		cErro := "Inclusão do título de destino " + AllTrim(cPref) + " " + cNum + " (" + AllTrim(aD[D_CLIFOR]) + "/" + ;
		         AllTrim(aD[D_LOJA]) + ") recusada pela rotina padrão: " + fLogAuto()
	Else
		If lCP
			SE2->(DbSetOrder(1))
			lRet := SE2->(DbSeek(xFilial("SE2") + cPref + cNum + cParc + aD[D_TIPO] + aD[D_CLIFOR] + aD[D_LOJA]))
			aD[D_REC] := Iif(lRet, SE2->(Recno()), 0)
		Else
			SE1->(DbSetOrder(1))
			lRet := SE1->(DbSeek(xFilial("SE1") + cPref + cNum + cParc + aD[D_TIPO]))
			aD[D_REC] := Iif(lRet, SE1->(Recno()), 0)
		EndIf
		If !lRet
			cErro := "Título de destino " + AllTrim(cPref) + " " + cNum + " não localizado depois da inclusão."
		EndIf
	EndIf

	aD[D_PREF] := cPref
	aD[D_NUM]  := cNum
	aD[D_PARC] := cParc
	cFilAnt    := cFilB

Return lRet

// Histórico da baixa: o digitado (transferência) ou o padrão "TSC - GCP - ID - perna"
Static Function fHistBx(aL, cHist, cId, lCP)
	Local cRet := ""
	If aL[L_TPMOV] == "T"
		cRet := Iif(Empty(cHist), "TSC - " + Iif(lCP, PFX_CP, PFX_CR) + " - " + cId + " - " + aL[L_PERNA], cHist)
	Else
		cRet := "TSC - " + AllTrim(aL[L_MOT]) + " - " + cId + " - " + aL[L_PERNA]
	EndIf
Return Left(cRet, TamSX3("E5_HISTOR")[1])

// Baixa da origem de uma perna (FINA070 a receber / FINA080 a pagar), com motivo e valor da perna
Static Function fBaixa(lCP, aO, aL, cErro)
	Local aBx    := {}
	Local nAntes := 0
	Local lRet   := .F.
	Local aMov   := {}
	Local cFilB  := cFilAnt
	Local cAlO   := Iif(lCP, "SE1", "SE2")

	(cAlO)->(DbGoTo(aO[O_REC]))
	cFilAnt     := fFilOpe(cAlO)
	lMsErroAuto := .F.
	If lCP
		SE1->(DbGoTo(aO[O_REC]))
		nAntes := SE1->E1_SALDO
		aAdd(aBx, {"E1_PREFIXO" , SE1->E1_PREFIXO, Nil})
		aAdd(aBx, {"E1_NUM"     , SE1->E1_NUM    , Nil})
		aAdd(aBx, {"E1_PARCELA" , SE1->E1_PARCELA, Nil})
		aAdd(aBx, {"E1_TIPO"    , SE1->E1_TIPO   , Nil})
		aAdd(aBx, {"AUTMOTBX"   , aL[L_MOT]      , Nil})
		aAdd(aBx, {"AUTDTBAIXA" , dDataBase      , Nil})
		aAdd(aBx, {"AUTHIST"    , PadR(aL[L_HIST], TamSX3("E5_HISTOR")[1]), Nil})
		aAdd(aBx, {"AUTJUROS"   , 0              , Nil, .T.})
		aAdd(aBx, {"AUTMULTA"   , 0              , Nil, .T.})
		aAdd(aBx, {"AUTDESCONT" , 0              , Nil, .T.})
		aAdd(aBx, {"AUTVALREC"  , aL[L_VALOR]    , Nil})
		MSExecAuto({|x, y| FINA070(x, y)}, aBx, 3)
		SE1->(DbGoTo(aO[O_REC]))
		If !lMsErroAuto .And. Round(nAntes - SE1->E1_SALDO, 2) <> Round(aL[L_VALOR], 2)
			cErro := "A baixa da perna " + aL[L_PERNA] + " em " + fTitTxt(aO) + " não reduziu o saldo no valor da perna " + ;
			         "(antes " + fVal(nAntes) + ", depois " + fVal(SE1->E1_SALDO) + ")."
			cFilAnt := cFilB
			Return .F.
		EndIf
	Else
		SE2->(DbGoTo(aO[O_REC]))
		nAntes := SE2->E2_SALDO
		aAdd(aBx, {"E2_PREFIXO"  , SE2->E2_PREFIXO, Nil})
		aAdd(aBx, {"E2_NUM"      , SE2->E2_NUM    , Nil})
		aAdd(aBx, {"E2_PARCELA"  , SE2->E2_PARCELA, Nil})
		aAdd(aBx, {"E2_TIPO"     , SE2->E2_TIPO   , Nil})
		aAdd(aBx, {"E2_FORNECE"  , SE2->E2_FORNECE, Nil})
		aAdd(aBx, {"E2_LOJA"     , SE2->E2_LOJA   , Nil})
		aAdd(aBx, {"AUTMOTBX"    , aL[L_MOT]      , Nil})
		aAdd(aBx, {"AUTDTBAIXA"  , dDataBase      , Nil})
		aAdd(aBx, {"AUTDTCREDITO", dDataBase      , Nil})
		aAdd(aBx, {"AUTHIST"     , PadR(aL[L_HIST], TamSX3("E5_HISTOR")[1]), Nil})
		aAdd(aBx, {"AUTVLRPG"    , aL[L_VALOR]    , Nil})
		aAdd(aBx, {"AUTVALREC"   , aL[L_VALOR]    , Nil})
		AcessaPerg("FINA080", .F.)
		MSExecAuto({|x, y| FINA080(x, y)}, aBx, 3)
		SE2->(DbGoTo(aO[O_REC]))
		If !lMsErroAuto .And. Round(nAntes - SE2->E2_SALDO, 2) <> Round(aL[L_VALOR], 2)
			cErro := "A baixa da perna " + aL[L_PERNA] + " em " + fTitTxt(aO) + " não reduziu o saldo no valor da perna " + ;
			         "(antes " + fVal(nAntes) + ", depois " + fVal(SE2->E2_SALDO) + ")."
			cFilAnt := cFilB
			Return .F.
		EndIf
	EndIf

	If lMsErroAuto
		cErro := "Baixa da perna " + aL[L_PERNA] + " em " + fTitTxt(aO) + " recusada pela rotina padrão: " + fLogAuto()
	Else
		aMov := fUltBx(lCP, aO, aL[L_MOT])
		If Empty(aMov[1])
			cErro := "Movimento da baixa da perna " + aL[L_PERNA] + " não localizado na SE5."
		Else
			aL[L_SEQBX]  := aMov[1]
			aL[L_IDORIG] := aMov[2]
			lRet := .T.
		EndIf
	EndIf
	cFilAnt := cFilB

Return lRet

// Sequência e IDORIG da última baixa ativa do título (a que acabou de ser gravada)
Static Function fUltBx(lCP, aO, cMot)
	Local cChave := aO[O_FIL] + aO[O_PREF] + aO[O_NUM] + aO[O_PARC] + aO[O_TIPO] + aO[O_CLIFOR] + aO[O_LOJA]
	Local cSeq   := ""
	Local cIdOr  := ""

	SE5->(DbSetOrder(7)) // E5_FILIAL+E5_PREFIXO+E5_NUMERO+E5_PARCELA+E5_TIPO+E5_CLIFOR+E5_LOJA+E5_SEQ
	SE5->(DbSeek(cChave))
	While SE5->(!Eof()) .And. SE5->(E5_FILIAL + E5_PREFIXO + E5_NUMERO + E5_PARCELA + E5_TIPO + E5_CLIFOR + E5_LOJA) == cChave
		If SE5->E5_SITUACA <> "C" .And. SE5->E5_TIPODOC <> "ES" .And. AllTrim(SE5->E5_MOTBX) == AllTrim(cMot) .And. ;
		   SE5->E5_RECPAG == Iif(lCP, Iif(aO[O_TIPO] $ fMV("MVRECANT") + "|" + fMV("MV_CRNEG"), "P", "R"), Iif(aO[O_TIPO] $ fMV("MVPAGANT") + "|" + fMV("MV_CPNEG"), "R", "P")) .And. ;
		   SE5->E5_SEQ >= cSeq
			cSeq  := SE5->E5_SEQ
			cIdOr := SE5->E5_IDORIG
		EndIf
		SE5->(DbSkip())
	EndDo

Return {cSeq, cIdOr}

// Grava ZT1, ZT2 e ZT3
Static Function fGrvZT(lCP, cId, cHist, aOri, aDes, aLeg, nTot, cErro)
	Local nI    := 0
	Local cHora := Time()
	Local cUsr  := RetCodUsr()
	Local cFZT  := ""

	For nI := 1 To Len(aOri)
		nTot[1] += aOri[nI][O_SALDO]
		nTot[2] += aOri[nI][O_USAR]
	Next nI
	For nI := 1 To Len(aLeg)
		If aLeg[nI][L_TPMOV] == "T"
			nTot[3] += aLeg[nI][L_VALOR]
		Else
			nTot[4] += aLeg[nI][L_VALOR]
		EndIf
	Next nI
	nTot[5] := Round(nTot[1] - nTot[3] - nTot[4], 2)

	cFZT := xFilial("ZT1")
	RecLock("ZT1", .T.)
	ZT1->ZT1_FILIAL := cFZT
	ZT1->ZT1_ID     := cId
	ZT1->ZT1_MODAL  := Iif(lCP, "P", "R")
	ZT1->ZT1_DATA   := dDataBase
	ZT1->ZT1_HORA   := cHora
	ZT1->ZT1_USER   := cUsr
	ZT1->ZT1_NOMUSR := UsrRetName(cUsr)
	ZT1->ZT1_FILOPE := cFilAnt
	ZT1->ZT1_HIST   := cHist
	ZT1->ZT1_QTORI  := Len(aOri)
	ZT1->ZT1_QTDES  := Len(aDes)
	ZT1->ZT1_VLSALD := nTot[1]
	ZT1->ZT1_VLUTIL := nTot[2]
	ZT1->ZT1_VLTRF  := nTot[3]
	ZT1->ZT1_VLBXAD := nTot[4]
	ZT1->ZT1_VLABER := nTot[5]
	ZT1->ZT1_STATUS := "E"
	ZT1->(MsUnlock())

	For nI := 1 To Len(aDes)
		RecLock("ZT2", .T.)
		ZT2->ZT2_FILIAL := xFilial("ZT2")
		ZT2->ZT2_ID     := cId
		ZT2->ZT2_SEQ    := StrZero(nI, 3)
		ZT2->ZT2_CART   := Iif(lCP, "P", "R")
		ZT2->ZT2_FILTIT := aDes[nI][D_FIL]
		ZT2->ZT2_PREFIX := aDes[nI][D_PREF]
		ZT2->ZT2_NUM    := aDes[nI][D_NUM]
		ZT2->ZT2_PARCEL := aDes[nI][D_PARC]
		ZT2->ZT2_TIPO   := aDes[nI][D_TIPO]
		ZT2->ZT2_CLIFOR := aDes[nI][D_CLIFOR]
		ZT2->ZT2_LOJA   := aDes[nI][D_LOJA]
		ZT2->ZT2_NOME   := aDes[nI][D_NOME]
		ZT2->ZT2_NATUR  := aDes[nI][D_NAT]
		ZT2->ZT2_TPCAOA := aDes[nI][D_TPCAOA]
		ZT2->ZT2_VENCTO := aDes[nI][D_VENC]
		ZT2->ZT2_VLORIG := aDes[nI][D_VALOR]
		ZT2->ZT2_VLVIGE := aDes[nI][D_VALOR]
		ZT2->ZT2_STATUS := "A"
		ZT2->(MsUnlock())
	Next nI

	For nI := 1 To Len(aLeg)
		RecLock("ZT3", .T.)
		ZT3->ZT3_FILIAL := xFilial("ZT3")
		ZT3->ZT3_ID     := cId
		ZT3->ZT3_PERNA  := aLeg[nI][L_PERNA]
		ZT3->ZT3_TPMOV  := aLeg[nI][L_TPMOV]
		ZT3->ZT3_CART   := Iif(lCP, "R", "P")
		ZT3->ZT3_FILORI := aOri[aLeg[nI][L_ORI]][O_FIL]
		ZT3->ZT3_PREORI := aOri[aLeg[nI][L_ORI]][O_PREF]
		ZT3->ZT3_NUMORI := aOri[aLeg[nI][L_ORI]][O_NUM]
		ZT3->ZT3_PARORI := aOri[aLeg[nI][L_ORI]][O_PARC]
		ZT3->ZT3_TIPORI := aOri[aLeg[nI][L_ORI]][O_TIPO]
		ZT3->ZT3_CLIORI := aOri[aLeg[nI][L_ORI]][O_CLIFOR]
		ZT3->ZT3_LOJORI := aOri[aLeg[nI][L_ORI]][O_LOJA]
		ZT3->ZT3_NOMORI := aOri[aLeg[nI][L_ORI]][O_NOME]
		ZT3->ZT3_SEQDES := Iif(aLeg[nI][L_DES] > 0, StrZero(aLeg[nI][L_DES], 3), "")
		ZT3->ZT3_VALOR  := aLeg[nI][L_VALOR]
		ZT3->ZT3_MOTBX  := aLeg[nI][L_MOT]
		ZT3->ZT3_HIST   := aLeg[nI][L_HIST]
		ZT3->ZT3_SEQBX  := aLeg[nI][L_SEQBX]
		ZT3->ZT3_IDORIG := aLeg[nI][L_IDORIG]
		ZT3->ZT3_DATA   := dDataBase
		ZT3->ZT3_HORA   := cHora
		ZT3->ZT3_USER   := cUsr
		ZT3->ZT3_STATUS := "A"
		ZT3->(MsUnlock())
	Next nI

Return .T.

// Conferência: saldo de cada origem = saldo inicial - pernas; cada destino com o valor e sem baixa
Static Function fConfPos(lCP, aOri, aDes, aLeg, cErro)
	Local nI    := 0
	Local nJ    := 0
	Local nBx   := 0
	Local cAO   := Iif(lCP, "SE1", "SE2")
	Local cAD   := Iif(lCP, "SE2", "SE1")
	Local nSal  := 0
	Local nVal  := 0

	For nI := 1 To Len(aOri)
		nBx := 0
		For nJ := 1 To Len(aLeg)
			If aLeg[nJ][L_ORI] == nI
				nBx += aLeg[nJ][L_VALOR]
			EndIf
		Next nJ
		(cAO)->(DbGoTo(aOri[nI][O_REC]))
		nSal := Iif(lCP, SE1->E1_SALDO, SE2->E2_SALDO)
		If Round(nSal, 2) <> Round(aOri[nI][O_SALDO] - nBx, 2)
			cErro := "saldo de " + fTitTxt(aOri[nI]) + " = " + fVal(nSal) + ", esperado " + fVal(aOri[nI][O_SALDO] - nBx) + "."
			Return .F.
		EndIf
	Next nI
	For nI := 1 To Len(aDes)
		(cAD)->(DbGoTo(aDes[nI][D_REC]))
		If (cAD)->(Eof()) .Or. (cAD)->(Deleted())
			cErro := "título de destino " + aDes[nI][D_PREF] + " " + aDes[nI][D_NUM] + " não encontrado."
			Return .F.
		EndIf
		nVal := Iif(lCP, SE2->E2_VALOR, SE1->E1_VALOR)
		nSal := Iif(lCP, SE2->E2_SALDO, SE1->E1_SALDO)
		If Round(nVal, 2) <> Round(aDes[nI][D_VALOR], 2)
			cErro := "valor do destino " + aDes[nI][D_PREF] + " " + aDes[nI][D_NUM] + " = " + fVal(nVal) + ", esperado " + fVal(aDes[nI][D_VALOR]) + "."
			Return .F.
		EndIf
	Next nI

Return .T.

// Envio dos avisos DealerNet guardados (depois do commit). Gerar CP: liquidação do título a receber; Gerar CR / estorno: CP
Static Function fDealer()
	Local nI := 0
	For nI := 1 To Len(_aTSCDeal)
		If _aTSCDeal[nI][1] == "R" .And. FindFunction("U_fLiqDeal")
			U_fLiqDeal(_aTSCDeal[nI][2], _aTSCDeal[nI][3], _aTSCDeal[nI][4], _aTSCDeal[nI][5])
		ElseIf _aTSCDeal[nI][1] == "P" .And. FindFunction("U_F01DCPBX")
			SE2->(DbGoTo(_aTSCDeal[nI][2]))
			U_F01DCPBX(_aTSCDeal[nI][3])
		EndIf
	Next nI
	aSize(_aTSCDeal, 0)
Return Nil

/*/{Protheus.doc} F0192732
Cancelamento seletivo de pernas da TSC (Rastreabilidade / Cancelar baixa), sem tela. Pernas de transferência:
cancela a baixa de cada perna na origem (FINA070/FINA080 opção 5 na sequência da perna), reduz o valor do destino
pela rotina padrão (alteração) ou o exclui quando é a última perna. Pernas de baixa adicional: cancelamento próprio,
sem destino (não podem ser misturadas com pernas de transferência). Tudo ou nada.
@type user function
@author Joni (TOTVS)
@since 09/12/2026
@param cId, Character, ID da transferência
@param aPernas, Array, pernas a cancelar ("001", "002", ...)
@param cJustif, Character, justificativa (obrigatória)
@return JsonObject, {"ok", "msg", "destinos": [...]}
/*/
User Function F0192732(cId, aPernas, cJustif)
	Local oRet    := JsonObject():New()
	Local aL      := {}   // {recZT3, tpmov, cart, seqdes, valor, recOri, seqbx, perna, mot}
	Local aD      := {}   // {seqdes, recZT2, recTit, vigente, cancelar}
	Local cErro   := ""
	Local lOk     := .T.
	Local lCP     := .F.   // .T. = transferência Gerar CP (origem a receber, destino a pagar)
	Local cTipo   := ""
	Local nI      := 0
	Local nPos    := 0
	Local cFilBkp := cFilAnt
	Local aMsg    := {}
	Local aTrava  := {}

	Private lMsErroAuto    := .F.
	Private lMsHelpAuto    := .T.
	Private lAutoErrNoFile := .T.
	Private _aTSCDeal      := {}

	oRet["ok"]  := .F.
	oRet["msg"] := ""

	cId := PadR(cId, TamSX3("ZT1_ID")[1])
	If Empty(cJustif)
		oRet["msg"] := "Justificativa do cancelamento é obrigatória."
		Return oRet
	EndIf
	If Len(aPernas) == 0
		oRet["msg"] := "Selecione ao menos uma perna."
		Return oRet
	EndIf
	ZT1->(DbSetOrder(1))
	If !ZT1->(DbSeek(xFilial("ZT1") + cId))
		oRet["msg"] := "Transferência " + AllTrim(cId) + " não encontrada."
		Return oRet
	EndIf
	If ZT1->ZT1_STATUS == "I"
		oRet["msg"] := "Transferência " + AllTrim(cId) + " com integridade não confirmada: cancelamento bloqueado. Acione o suporte."
		Return oRet
	EndIf
	lCP := ZT1->ZT1_MODAL == "P"

	// 1. revalidação de todas as pernas antes de qualquer gravação
	ZT3->(DbSetOrder(1))
	For nI := 1 To Len(aPernas)
		If !ZT3->(DbSeek(xFilial("ZT3") + cId + PadR(aPernas[nI], 3)))
			cErro := "Perna " + aPernas[nI] + " não encontrada."
			Exit
		EndIf
		If ZT3->ZT3_STATUS <> "A"
			cErro := "Perna " + aPernas[nI] + " já estornada."
			Exit
		EndIf
		If Empty(cTipo)
			cTipo := ZT3->ZT3_TPMOV
		ElseIf cTipo <> ZT3->ZT3_TPMOV
			cErro := "Pernas de transferência e de baixa adicional não podem ser canceladas juntas: a baixa adicional tem cancelamento próprio."
			Exit
		EndIf
		cErro := fVldPerna(lCP, @aL)
		If !Empty(cErro)
			Exit
		EndIf
	Next nI

	If Empty(cErro) .And. cTipo == "T"
		cErro := fVldDest(lCP, cId, aL, @aD)
	EndIf

	// trava das origens e destinos
	If Empty(cErro)
		For nI := 1 To Len(aL)
			(Iif(lCP, "SE1", "SE2"))->(DbGoTo(aL[nI][6]))
			If !(Iif(lCP, "SE1", "SE2"))->(SimpleLock())
				cErro := "Título de origem da perna " + aL[nI][8] + " em uso por outro usuário."
				Exit
			EndIf
			aAdd(aTrava, {Iif(lCP, "SE1", "SE2"), aL[nI][6]})
		Next nI
	EndIf
	If Empty(cErro)
		For nI := 1 To Len(aD)
			(Iif(lCP, "SE2", "SE1"))->(DbGoTo(aD[nI][3]))
			If !(Iif(lCP, "SE2", "SE1"))->(SimpleLock())
				cErro := "Título de destino da sequência " + aD[nI][1] + " em uso por outro usuário."
				Exit
			EndIf
			aAdd(aTrava, {Iif(lCP, "SE2", "SE1"), aD[nI][3]})
		Next nI
	EndIf

	If !Empty(cErro)
		aEval(aTrava, {|x| (x[1])->(DbGoTo(x[2])), (x[1])->(MsUnlock())})
		oRet["msg"] := "Nenhuma baixa foi cancelada. " + cErro
		Return oRet
	EndIf

	BEGIN TRANSACTION

		For nI := 1 To Len(aL)
			If !lOk
				Exit
			EndIf
			lOk := fCancBx(lCP, cId, aL[nI], @cErro)
		Next nI

		For nI := 1 To Len(aD)
			If !lOk
				Exit
			EndIf
			lOk := fAjDest(lCP, aD[nI], @cErro, @aMsg)
		Next nI

		If lOk
			fGrvEst(lCP, cId, aL, aD, cJustif)
		EndIf

		If !lOk
			DisarmTransaction()
		EndIf

	END TRANSACTION

	cFilAnt := cFilBkp
	aEval(aTrava, {|x| (x[1])->(DbGoTo(x[2])), (x[1])->(MsUnlock())})

	If !lOk
		oRet["msg"] := "Cancelamento não efetuado. Nenhuma baixa foi cancelada." + CRLF + cErro
		Return oRet
	EndIf

	// conferência depois do commit: as pernas precisam estar estornadas (a rotina padrão pode ter desfeito a transação)
	For nI := 1 To Len(aL)
		ZT3->(DbGoTo(aL[nI][1]))
		If ZT3->ZT3_STATUS <> "E"
			oRet["msg"] := "Cancelamento não efetuado: a operação foi desfeita pela rotina padrão durante a gravação. " + ;
			               "Nenhuma baixa foi cancelada. Confira os títulos e tente novamente."
			Return oRet
		EndIf
	Next nI

	fDealer()

	oRet["ok"]  := .T.
	oRet["msg"] := cValToChar(Len(aL)) + " perna(s) estornada(s) da transferência " + AllTrim(cId) + "." + ;
	               Iif(Len(aMsg) > 0, CRLF + ArrTokStr(aMsg, CRLF), "")
	oRet["destinos"] := aMsg

Return oRet

// Revalida uma perna posicionada na ZT3 e guarda os dados
Static Function fVldPerna(lCP, aL)
	Local cAO   := Iif(lCP, "SE1", "SE2")
	Local nRec  := 0
	Local cCh   := ""

	If lCP
		SE1->(DbSetOrder(1))
		If !SE1->(DbSeek(ZT3->(ZT3_FILORI + ZT3_PREORI + ZT3_NUMORI + ZT3_PARORI + ZT3_TIPORI)))
			Return "Título de origem da perna " + ZT3->ZT3_PERNA + " não encontrado."
		EndIf
		nRec := SE1->(Recno())
	Else
		SE2->(DbSetOrder(1))
		If !SE2->(DbSeek(ZT3->(ZT3_FILORI + ZT3_PREORI + ZT3_NUMORI + ZT3_PARORI + ZT3_TIPORI + ZT3_CLIORI + ZT3_LOJORI)))
			Return "Título de origem da perna " + ZT3->ZT3_PERNA + " não encontrado."
		EndIf
		nRec := SE2->(Recno())
	EndIf
	(cAO)->(DbGoTo(nRec))

	// a baixa da perna precisa estar ativa na SE5
	cCh := ZT3->(ZT3_FILORI + ZT3_PREORI + ZT3_NUMORI + ZT3_PARORI + ZT3_TIPORI + ZT3_CLIORI + ZT3_LOJORI + ZT3_SEQBX)
	SE5->(DbSetOrder(7))
	If !SE5->(DbSeek(cCh))
		Return "Baixa da perna " + ZT3->ZT3_PERNA + " (sequência " + ZT3->ZT3_SEQBX + ") não encontrada na origem."
	EndIf
	If !fBxAtiva(cCh)
		Return "Baixa da perna " + ZT3->ZT3_PERNA + " (sequência " + ZT3->ZT3_SEQBX + ") já foi cancelada fora da TSC."
	EndIf

	aAdd(aL, {ZT3->(Recno()), ZT3->ZT3_TPMOV, ZT3->ZT3_CART, ZT3->ZT3_SEQDES, ZT3->ZT3_VALOR, nRec, ZT3->ZT3_SEQBX, ZT3->ZT3_PERNA, ZT3->ZT3_MOTBX})

Return ""

// Baixa ativa: há movimento da sequência sem estorno (E5_SITUACA <> C e sem TIPODOC ES na mesma sequência)
Static Function fBxAtiva(cCh)
	Local lAtiva := .F.
	Local lEst   := .F.
	SE5->(DbSetOrder(7))
	SE5->(DbSeek(cCh))
	While SE5->(!Eof()) .And. SE5->(E5_FILIAL + E5_PREFIXO + E5_NUMERO + E5_PARCELA + E5_TIPO + E5_CLIFOR + E5_LOJA + E5_SEQ) == cCh
		If SE5->E5_TIPODOC == "ES"
			lEst := .T.
		ElseIf SE5->E5_SITUACA <> "C"
			lAtiva := .T.
		EndIf
		SE5->(DbSkip())
	EndDo
Return lAtiva .And. !lEst

// Revalida os destinos afetados (pernas de transferência)
Static Function fVldDest(lCP, cId, aL, aD)
	Local nI     := 0
	Local nPos   := 0
	Local cAD    := Iif(lCP, "SE2", "SE1")
	Local nRec   := 0
	Local nVlCan := 0
	Local lTotal := .F.

	For nI := 1 To Len(aL)
		nPos := aScan(aD, {|x| x[1] == aL[nI][4]})
		If nPos == 0
			ZT2->(DbSetOrder(1))
			If !ZT2->(DbSeek(xFilial("ZT2") + cId + aL[nI][4]))
				Return "Destino da perna " + aL[nI][8] + " não encontrado na TSC."
			EndIf
			If ZT2->ZT2_STATUS == "E"
				Return "Destino da perna " + aL[nI][8] + " já excluído."
			EndIf
			nRec := 0
			If lCP
				SE2->(DbSetOrder(1))
				If SE2->(DbSeek(ZT2->(ZT2_FILTIT + ZT2_PREFIX + ZT2_NUM + ZT2_PARCEL + ZT2_TIPO + ZT2_CLIFOR + ZT2_LOJA)))
					nRec := SE2->(Recno())
				EndIf
			Else
				SE1->(DbSetOrder(1))
				If SE1->(DbSeek(ZT2->(ZT2_FILTIT + ZT2_PREFIX + ZT2_NUM + ZT2_PARCEL + ZT2_TIPO)))
					nRec := SE1->(Recno())
				EndIf
			EndIf
			If nRec == 0
				Return "Título de destino " + AllTrim(ZT2->ZT2_PREFIX) + " " + AllTrim(ZT2->ZT2_NUM) + " não encontrado (destino indisponível)."
			EndIf
			aAdd(aD, {aL[nI][4], ZT2->(Recno()), nRec, ZT2->ZT2_VLVIGE, 0})
			nPos := Len(aD)
		EndIf
		aD[nPos][5] := Round(aD[nPos][5] + aL[nI][5], 2)
	Next nI

	For nI := 1 To Len(aD)
		(cAD)->(DbGoTo(aD[nI][3]))
		nVlCan := aD[nI][5]
		lTotal := Round(aD[nI][4] - nVlCan, 2) == 0
		If Round(nVlCan, 2) > Round(aD[nI][4], 2)
			Return "Saldo do destino " + fDesTxt(lCP) + " insuficiente para o estorno."
		EndIf
		If lCP
			If Round(SE2->E2_SALDO, 2) <> Round(SE2->E2_VALOR, 2)
				Return "Destino " + fDesTxt(lCP) + Iif(SE2->E2_SALDO == 0, " pago", " parcialmente pago") + ": regularize os movimentos antes de cancelar."
			EndIf
			If !Empty(SE2->E2_NUMBOR)
				Return "Destino " + fDesTxt(lCP) + " em borderô " + AllTrim(SE2->E2_NUMBOR) + "."
			EndIf
			If Round(SE2->E2_VALOR, 2) <> Round(aD[nI][4], 2)
				Return "Destino " + fDesTxt(lCP) + " com valor alterado fora da TSC (movimentação posterior)."
			EndIf
			If SE2->(FieldPos("E2_XSTAPRO")) > 0 .And. ;
			   ((lTotal .And. SE2->E2_XSTAPRO $ "A ") .Or. (!lTotal .And. SE2->E2_XSTAPRO == "A")) .And. !U_F0192742()
				Return "Destino " + fDesTxt(lCP) + " com workflow aprovado: usuário sem grupo autorizado (COA_WFMSTR)."
			EndIf
		Else
			If Round(SE1->E1_SALDO, 2) <> Round(SE1->E1_VALOR, 2)
				Return "Destino " + fDesTxt(lCP) + Iif(SE1->E1_SALDO == 0, " baixado", " parcialmente baixado") + ": regularize os movimentos antes de cancelar."
			EndIf
			If !Empty(SE1->E1_NUMBOR)
				Return "Destino " + fDesTxt(lCP) + " em borderô " + AllTrim(SE1->E1_NUMBOR) + "."
			EndIf
			If Round(SE1->E1_VALOR, 2) <> Round(aD[nI][4], 2)
				Return "Destino " + fDesTxt(lCP) + " com valor alterado fora da TSC (movimentação posterior)."
			EndIf
		EndIf
	Next nI

Return ""

/*/{Protheus.doc} F0192742
Usuário pertence a um grupo do COA_WFMSTR (mesma regra do FA050DEL para título aprovado).
@type user function
@author Joni (TOTVS)
@since 09/12/2026
@return Logical
/*/
User Function F0192742()
	Local cGrp  := AllTrim(SuperGetMV("COA_WFMSTR", .F., ""))
	Local cUsr  := RetCodUsr()
	Local aGrp  := UsrRetGrp(UsrRetName(cUsr), cUsr)
	Local nI    := 0
	For nI := 1 To Len(aGrp)
		If !Empty(aGrp[nI]) .And. AllTrim(aGrp[nI]) $ cGrp
			Return .T.
		EndIf
	Next nI
Return cUsr == "000000"

// Cancela a baixa de uma perna na posição da sua sequência (mesmo caminho do chamado 001041)
Static Function fCancBx(lCP, cId, aP, cErro)
	Local aBx        := {}
	Local nPos       := 0
	Local nAntes     := 0
	Local nTotAdto   := 0
	Local lBaixaAbat := .F.
	Local cHist      := Left("TSC - EST " + Iif(aP[2] == "T", Iif(lCP, PFX_CP, PFX_CR), AllTrim(aP[9])) + " - " + AllTrim(cId) + " - " + aP[8], TamSX3("E5_HISTOR")[1])

	Private aBaixaSE5 := {}
	Private lF080Auto := .T.

	lMsErroAuto := .F.
	If lCP
		SE1->(DbGoTo(aP[6]))
		cFilAnt := fFilOpe("SE1")
		nAntes  := SE1->E1_SALDO
		Sel070Baixa("VL /V2 /BA /RA /CP /LJ /" + fMV("MV_CRNEG"), SE1->E1_PREFIXO, SE1->E1_NUM, SE1->E1_PARCELA, SE1->E1_TIPO, , , ;
		            SE1->E1_CLIENTE, SE1->E1_LOJA)
		aSort(aBaixaSE5, , , {|x, y| x[9] < y[9]})
		nPos := aScan(aBaixaSE5, {|x| AllTrim(x[9]) == AllTrim(aP[7])})
		aBaixaSE5 := {}
		If nPos == 0
			cErro := "Baixa da perna " + aP[8] + " não localizada na lista de baixas do título."
			Return .F.
		EndIf
		aBx := {{"E1_FILIAL", SE1->E1_FILIAL, Nil}, {"E1_PREFIXO", SE1->E1_PREFIXO, Nil}, {"E1_NUM", SE1->E1_NUM, Nil}, ;
		        {"E1_PARCELA", SE1->E1_PARCELA, Nil}, {"E1_TIPO", SE1->E1_TIPO, Nil}, {"AUTMOTBX", aP[9], Nil}, ;
		        {"AUTDTBAIXA", dDataBase, Nil}, {"AUTDTCREDITO", dDataBase, Nil}, {"AUTHIST", cHist, Nil}, ;
		        {"AUTJUROS", 0, Nil, .T.}, {"AUTVALREC", aP[5], Nil}, {"AUTSEQ", aP[7], Nil}}
		MSExecAuto({|x, y, z, w| FINA070(x, y, z, w)}, aBx, 5, .F., nPos)
		SE1->(DbGoTo(aP[6]))
		If !lMsErroAuto .And. Round(SE1->E1_SALDO - nAntes, 2) <> Round(aP[5], 2)
			cErro := "O cancelamento da perna " + aP[8] + " não reabriu o valor da perna na origem (antes " + fVal(nAntes) + ", depois " + fVal(SE1->E1_SALDO) + ")."
			Return .F.
		EndIf
	Else
		SE2->(DbGoTo(aP[6]))
		cFilAnt := fFilOpe("SE2")
		nAntes  := SE2->E2_SALDO
		Sel080Baixa("VL /BA /CP /", SE2->E2_PREFIXO, SE2->E2_NUM, SE2->E2_PARCELA, SE2->E2_TIPO, @nTotAdto, @lBaixaAbat, ;
		            SE2->E2_FORNECE, SE2->E2_LOJA, .F., .T., .F., 0, .F., .F., .F., 0, SE2->E2_IDENTEE, .F., SE2->E2_FILORIG)
		aSort(aBaixaSE5, , , {|x, y| x[9] < y[9]})
		nPos := aScan(aBaixaSE5, {|x| AllTrim(x[9]) == AllTrim(aP[7])})
		aBaixaSE5 := {}
		If nPos == 0
			cErro := "Baixa da perna " + aP[8] + " não localizada na lista de baixas do título."
			Return .F.
		EndIf
		aBx := {{"E2_FILIAL", SE2->E2_FILIAL, Nil}, {"E2_PREFIXO", SE2->E2_PREFIXO, Nil}, {"E2_NUM", SE2->E2_NUM, Nil}, ;
		        {"E2_PARCELA", SE2->E2_PARCELA, Nil}, {"E2_TIPO", SE2->E2_TIPO, Nil}, {"E2_FORNECE", SE2->E2_FORNECE, Nil}, ;
		        {"E2_LOJA", SE2->E2_LOJA, Nil}, {"AUTHIST", cHist, Nil}}
		MSExecAuto({|x, y, z, w| FINA080(x, y, z, w)}, aBx, 5, .F., nPos)
		SE2->(DbGoTo(aP[6]))
		If !lMsErroAuto .And. Round(SE2->E2_SALDO - nAntes, 2) <> Round(aP[5], 2)
			cErro := "O cancelamento da perna " + aP[8] + " não reabriu o valor da perna na origem (antes " + fVal(nAntes) + ", depois " + fVal(SE2->E2_SALDO) + ")."
			Return .F.
		EndIf
	EndIf

	If lMsErroAuto
		cErro := "Cancelamento da baixa da perna " + aP[8] + " recusado pela rotina padrão: " + fLogAuto()
		Return .F.
	EndIf

Return .T.

// Ajusta o destino: reduz o valor (alteração padrão) ou exclui quando não sobra perna
Static Function fAjDest(lCP, aDst, cErro, aMsg)
	Local aVet  := {}
	Local nNovo := Round(aDst[4] - aDst[5], 2)
	Local cTxt  := ""

	lMsErroAuto := .F.
	If lCP
		SE2->(DbGoTo(aDst[3]))
		cFilAnt := fFilOpe("SE2")
		cTxt := AllTrim(SE2->E2_PREFIXO) + " " + AllTrim(SE2->E2_NUM) + " (" + AllTrim(SE2->E2_FORNECE) + "/" + AllTrim(SE2->E2_LOJA) + ")"
		aVet := {{"E2_FILIAL", SE2->E2_FILIAL, Nil}, {"E2_PREFIXO", SE2->E2_PREFIXO, Nil}, {"E2_NUM", SE2->E2_NUM, Nil}, ;
		         {"E2_PARCELA", SE2->E2_PARCELA, Nil}, {"E2_TIPO", SE2->E2_TIPO, Nil}, {"E2_FORNECE", SE2->E2_FORNECE, Nil}, ;
		         {"E2_LOJA", SE2->E2_LOJA, Nil}}
		If nNovo > 0
			aAdd(aVet, {"E2_VALOR", nNovo, Nil})
			MSExecAuto({|x, y, z| FINA050(x, y, z)}, aVet, Nil, 4)
		Else
			MSExecAuto({|x, y, z| FINA050(x, y, z)}, aVet, Nil, 5)
		EndIf
		SE2->(DbGoTo(aDst[3]))
		If !lMsErroAuto .And. nNovo > 0
			If Round(SE2->E2_VALOR, 2) <> nNovo .Or. Round(SE2->E2_SALDO, 2) <> nNovo
				cErro := "A alteração do destino " + cTxt + " não deixou o valor em " + fVal(nNovo) + "."
				Return .F.
			EndIf
		ElseIf !lMsErroAuto .And. !SE2->(Deleted())
			cErro := "A exclusão do destino " + cTxt + " não foi efetivada pela rotina padrão."
			Return .F.
		EndIf
	Else
		SE1->(DbGoTo(aDst[3]))
		cFilAnt := fFilOpe("SE1")
		cTxt := AllTrim(SE1->E1_PREFIXO) + " " + AllTrim(SE1->E1_NUM) + " (" + AllTrim(SE1->E1_CLIENTE) + "/" + AllTrim(SE1->E1_LOJA) + ")"
		aVet := {{"E1_FILIAL", SE1->E1_FILIAL, Nil}, {"E1_PREFIXO", SE1->E1_PREFIXO, Nil}, {"E1_NUM", SE1->E1_NUM, Nil}, ;
		         {"E1_PARCELA", SE1->E1_PARCELA, Nil}, {"E1_TIPO", SE1->E1_TIPO, Nil}}
		If nNovo > 0
			aAdd(aVet, {"E1_VALOR", nNovo, Nil})
			MSExecAuto({|x, y| FINA040(x, y)}, aVet, 4)
		Else
			MSExecAuto({|x, y| FINA040(x, y)}, aVet, 5)
		EndIf
		SE1->(DbGoTo(aDst[3]))
		If !lMsErroAuto .And. nNovo > 0
			If Round(SE1->E1_VALOR, 2) <> nNovo .Or. Round(SE1->E1_SALDO, 2) <> nNovo
				cErro := "A alteração do destino " + cTxt + " não deixou o valor em " + fVal(nNovo) + "."
				Return .F.
			EndIf
		ElseIf !lMsErroAuto .And. !SE1->(Deleted())
			cErro := "A exclusão do destino " + cTxt + " não foi efetivada pela rotina padrão."
			Return .F.
		EndIf
	EndIf

	If lMsErroAuto
		cErro := Iif(nNovo > 0, "Alteração", "Exclusão") + " do destino " + cTxt + " recusada pela rotina padrão: " + fLogAuto()
		Return .F.
	EndIf
	aAdd(aMsg, "Destino " + cTxt + ": " + Iif(nNovo > 0, "valor vigente " + fVal(nNovo), "excluído"))

Return .T.

// Grava o estorno nas tabelas da TSC
Static Function fGrvEst(lCP, cId, aL, aD, cJustif)
	Local nI    := 0
	Local cHora := Time()
	Local cUsr  := RetCodUsr()
	Local lAtiv := .F.

	For nI := 1 To Len(aL)
		ZT3->(DbGoTo(aL[nI][1]))
		RecLock("ZT3", .F.)
		ZT3->ZT3_STATUS := "E"
		ZT3->ZT3_DTEST  := dDataBase
		ZT3->ZT3_HREST  := cHora
		ZT3->ZT3_USREST := cUsr
		ZT3->ZT3_JUSTIF := cJustif
		ZT3->ZT3_HISEST := Left("TSC - EST " + Iif(aL[nI][2] == "T", Iif(lCP, PFX_CP, PFX_CR), AllTrim(aL[nI][9])) + " - " + AllTrim(cId) + " - " + aL[nI][8], 80)
		ZT3->(MsUnlock())
	Next nI
	For nI := 1 To Len(aD)
		ZT2->(DbGoTo(aD[nI][2]))
		RecLock("ZT2", .F.)
		ZT2->ZT2_VLVIGE := Round(aD[nI][4] - aD[nI][5], 2)
		ZT2->ZT2_STATUS := Iif(ZT2->ZT2_VLVIGE > 0, "R", "E")
		ZT2->(MsUnlock())
	Next nI

	// situação da transferência: cancelada quando não resta perna de transferência ativa
	ZT3->(DbSetOrder(1))
	ZT3->(DbSeek(xFilial("ZT3") + cId))
	While ZT3->(!Eof()) .And. ZT3->ZT3_FILIAL + ZT3->ZT3_ID == xFilial("ZT3") + cId
		If ZT3->ZT3_TPMOV == "T" .And. ZT3->ZT3_STATUS == "A"
			lAtiv := .T.
		EndIf
		ZT3->(DbSkip())
	EndDo
	ZT1->(DbSetOrder(1))
	If ZT1->(DbSeek(xFilial("ZT1") + cId))
		RecLock("ZT1", .F.)
		ZT1->ZT1_STATUS := Iif(lAtiv, "P", "C")
		ZT1->(MsUnlock())
	EndIf
Return Nil

/*/{Protheus.doc} F0192733
Usada pelos PEs de cancelamento de baixa (FA070CA4 / FA080OWN): a baixa posicionada na SE5 do título posicionado
(SE1 com cCart "R", SE2 com cCart "P") é uma perna ativa da TSC? Antes do UPD (sem ZT3) devolve vazio.
@type user function
@author Joni (TOTVS)
@since 09/12/2026
@param cCart, Character, "R" título a receber / "P" título a pagar
@return Character, "ID/perna" da TSC; vazio se não for perna TSC ativa
/*/
User Function F0192733(cCart)
	Local aArea := {}
	Local cRet  := ""
	Local cCh   := ""

	// sem o UPD (ZT3 fora do dicionário) não abre a tabela: o PE segue o fluxo padrão
	If !FWAliasInDic("ZT3") .Or. SE5->(Eof())
		Return ""
	EndIf
	aArea := {ZT3->(FWGetArea()), FWGetArea()}
	If cCart == "R"
		cCh := xFilial("ZT3") + "R" + SE1->(E1_FILIAL + E1_PREFIXO + E1_NUM + E1_PARCELA + E1_TIPO + E1_CLIENTE + E1_LOJA)
	Else
		cCh := xFilial("ZT3") + "P" + SE2->(E2_FILIAL + E2_PREFIXO + E2_NUM + E2_PARCELA + E2_TIPO + E2_FORNECE + E2_LOJA)
	EndIf
	cCh += SE5->E5_SEQ
	ZT3->(DbSetOrder(2))
	ZT3->(DbSeek(cCh))
	While ZT3->(!Eof()) .And. ZT3->(ZT3_FILIAL + ZT3_CART + ZT3_FILORI + ZT3_PREORI + ZT3_NUMORI + ZT3_PARORI + ZT3_TIPORI + ZT3_CLIORI + ZT3_LOJORI + ZT3_SEQBX) == cCh
		If ZT3->ZT3_STATUS == "A"
			cRet := AllTrim(ZT3->ZT3_ID) + "/" + ZT3->ZT3_PERNA
			Exit
		EndIf
		ZT3->(DbSkip())
	EndDo
	aEval(aArea, {|x| FWRestArea(x)})

Return cRet

/*/{Protheus.doc} F0192734
Usada pelos PEs de exclusão (FA050DEL / F040BLQ): o título posicionado (SE2 com cCart "P", SE1 com "R") é destino
ativo de uma TSC? Antes do UPD (sem ZT2) devolve vazio.
@type user function
@author Joni (TOTVS)
@since 09/12/2026
@param cCart, Character, "P" título a pagar / "R" título a receber
@return Character, ID da TSC; vazio se não for destino TSC ativo
/*/
User Function F0192734(cCart)
	Local aArea := {}
	Local cRet  := ""
	Local cCh   := ""

	// sem o UPD (ZT2 fora do dicionário) não abre a tabela: o PE segue o fluxo padrão
	If !FWAliasInDic("ZT2")
		Return ""
	EndIf
	If cCart == "P"
		If SE2->(Eof())
			Return ""
		EndIf
		cCh := xFilial("ZT2") + "P" + SE2->(E2_FILIAL + E2_PREFIXO + E2_NUM + E2_PARCELA + E2_TIPO + E2_FORNECE + E2_LOJA)
	Else
		If SE1->(Eof())
			Return ""
		EndIf
		cCh := xFilial("ZT2") + "R" + SE1->(E1_FILIAL + E1_PREFIXO + E1_NUM + E1_PARCELA + E1_TIPO + E1_CLIENTE + E1_LOJA)
	EndIf
	aArea := {ZT2->(FWGetArea()), FWGetArea()}
	ZT2->(DbSetOrder(2))
	ZT2->(DbSeek(cCh))
	While ZT2->(!Eof()) .And. ZT2->(ZT2_FILIAL + ZT2_CART + ZT2_FILTIT + ZT2_PREFIX + ZT2_NUM + ZT2_PARCEL + ZT2_TIPO + ZT2_CLIFOR + ZT2_LOJA) == cCh
		If ZT2->ZT2_STATUS $ "AR"
			cRet := AllTrim(ZT2->ZT2_ID)
			Exit
		EndIf
		ZT2->(DbSkip())
	EndDo
	aEval(aArea, {|x| FWRestArea(x)})

Return cRet

// Filial em que a rotina padrão roda para o título posicionado (SE1/SE2). Com a tabela compartilhada, a E1_FILIAL/
// E2_FILIAL guarda só o código compartilhado (ex.: 2010): usa a filial de origem do título quando ela pertence a esse
// código; senão, a própria E1_FILIAL/E2_FILIAL.
Static Function fFilOpe(cAl)
	Local cPfx := SubStr(cAl, 2, 2) + "_"
	Local cFil := (cAl)->(FieldGet(FieldPos(cPfx + "FILIAL")))
	Local cOri := ""
	If (cAl)->(FieldPos(cPfx + "FILORIG")) > 0
		cOri := (cAl)->(FieldGet(FieldPos(cPfx + "FILORIG")))
		If !Empty(cOri) .And. PadR(xFilial(cAl, cOri), Len(cFilAnt)) == PadR(cFil, Len(cFilAnt))
			Return PadR(cOri, Len(cFilAnt))
		EndIf
	EndIf
Return PadR(cFil, Len(cFilAnt))

/*/{Protheus.doc} F0192740
Filiais da empresa logada que o usuário pode acessar.
@type user function
@author Joni (TOTVS)
@since 09/12/2026
@return Array, {{código da filial, nome}}
/*/
User Function F0192740()
	Local aSM0 := FWLoadSM0()
	Local aRet := {}
	Local nI   := 0
	For nI := 1 To Len(aSM0)
		If aSM0[nI][1] == cEmpAnt .And. (Len(aSM0[nI]) < 11 .Or. ValType(aSM0[nI][11]) <> "L" .Or. aSM0[nI][11])
			aAdd(aRet, {PadR(aSM0[nI][2], Len(cFilAnt)), AllTrim(aSM0[nI][7])})
		EndIf
	Next nI
Return aRet

/*/{Protheus.doc} F0192736
Consulta de rastreabilidade da TSC (tela e Exportar Excel): uma linha por movimento (perna), com origem, destino,
situações e o impedimento de cancelamento, quando houver.
@type user function
@author Joni (TOTVS)
@since 09/12/2026
@param cFiltro, Character, JSON {"texto", "modal" (P/R/vazio), "dtde", "dtate" (AAAAMMDD), "situacao" (vazio/A/E/I)}
@return Array, linhas {sel, data, hora, id, perna, modal, origem, part.origem, destino, part.destino, motivo, valor,
        histórico, situação destino, situação baixa, impedimento, tpmov, recZT3}
/*/
User Function F0192736(cFiltro)
	Local oF     := JsonObject():New()
	Local aRet   := {}
	Local cAlias := GetNextAlias()
	Local cTexto := ""
	Local cModal := ""
	Local cDtDe  := ""
	Local cDtAte := ""
	Local cSit   := ""
	Local cWhere := ""
	Local cQry   := ""
	Local cSitD  := ""
	Local cImp   := ""
	Local cSitB  := ""
	Local lMaster := U_F0192742()

	oF:FromJson(Iif(Empty(cFiltro), "{}", cFiltro))
	cTexto := Upper(AllTrim(Iif(oF["texto"] == Nil, "", oF["texto"])))
	cModal := Iif(oF["modal"] == Nil, "", oF["modal"])
	cDtDe  := Iif(oF["dtde"] == Nil, "", oF["dtde"])
	cDtAte := Iif(oF["dtate"] == Nil, "", oF["dtate"])
	cSit   := Iif(oF["situacao"] == Nil, "", oF["situacao"])
	cTexto := StrTran(cTexto, "'", "")

	If !FWAliasInDic("ZT3")
		Return aRet
	EndIf

	cQry := "SELECT ZT3.R_E_C_N_O_ RECZT3, ZT1_MODAL, ZT1_STATUS, ZT2_FILTIT, ZT2_PREFIX, ZT2_NUM, ZT2_PARCEL, ZT2_TIPO, "
	cQry += "       ZT2_CLIFOR, ZT2_LOJA, ZT2_NOME, ZT2_STATUS, ZT2_VLVIGE "
	cQry += "  FROM " + RetSqlName("ZT3") + " ZT3 "
	cQry += "  JOIN " + RetSqlName("ZT1") + " ZT1 ON ZT1_FILIAL = ZT3_FILIAL AND ZT1_ID = ZT3_ID AND ZT1.D_E_L_E_T_ = ' ' "
	cQry += "  LEFT JOIN " + RetSqlName("ZT2") + " ZT2 ON ZT2_FILIAL = ZT3_FILIAL AND ZT2_ID = ZT3_ID AND ZT2_SEQ = ZT3_SEQDES AND ZT2.D_E_L_E_T_ = ' ' "
	cQry += " WHERE ZT3.D_E_L_E_T_ = ' ' AND ZT3_FILIAL = '" + xFilial("ZT3") + "' "
	If !Empty(cModal)
		cQry += " AND ZT1_MODAL = '" + cModal + "' "
	EndIf
	If !Empty(cDtDe)
		cQry += " AND ZT3_DATA >= '" + cDtDe + "' "
	EndIf
	If !Empty(cDtAte)
		cQry += " AND ZT3_DATA <= '" + cDtAte + "' "
	EndIf
	If cSit == "E"
		cQry += " AND ZT3_STATUS = 'E' "
	ElseIf cSit $ "AI"
		cQry += " AND ZT3_STATUS = 'A' "
	EndIf
	If !Empty(cTexto)
		cWhere := " AND ( ZT3_ID LIKE '%" + cTexto + "%' OR ZT3_NUMORI LIKE '%" + cTexto + "%' OR ZT2_NUM LIKE '%" + cTexto + "%' "
		cWhere += " OR UPPER(ZT3_NOMORI) LIKE '%" + cTexto + "%' OR UPPER(ZT2_NOME) LIKE '%" + cTexto + "%' ) "
		cQry += cWhere
	EndIf
	cQry += " ORDER BY ZT3_DATA, ZT3_HORA, ZT3_ID, ZT3_PERNA "

	MPSysOpenQuery(cQry, cAlias)
	While (cAlias)->(!Eof())
		ZT3->(DbGoTo((cAlias)->RECZT3))
		cSitD := ""
		cImp  := ""
		If ZT3->ZT3_TPMOV == "T"
			cSitD := fSitDest((cAlias)->ZT1_MODAL == "P", (cAlias)->ZT2_FILTIT + (cAlias)->ZT2_PREFIX + (cAlias)->ZT2_NUM + ;
			                  (cAlias)->ZT2_PARCEL + (cAlias)->ZT2_TIPO, (cAlias)->ZT2_CLIFOR + (cAlias)->ZT2_LOJA, ;
			                  (cAlias)->ZT2_STATUS, (cAlias)->ZT2_VLVIGE, lMaster, @cImp)
		EndIf
		If ZT3->ZT3_STATUS == "E"
			cSitB := "Estornada"
			cImp  := "Baixa já estornada"
		ElseIf ZT3->ZT3_TPMOV == "R"
			cSitB := "Baixa adicional"
			If (cAlias)->ZT1_STATUS == "I"
				cImp := "Integridade não confirmada"
			EndIf
		Else
			cSitB := "Efetivada"
			If (cAlias)->ZT1_STATUS == "I"
				cImp := "Integridade não confirmada"
			EndIf
		EndIf
		If cSit == "I" .And. Empty(cImp)
			(cAlias)->(DbSkip())
			Loop
		EndIf
		aAdd(aRet, {.F., ZT3->ZT3_DATA, ZT3->ZT3_HORA, ZT3->ZT3_ID, ZT3->ZT3_PERNA, ;
		            Iif((cAlias)->ZT1_MODAL == "P", "Gerar CP", "Gerar CR"), ;
		            AllTrim(ZT3->ZT3_FILORI) + " " + AllTrim(ZT3->ZT3_PREORI) + " " + AllTrim(ZT3->ZT3_NUMORI) + ;
		            Iif(Empty(ZT3->ZT3_PARORI), "", "/" + AllTrim(ZT3->ZT3_PARORI)) + " " + AllTrim(ZT3->ZT3_TIPORI), ;
		            AllTrim(ZT3->ZT3_CLIORI) + "/" + AllTrim(ZT3->ZT3_LOJORI) + " - " + AllTrim(ZT3->ZT3_NOMORI), ;
		            Iif(ZT3->ZT3_TPMOV == "T", AllTrim((cAlias)->ZT2_FILTIT) + " " + AllTrim((cAlias)->ZT2_PREFIX) + " " + ;
		                AllTrim((cAlias)->ZT2_NUM) + " " + AllTrim((cAlias)->ZT2_TIPO), "Baixa adicional (sem destino)"), ;
		            Iif(ZT3->ZT3_TPMOV == "T", AllTrim((cAlias)->ZT2_CLIFOR) + "/" + AllTrim((cAlias)->ZT2_LOJA) + " - " + AllTrim((cAlias)->ZT2_NOME), ""), ;
		            AllTrim(ZT3->ZT3_MOTBX), ZT3->ZT3_VALOR, ;
		            AllTrim(ZT3->ZT3_HIST) + Iif(ZT3->ZT3_STATUS == "E", " | " + AllTrim(ZT3->ZT3_HISEST) + " em " + DToC(ZT3->ZT3_DTEST) + ;
		                " " + ZT3->ZT3_HREST + ": " + AllTrim(ZT3->ZT3_JUSTIF), ""), ;
		            cSitD, cSitB, cImp, ZT3->ZT3_TPMOV, ZT3->(Recno())})
		(cAlias)->(DbSkip())
	EndDo
	(cAlias)->(DbCloseArea())

Return aRet

// Situação do título de destino e impedimento de cancelamento
Static Function fSitDest(lCP, cChave, cCliLoj, cStZT2, nVige, lMaster, cImp)
	Local cRet := ""
	If cStZT2 == "E"
		cImp := "Destino excluído"
		Return "Excluído"
	EndIf
	If lCP
		SE2->(DbSetOrder(1))
		If !SE2->(DbSeek(cChave + cCliLoj))
			cImp := "Destino indisponível"
			Return "Não encontrado"
		EndIf
		If SE2->E2_SALDO == 0
			cRet := "Pago"
		ElseIf SE2->E2_SALDO < SE2->E2_VALOR
			cRet := "Parcialmente pago"
		ElseIf !Empty(SE2->E2_NUMBOR)
			cRet := "Em borderô"
		ElseIf SE2->(FieldPos("E2_XSTAPRO")) > 0 .And. SE2->E2_XSTAPRO == "P"
			cRet := "Workflow pendente"
		ElseIf SE2->(FieldPos("E2_XSTAPRO")) > 0 .And. SE2->E2_XSTAPRO == "A"
			cRet := "Workflow aprovado"
			If !lMaster
				cImp := "Workflow aprovado - sem autorização"
			EndIf
		Else
			cRet := "Disponível"
		EndIf
		If cRet $ "Pago|Parcialmente pago|Em borderô"
			cImp := cRet
		ElseIf Round(SE2->E2_VALOR, 2) <> Round(nVige, 2)
			cImp := "Destino possui movimentos posteriores"
		EndIf
	Else
		SE1->(DbSetOrder(1))
		If !SE1->(DbSeek(cChave))
			cImp := "Destino indisponível"
			Return "Não encontrado"
		EndIf
		If SE1->E1_SALDO == 0
			cRet := "Baixado"
		ElseIf SE1->E1_SALDO < SE1->E1_VALOR
			cRet := "Parcialmente baixado"
		ElseIf !Empty(SE1->E1_NUMBOR)
			cRet := "Em borderô"
		Else
			cRet := "Disponível"
		EndIf
		If cRet $ "Baixado|Parcialmente baixado|Em borderô"
			cImp := cRet
		ElseIf Round(SE1->E1_VALOR, 2) <> Round(nVige, 2)
			cImp := "Destino possui movimentos posteriores"
		EndIf
	EndIf
	If cStZT2 == "R" .And. Empty(cImp)
		cRet += " (reduzido)"
	EndIf
Return cRet

// Retorno da simulação: pernas previstas, sem gravação
Static Function fRetSim(aOri, aDes, aLeg)
	Local oRet  := JsonObject():New()
	Local aRetL := {}
	Local oItem := Nil
	Local nI    := 0
	For nI := 1 To Len(aLeg)
		oItem := JsonObject():New()
		oItem["perna"]   := aLeg[nI][L_PERNA]
		oItem["tpmov"]   := aLeg[nI][L_TPMOV]
		oItem["origem"]  := fTitTxt(aOri[aLeg[nI][L_ORI]])
		oItem["partori"] := AllTrim(aOri[aLeg[nI][L_ORI]][O_CLIFOR]) + "/" + AllTrim(aOri[aLeg[nI][L_ORI]][O_LOJA]) + " - " + aOri[aLeg[nI][L_ORI]][O_NOME]
		oItem["destino"] := Iif(aLeg[nI][L_DES] > 0, StrZero(aLeg[nI][L_DES], 3), "")
		oItem["partdes"] := Iif(aLeg[nI][L_DES] > 0, AllTrim(aDes[aLeg[nI][L_DES]][D_CLIFOR]) + "/" + AllTrim(aDes[aLeg[nI][L_DES]][D_LOJA]) + ;
		                    " - " + aDes[aLeg[nI][L_DES]][D_NOME], "")
		oItem["valor"]   := aLeg[nI][L_VALOR]
		oItem["motivo"]  := aLeg[nI][L_MOT]
		aAdd(aRetL, oItem)
	Next nI
	oRet["ok"]     := .T.
	oRet["id"]     := ""
	oRet["msg"]    := "Simulação: " + cValToChar(Len(aLeg)) + " perna(s)."
	oRet["pernas"] := aRetL
Return oRet

// ---------- auxiliares ----------
Static Function fDestrava(cAlias, aRec)
	Local nI := 0
	For nI := 1 To Len(aRec)
		(cAlias)->(DbGoTo(aRec[nI]))
		(cAlias)->(MsUnlock())
	Next nI
Return Nil

Static Function fLogAuto()
	Local aLog := GetAutoGRLog()
	Local cRet := ""
	Local nI   := 0
	For nI := 1 To Len(aLog)
		If !Empty(aLog[nI])
			cRet += AllTrim(aLog[nI]) + " "
		EndIf
	Next nI
Return Iif(Empty(cRet), "sem detalhe no log da rotina automática (ver o arquivo sc*.log do servidor)", Left(cRet, 800))

Static Function fVal(nVal)
Return "R$ " + AllTrim(Transform(nVal, "@E 9,999,999,999,999.99"))

Static Function fTitTxt(aO)
Return AllTrim(aO[O_FIL]) + " " + AllTrim(aO[O_PREF]) + " " + AllTrim(aO[O_NUM]) + Iif(Empty(aO[O_PARC]), "", "/" + AllTrim(aO[O_PARC])) + " " + AllTrim(aO[O_TIPO])

Static Function fTitPos(lCP)
	If lCP
		Return "Título " + AllTrim(SE1->E1_FILIAL) + " " + AllTrim(SE1->E1_PREFIXO) + " " + AllTrim(SE1->E1_NUM) + " " + AllTrim(SE1->E1_TIPO)
	EndIf
Return "Título " + AllTrim(SE2->E2_FILIAL) + " " + AllTrim(SE2->E2_PREFIXO) + " " + AllTrim(SE2->E2_NUM) + " " + AllTrim(SE2->E2_TIPO)

Static Function fDesTxt(lCP)
	If lCP
		Return AllTrim(SE2->E2_PREFIXO) + " " + AllTrim(SE2->E2_NUM) + " (" + AllTrim(SE2->E2_FORNECE) + "/" + AllTrim(SE2->E2_LOJA) + ")"
	EndIf
Return AllTrim(SE1->E1_PREFIXO) + " " + AllTrim(SE1->E1_NUM) + " (" + AllTrim(SE1->E1_CLIENTE) + "/" + AllTrim(SE1->E1_LOJA) + ")"

Static Function fNomePart(lCli, cCod, cLoja, cPadrao)
	Local cRet := ""
	If lCli
		cRet := Posicione("SA1", 1, xFilial("SA1") + cCod + cLoja, "A1_NOME")
	Else
		cRet := Posicione("SA2", 1, xFilial("SA2") + cCod + cLoja, "A2_NOME")
	EndIf
Return AllTrim(Iif(Empty(cRet), cPadrao, cRet))

// Variáveis públicas de tipos do Financeiro (MVABATIM, MVPROVIS, MVPAGANT, MVRECANT, MV_CPNEG, MV_CRNEG)
Static Function fMV(cVar)
	Local cRet := ""
	If Type(cVar) == "C"
		cRet := &(cVar)
	ElseIf cVar == "MVABATIM"
		cRet := "AB-|FB-|FC-|FU-|IR-|IN-|IS-|PI-|CF-|CS-|FE-|IV-"
	ElseIf cVar == "MVPROVIS"
		cRet := "PR "
	ElseIf cVar == "MVPAGANT"
		cRet := "PA "
	ElseIf cVar == "MVRECANT"
		cRet := "RA "
	ElseIf cVar == "MV_CPNEG"
		cRet := "NDF"
	ElseIf cVar == "MV_CRNEG"
		cRet := "NCC"
	EndIf
Return cRet
