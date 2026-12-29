#Include "Protheus.ch"

// Chamado 001021 - estaticas do fonte (por thread)
Static __cCacheArq := ""   // filial + FI0_IDARQ do arquivo da ultima ZI0 localizada
Static __cCacheId  := ""   // ZI0_ID correspondente
Static __lAvisoDic := .F.  // aviso de dicionario sem ZI0_IDARQ ja emitido
Static __nZI1Rec   := 0    // RECNO da ZI1 da linha em processamento
Static __cZI1Chv   := ""   // chave da linha (IDCNAB|ocorrencia) do RECNO acima
Static __cZI0Exe   := ""   // Chamado 001078 - ZI0_ID ja marcado como arquivo em leitura nesta thread

/*/{Protheus.doc} F200VAR
Ponto de entrada do retorno CNAB a receber (FINA200 / FINA205): grava uma
ZI1 por linha de detalhe do arquivo de retorno (base da tela FEBA).

Chamada no fonte padrao (fA200Ger), uma vez por linha de detalhe, logo
depois de montar o aValores e ANTES de posicionar a SEB e de localizar o
titulo na SE1 (roda tambem para titulo inexistente). Fora de transacao.
A FI0 do arquivo em processamento ja esta posicionada (Fa200GrvLog).

PARAMIXB = {aValores}:
    [01] cNumTit (IDCNAB)  [02] dBaixa     [03] cTipo      [04] cNsNum
    [05] nDespes           [06] nDescont   [07] nAbatim    [08] nValRec
    [09] nJuros            [10] nMulta     [11] nOutrDesp  [12] nValCc
    [13] dDataCred         [14] cOcorr     [15] cMotBan    [16] xBuffer
    [17] dDtVc             [18] aBuffer (CNAB modelo 2)

Cabecalho ZI0 (Chamado 001021):
  - Pela FINA205 (Schedule) nao existe o U_xFina200 para criar a ZI0: este
    PE localiza a ZI0 do arquivo por ZI0_IDARQ = FI0_IDARQ e, se nao
    existir, cria. Reprocessamento do mesmo arquivo (mesmo IDARQ) reaproveita
    a mesma ZI0. Nao grava nada na FI0 (tabela padrao).
  - Dentro do U_xFina200 mantem o comportamento anterior: usa a ZI0 criada e
    posicionada pelo job (o job grava FI0_XZI0ID com ela).
  - Sem o campo ZI0_IDARQ no dicionario, tambem mantem o comportamento
    anterior (ZI0 posicionada).

A classificacao (ZI1_XCODST) NAO e feita aqui: a SEB ainda nao esta
posicionada. Fica para o FA200POS / reconciliacao (Chamado 001021).
O RECNO da ZI1 gravada fica disponivel para os PEs seguintes da mesma linha
via U_F2VARZI1(cNumTit, cOcorr).

Retorna o proprio aValores, sem alteracao. Qualquer erro e apenas
registrado no console, para nunca interromper o processamento do arquivo.

@type    Function
@author  Nao identificado (fonte original sem cabecalho)
@return  Array, aValores recebido, sem alteracao (Nil se o PARAMIXB vier invalido)
@history 25/11/2026; Wanderley M Silva; Chamado 001021 (ID213 FEBA) - cria/localiza a ZI0 do arquivo por FI0_IDARQ (caminho FINA205), grava ZI1_DTVENC e ZI1_XTRAT, guarda o RECNO da ZI1 para F200TIT/FA200POS e protege o PE com Begin Sequence.
@history 01/12/2026; Wanderley M Silva; Chamado 001021 - ZI0 nova com filial de processamento, tipo (automatico/manual) e data/hora do arquivo de retorno.
@history 17/12/2026; Wanderley M Silva; Chamado 001078 - na primeira linha lida do arquivo grava ZI0_STATUS = E (erro de processamento); so o F200FIM, no fim da leitura, recalcula a situacao (U_FEBAZI0T). Se o processamento cair no meio, o arquivo fica com erro na FEBA.
/*/
User Function F200VAR()
	Local aLine     := {}
	Local aAreaSE1  := SE1->(FWGetArea())
	Local aAreaFI0  := FI0->(FWGetArea())
	Local aAreaZI0  := ZI0->(FWGetArea())
	Local bErro     := ErrorBlock({|e| Break(e)})
	Local oErro     := Nil
	Local cZI0Id    := ""
	Local cIdArq    := ""

	If ValType(PARAMIXB) == "A" .And. Len(PARAMIXB) > 0 .And. ValType(PARAMIXB[1]) == "A"
		aLine := PARAMIXB[1]
	EndIf

	// Chamado 001021 - limpa o RECNO da linha anterior antes de qualquer gravacao
	fSetZI1(0, "")

	Begin Sequence
		If Len(aLine) < 16
			Conout("[F200VAR > FEBA] Linha de retorno com estrutura inesperada (" + cValToChar(Len(aLine)) + " posicoes) - ZI1 nao gravada.")
		Else
			cIdArq := FI0->FI0_IDARQ

			// Chamado 001021 - cabecalho ZI0 do arquivo (ver cabecalho do fonte)
			cZI0Id := fZI0Arq(cIdArq)
			// Chamado 001078 - arquivo em leitura fica com erro ate o F200FIM
			fMarcaE(cZI0Id)

			//cNumTit, dBaixa, cTipo, cNsNum, nDespes, nDescont, nAbatim, nValRec, nJuros, nMulta, nOutrDesp, nValCc, dDataCred, cOcorr, cMotBan, xBuffer, dDtVc
			RecLock("ZI1",.T.)
			ZI1->ZI1_FILIAL := xFilial("ZI1")
			ZI1->ZI1_NUMTIT := aLine[1]
			ZI1->ZI1_DTBX   := aLine[2]
			ZI1->ZI1_TIPO   := aLine[3]
			ZI1->ZI1_NSNUM  := aLine[4]
			ZI1->ZI1_DESPES := aLine[5]
			ZI1->ZI1_DESCON := aLine[6]
			ZI1->ZI1_ABATIM := aLine[7]
			ZI1->ZI1_VALREC := aLine[8]
			ZI1->ZI1_JUROS  := aLine[9]
			ZI1->ZI1_MULTA  := aLine[10]
			ZI1->ZI1_OUTDES := aLine[11]
			ZI1->ZI1_VALCRE := aLine[12]
			ZI1->ZI1_DTCRED := aLine[13]
			ZI1->ZI1_OCORR  := aLine[14]
			ZI1->ZI1_MOTBX  := aLine[15]
			ZI1->ZI1_LINHA  := aLine[16]
			ZI1->ZI1_IDARQ  := cIdArq
			ZI1->ZI1_ZI0ID  := cZI0Id

			// Chamado 001021 - vencimento (posicao 17; vem vazio se o .RET nao tiver a posicao)
			If ZI1->(FieldPos("ZI1_DTVENC")) > 0 .And. Len(aLine) >= 17 .And. ValType(aLine[17]) == "D"
				ZI1->ZI1_DTVENC := aLine[17]
			EndIf

			// Chamado 001021 - nasce pendente; a classificacao (FA200POS) e a
			// reconciliacao definem XCODST/XTRAT. Nunca nasce como sucesso.
			If ZI1->(FieldPos("ZI1_XTRAT")) > 0
				ZI1->ZI1_XTRAT := "P"
			EndIf
			ZI1->(MsUnlock())

			// Chamado 001021 - RECNO para os PEs seguintes da mesma linha
			fSetZI1(ZI1->(Recno()), fChvLin(aLine[1], aLine[14]))
		EndIf
	Recover Using oErro
		ZI1->(MsUnlock())
		ZI0->(MsUnlock())
		Conout("[F200VAR > FEBA] Falha ao gravar ZI1 do retorno CNAB (IDCNAB " + ;
			IIf(Len(aLine) >= 1, AllTrim(cValToChar(aLine[1])), "?") + "): " + ;
			IIf(ValType(oErro) == "O", oErro:Description, "erro não identificado"))
	End Sequence

	ErrorBlock(bErro)

	SE1->(FWRestArea(aAreaSE1))
	FI0->(FWRestArea(aAreaFI0))
	ZI0->(FWRestArea(aAreaZI0))

// Chamado 001021 - com PARAMIXB invalido devolve Nil: um array vazio faria o
// padrao substituir o aValores (aClone do retorno)
Return IIf(Len(aLine) > 0, aLine, Nil)

/*/{Protheus.doc} fZI0Arq
Retorna o ZI0_ID do cabecalho do arquivo de retorno em processamento.
- Dentro do U_xFina200, ou sem o campo ZI0_IDARQ no dicionario: ZI0
  posicionada (comportamento anterior ao Chamado 001021).
- Caso contrario: localiza por ZI0_IDARQ (cache por thread, SQL na
  primeira linha do arquivo) e, se nao existir, cria a ZI0.
@type    Static Function
@author  Wanderley M Silva
@since   25/11/2026
@param   cIdArq, Character, FI0_IDARQ do arquivo em processamento
@return  Character, ZI0_ID (vazio se nao for possivel identificar o arquivo)
@history 01/12/2026; Wanderley M Silva; Chamado 001021 - grava ZI0_FILPRC, ZI0_TPPROC e ZI0_DTREC/ZI0_HRREC (data e hora do arquivo na pasta de entrada, MV_PAR04 da FINA200 - padrao:FINA205.PRW:194, padrao:FINA200.PRX:876).
@history 02/12/2026; Wanderley M Silva; Chamado 001021 - deixa de gravar ZI0_DTREC/ZI0_HRREC: a data de alteracao do arquivo nao e o recebimento pela VAN (AJ05 dos ajustes V01 do Eder).
/*/
Static Function fZI0Arq(cIdArq)
	Local cZI0Id    := ""
	Local cAliasQry := ""
	Local cQuery    := ""
	Local cChvCache := ""

	// Caminho do U_xFina200: o job ja criou e posicionou a ZI0 deste arquivo
	If FwIsInCallStack("U_XFINA200")
		Return ZI0->ZI0_ID
	EndIf

	If ZI0->(FieldPos("ZI0_IDARQ")) == 0
		If !__lAvisoDic
			__lAvisoDic := .T.
			Conout("[F200VAR > FEBA] Campo ZI0_IDARQ nao existe no dicionario - ZI1 vinculada a ZI0 posicionada (comportamento anterior ao Chamado 001021).")
		EndIf
		Return ZI0->ZI0_ID
	EndIf

	If Empty(cIdArq)
		Conout("[F200VAR > FEBA] FI0 nao posicionada no arquivo em processamento - ZI1 gravada sem ZI0.")
		Return ""
	EndIf

	cChvCache := xFilial("ZI0") + cIdArq

	// Mesmo arquivo da linha anterior: reaproveita sem nova consulta
	If cChvCache == __cCacheArq .And. !Empty(__cCacheId)
		Return __cCacheId
	EndIf

	cQuery := "SELECT ZI0_ID FROM " + RetSqlName("ZI0") + " "
	cQuery += " WHERE ZI0_FILIAL = '" + xFilial("ZI0") + "' "
	cQuery += "   AND ZI0_IDARQ = '" + PadR(cIdArq, GetSX3Cache("ZI0_IDARQ", "X3_TAMANHO")) + "' "
	cQuery += "   AND D_E_L_E_T_ = ' ' "
	cQuery += " ORDER BY ZI0_ID "

	cAliasQry := GetNextAlias()
	MPSysOpenQuery(ChangeQuery(cQuery), cAliasQry)

	If (cAliasQry)->(!EoF())
		cZI0Id := (cAliasQry)->ZI0_ID
	EndIf
	(cAliasQry)->(DbCloseArea())

	// Primeira linha do arquivo (e arquivo nunca processado): cria a ZI0
	If Empty(cZI0Id)
		cZI0Id := GetSXENum("ZI0", "ZI0_ID")

		RecLock("ZI0", .T.)
		ZI0->ZI0_FILIAL := xFilial("ZI0")
		ZI0->ZI0_ID     := cZI0Id
		ZI0->ZI0_IDARQ  := cIdArq
		ZI0->ZI0_NARQ   := AllTrim(FI0->FI0_ARQ)   // somente o nome: a FINA205 move o arquivo depois
		ZI0->ZI0_DATA   := Date()
		ZI0->ZI0_HORA   := Time()
		ZI0->ZI0_QTDARQ := 1
		// Chamado 001021 - filial e tipo do processamento (o recebimento nao e a data do arquivo - AJ05)
		If ZI0->(FieldPos("ZI0_TPPROC")) > 0
			ZI0->ZI0_FILPRC := cFilAnt
			ZI0->ZI0_TPPROC := IIf(IsBlind() .And. !FwIsInCallStack("U_C68RETJB"), "A", "M")
		EndIf
		ZI0->(MsUnlock())

		ConfirmSX8()
	EndIf

	__cCacheArq := cChvCache
	__cCacheId  := cZI0Id

Return cZI0Id

/*/{Protheus.doc} F2VARZI1
Devolve o RECNO da ZI1 gravada pelo F200VAR para a linha de retorno em
processamento, para os PEs seguintes da mesma linha (FA200POS, F200TIT)
posicionarem sem depender da ZI1 corrente.
Com IDCNAB/ocorrencia (ex.: FA200POS, que recebe o aValores): so devolve
o RECNO se a chave for a mesma da linha gravada; senao devolve 0.
Sem argumentos (ex.: F200TIT, que nao recebe parametros): devolve o RECNO
da linha em processamento. E seguro porque o F200VAR zera o RECNO no
inicio de cada linha: se a gravacao da linha atual falhou, devolve 0.
@type    User Function
@author  Wanderley M Silva
@since   25/11/2026
@param   cNumTit, Character, aValores[1] (IDCNAB da linha) - opcional
@param   cOcorr , Character, aValores[14] (ocorrencia do banco) - opcional
@return  Numeric, RECNO da ZI1 ou 0
/*/
User Function F2VARZI1(cNumTit, cOcorr)
	If cNumTit == Nil
		Return __nZI1Rec
	EndIf
Return fGetZI1(fChvLin(cNumTit, cOcorr))

/*/{Protheus.doc} fChvLin
Chave de conferencia da linha (IDCNAB + ocorrencia), usada para garantir
que o RECNO guardado e da mesma linha.
@type    Static Function
@author  Wanderley M Silva
@since   25/11/2026
@param   cNumTit, Character, IDCNAB da linha
@param   cOcorr , Character, Ocorrencia do banco
@return  Character, chave da linha
/*/
Static Function fChvLin(cNumTit, cOcorr)
Return AllTrim(cValToChar(cNumTit)) + "|" + AllTrim(cValToChar(cOcorr))

/*/{Protheus.doc} fSetZI1
Guarda o RECNO da ZI1 da linha em processamento (variavel estatica do
fonte, por thread).
@type    Static Function
@author  Wanderley M Silva
@since   25/11/2026
@param   nRec  , Numeric  , RECNO da ZI1 (0 = nenhum)
@param   cChave, Character, chave da linha (fChvLin)
@return  Nil
/*/
Static Function fSetZI1(nRec, cChave)
	__nZI1Rec := nRec
	__cZI1Chv := cChave

Return Nil

/*/{Protheus.doc} fGetZI1
Devolve o RECNO guardado por fSetZI1 se a chave conferir.
@type    Static Function
@author  Wanderley M Silva
@since   25/11/2026
@param   cChave, Character, chave da linha (fChvLin)
@return  Numeric, RECNO da ZI1 ou 0
/*/
Static Function fGetZI1(cChave)
Return IIf(__nZI1Rec > 0 .And. cChave == __cZI1Chv, __nZI1Rec, 0)

/*/{Protheus.doc} fMarcaE
Chamado 001078 - marca o cabecalho (ZI0) do arquivo em leitura com a
situacao E (erro de processamento), uma vez por arquivo e por thread. A
U_FEBAZI0T (FEBARECO.prw) mantem o E e so o recalcula quando chamada pelo
F200FIM, que o padrao executa ao fim da leitura (padrao:FINA200.PRX:2434).
Se o processamento cair antes do fim (ex.: erro em PE dentro da baixa), o
arquivo fica com erro na FEBA, em vez de parecer concluido com as linhas
lidas ate a queda.
@type    Static Function
@author  Wanderley M Silva
@since   17/12/2026
@param   cZI0Id, Character, ZI0_ID do arquivo em leitura
@return  Nil
/*/
Static Function fMarcaE(cZI0Id)
	Local aAreaZI0  := ZI0->(FWGetArea())
	Local cAliasQry := ""
	Local cQuery    := ""
	Local nRec      := 0

	If Empty(cZI0Id) .Or. cZI0Id == __cZI0Exe .Or. ZI0->(FieldPos("ZI0_STATUS")) == 0
		Return Nil
	EndIf
	__cZI0Exe := cZI0Id

	// Caminho do U_xFina200: ZI0 ja posicionada; FINA205: localiza pelo ID
	If !ZI0->(Eof()) .And. ZI0->ZI0_ID == cZI0Id
		nRec := ZI0->(Recno())
	Else
		cQuery := "SELECT R_E_C_N_O_ RECZI0 FROM " + RetSqlName("ZI0") + " "
		cQuery += " WHERE ZI0_FILIAL = '" + xFilial("ZI0") + "' "
		cQuery += "   AND ZI0_ID = '" + cZI0Id + "' "
		cQuery += "   AND D_E_L_E_T_ = ' ' "

		cAliasQry := GetNextAlias()
		MPSysOpenQuery(ChangeQuery(cQuery), cAliasQry)
		If (cAliasQry)->(!EoF())
			nRec := Val(cValToChar((cAliasQry)->RECZI0))
		EndIf
		(cAliasQry)->(DbCloseArea())
	EndIf

	If nRec > 0
		ZI0->(DbGoTo(nRec))
		If !ZI0->(Eof())
			RecLock("ZI0", .F.)
			ZI0->ZI0_STATUS := "E"
			ZI0->(MsUnlock())
		EndIf
	EndIf

	ZI0->(FWRestArea(aAreaZI0))

Return Nil
