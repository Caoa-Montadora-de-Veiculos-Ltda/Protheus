#Include 'Protheus.ch'
#Include 'FileIO.ch'
///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
/*/{Protheus.doc} ZFINF053
Gera movimentação bancária automática no banco dólar para títulos em moeda estrangeira

Chamada pelo ponto de entrada:
- FA080TIT: Baixa Manual de Contas a Pagar (FINA080)

Funcionalidade:
- Quando um título a PAGAR em moeda 2 (dólar) é baixado, gera automaticamente
  um movimento bancário a RECEBER no banco dólar (entrada de dólar)
- O movimento a PAGAR no banco de origem é gerado automaticamente pelo sistema

@type User Function
@author Patini
@since 26/12/2025
@version 3.0

@return lRet - Lógico - .T. se processou com sucesso ou .F. se houve erro

Momento de execução: Após confirmação da baixa do título

Parâmetros necessários (SuperGetMV):
- CAOBCODOL: Código do banco dólar (ex: "DOL")
- CAOAGDOL: Agência do banco dólar (ex: "0177")
- CAOCONTDOL: Conta do banco dólar (ex: "DOLAR")
- CAOHISTMB: Histórico padrão para movimento bancário (ex: "COMPRA DE DOLAR")

Observações:
- A natureza financeira é copiada do título original (SE2->E2_NATUREZ)
- O valor utilizado é o saldo do título (SE2->E2_SALDO)
- Valida a existência do banco dólar no cadastro (SA6) via query
- necessário cadastrar o banco dólar no SA6 pois o execauto irá validar tanto na inclusão quanto na exclusão do movimento bancário
- fontes utilizados no processo: zfinf053/pe_fa080can/fa080tit
/*/
/////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
User Function ZFINF053()
	Local lRet          := .T.
	Local aArea         := GetArea()
	Local aAreaSE2      := SE2->(GetArea())
	Local aAreaSE5      := SE5->(GetArea())
	Local aFINA100      := {}
	Local cBancoDol     := ""
	Local cAgenciaDol   := ""
	Local cContaDol     := ""
	Local cHistorico    := ""
	Local cNatureza     := ""
	Local nValorMoeda   := 0
	Local nMoeda        := 0
	Local cPrefixo      := ""
	Local cNumero       := ""
	Local cParcela      := ""
	Local cTipo         := ""
	Local cCliFor       := ""
	Local cLoja         := ""
	Local dDataBaixa    := dDataBase
	Local aLogErro      := {}
	Local nX            := 0

	Private lMsErroAuto := .F.

	// Busca dados do título no SE2 (já está posicionado)
	If SE2->(EOF()) .Or. SE2->(BOF())
		RestArea(aAreaSE5)
		RestArea(aAreaSE2)
		RestArea(aArea)
		Return .T.
	EndIf
	
	// Verifica se o título está em DÓLAR (moeda 2)
	nMoeda := SE2->E2_MOEDA
	If nMoeda <> 2
		RestArea(aAreaSE5)
		RestArea(aAreaSE2)
		RestArea(aArea)
		Return .T.
	EndIf
	
	// Busca dados do título
	cPrefixo   := SE2->E2_PREFIXO
	cNumero    := SE2->E2_NUM
	cParcela   := SE2->E2_PARCELA
	cTipo      := SE2->E2_TIPO
	cCliFor    := SE2->E2_FORNECE
	cLoja      := SE2->E2_LOJA
	dDataBaixa := dDataBase
	nValorMoeda := SE2->E2_SALDO  // Valor na moeda do título

	// Busca parâmetros do banco dólar
	cBancoDol   := AllTrim(SuperGetMV("CAOBCODOL", .F., "DOL"))
	cAgenciaDol := AllTrim(SuperGetMV("CAOAGDOL", .F., "0177"))
	cContaDol   := AllTrim(SuperGetMV("CAOCONTDOL", .F., "DOLAR"))
	cHistorico  := AllTrim(SuperGetMV("CAOHISTMB", .F., "COMPRA DE DOLAR"))
	cNatureza   := SE2->E2_NATUREZ//AllTrim(SuperGetMV("CAONATURZ", .F., "99999"))
	
	// Valida parâmetros
	If Empty(cBancoDol) .Or. Empty(cAgenciaDol) .Or. Empty(cContaDol)
		RestArea(aAreaSE5)
		RestArea(aAreaSE2)
		RestArea(aArea)
		Return .F.
	EndIf

	// Valida se o banco existe no SA6 via query
	BeginSQL Alias "QRYSA6"
		SELECT A6_COD, A6_AGENCIA, A6_NUMCON
		FROM %Table:SA6% SA6
		WHERE SA6.A6_FILIAL = %xFilial:SA6%
			AND SA6.A6_COD = %Exp:AllTrim(cBancoDol)%
			AND SA6.A6_AGENCIA = %Exp:AllTrim(cAgenciaDol)%
			AND SA6.A6_NUMCON = %Exp:AllTrim(cContaDol)%
			AND SA6.%NotDel%
	EndSQL
	
	If QRYSA6->(EOF())
		QRYSA6->(DbCloseArea())
		RestArea(aAreaSE5)
		RestArea(aAreaSE2)
		RestArea(aArea)
		Return .F.
	EndIf
	
	// Garante que usa os valores do cadastro
	cBancoDol   := QRYSA6->A6_COD
	cAgenciaDol := QRYSA6->A6_AGENCIA
	cContaDol   := QRYSA6->A6_NUMCON
	
	QRYSA6->(DbCloseArea())

	// Verifica se é cancelamento ou inclusão
	If AtIsRotina("FA080CAN") // Cancelamento - EXCLUIR movimento
		
		u_fGravaLog("[ZFINF053] Excluindo movimento - Titulo: " + cPrefixo + "/" + cNumero + "/" + cParcela)

		// Busca a movimentação bancária a RECEBER para excluir
		SE5->(DbSetOrder(7)) // E5_FILIAL+E5_PREFIXO+E5_NUMERO+E5_PARCELA+E5_TIPO+E5_CLIFOR+E5_LOJA+E5_SEQ
		If SE5->(DbSeek(xFilial("SE5") + cPrefixo + cNumero + cParcela + "R" + cCliFor + cLoja))
			// Posiciona no registro da movimentação bancária a RECEBER
			While SE5->(!EOF()) .And. ;
					SE5->E5_FILIAL  == xFilial("SE5") .And. ;
					SE5->E5_PREFIXO == cPrefixo .And. ;
					SE5->E5_NUMERO  == cNumero .And. ;
					SE5->E5_PARCELA == cParcela .And. ;
					SE5->E5_TIPO    == "R" .And. ;
					SE5->E5_CLIFOR  == cCliFor .And. ;
					SE5->E5_LOJA    == cLoja

				// Verifica se é a movimentação do banco dólar
				If SE5->E5_BANCO == cBancoDol .And. ;
						SE5->E5_AGENCIA == cAgenciaDol .And. ;
						SE5->E5_CONTA == cContaDol .And. ;
						SE5->E5_RECPAG == "R"

					u_fGravaLog("[ZFINF053] Registro encontrado - RECNO: " + AllTrim(Str(SE5->(Recno()))))

					// Monta array para exclusão
					aFINA100 := {}

					aAdd(aFINA100, {"E5_DATA"    , SE5->E5_DATA    , Nil})
					aAdd(aFINA100, {"E5_MOEDA"   , SE5->E5_MOEDA   , Nil})
					aAdd(aFINA100, {"E5_VALOR"   , SE5->E5_VALOR   , Nil})
					aAdd(aFINA100, {"E5_NATUREZ" , SE5->E5_NATUREZ , Nil})
					aAdd(aFINA100, {"E5_BANCO"   , SE5->E5_BANCO   , Nil})
					aAdd(aFINA100, {"E5_AGENCIA" , SE5->E5_AGENCIA , Nil})
					aAdd(aFINA100, {"E5_CONTA"   , SE5->E5_CONTA   , Nil})
					aAdd(aFINA100, {"E5_HISTOR"  , SE5->E5_HISTOR  , Nil})
					aAdd(aFINA100, {"E5_TIPOLAN" , SE5->E5_TIPOLAN , Nil})

					u_fGravaLog("[ZFINF053] Array montado com " + AllTrim(Str(Len(aFINA100))) + " elementos")

					// Executa o ExecAuto FINA100 - EXCLUSÃO
					MSExecAuto({|x,y,z| FinA100(x,y,z)}, 0, aFINA100, 5) // 5 = Exclusão

					Exit
				EndIf

				SE5->(DbSkip())
			EndDo
		Else
			u_fGravaLog("[ZFINF053] Movimento nao encontrado para exclusao")
		EndIf
		
	Else  // Baixa normal - INCLUIR movimento
		
		u_fGravaLog("[ZFINF053] Gerando movimento - Titulo: " + cPrefixo + "/" + cNumero + "/" + cParcela)
		
		// Monta array para ExecAuto FINA100
		aFINA100 := {}
        aAdd(aFINA100, {"E5_FILIAL"  , xFilial("SE5")          , Nil})
        aAdd(aFINA100, {"E5_TIPO"    , SE2->E2_TIPO            , Nil})
		aAdd(aFINA100, {"E5_DATA"    , dDataBaixa              , Nil})
		aAdd(aFINA100, {"E5_MOEDA"   , "M" + AllTrim(Str(SE2->E2_MOEDA)), Nil})
		aAdd(aFINA100, {"E5_VALOR"   , nValorMoeda             , Nil})
        aAdd(aFINA100, {"E5_VLMOED2" , nValorMoeda             , Nil})
		aAdd(aFINA100, {"E5_NATUREZ" , cNatureza               , Nil})
		aAdd(aFINA100, {"E5_BANCO"   , cBancoDol               , Nil})
		aAdd(aFINA100, {"E5_AGENCIA" , cAgenciaDol             , Nil})
		aAdd(aFINA100, {"E5_CONTA"   , cContaDol               , Nil})
		aAdd(aFINA100, {"E5_VENCTO"  , dDataBaixa              , Nil})
		aAdd(aFINA100, {"E5_BENEF"   , ""                      , Nil})
		aAdd(aFINA100, {"E5_HISTOR"  , cHistorico + " - TIT: " + AllTrim(cPrefixo) + "/" + AllTrim(cNumero), Nil})
		aAdd(aFINA100, {"E5_RECPAG"  , "R"                     , Nil})
		
		// Entidades contábeis
		/*If CtbInUse()
			aAdd(aFINA100, {"E5_CCD"     , If(!Empty(SE2->E2_CCD), SE2->E2_CCD, "")       , Nil})
			aAdd(aFINA100, {"E5_CCC"     , If(!Empty(SE2->E2_CCC), SE2->E2_CCC, "")       , Nil})
			aAdd(aFINA100, {"E5_ITEMC"   , If(!Empty(SE2->E2_ITEMCTA), SE2->E2_ITEMCTA, "OU"), Nil})
			aAdd(aFINA100, {"E5_ITEMD"   , If(!Empty(SE2->E2_ITEMCTA), SE2->E2_ITEMCTA, "OU"), Nil})
			aAdd(aFINA100, {"E5_CLVLCR"  , If(!Empty(SE2->E2_CLVL), SE2->E2_CLVL, "")     , Nil})
			aAdd(aFINA100, {"E5_CLVLDB"  , If(!Empty(SE2->E2_CLVL), SE2->E2_CLVL, "")     , Nil})
		EndIf*/
		
		aAdd(aFINA100, {"NCTBONLINE" , 2                       , Nil})

		// Gera movimento a RECEBER
		MSExecAuto({|x,y,z| FinA100(x,y,z)}, 0, aFINA100, 4)
		
	EndIf

	// Verifica se houve erro
	If lMsErroAuto
		u_fGravaLog("[ZFINF053] ========================================")
		u_fGravaLog("[ZFINF053] ERRO AO PROCESSAR MOVIMENTO BANCARIO!")
		u_fGravaLog("[ZFINF053] ========================================")
		
		// Grava log detalhado do erro
		aLogErro := GetAutoGRLog()
		If Len(aLogErro) > 0
			For nX := 1 To Len(aLogErro)
				u_fGravaLog("[ZFINF053] " + aLogErro[nX])
			Next nX
		Else
			u_fGravaLog("[ZFINF053] Nenhum detalhe de erro disponivel")
		EndIf
		
		u_fGravaLog("[ZFINF053] ========================================")
		
		// Mostra erro na tela para o usuário
		MostraErro()
		
		lRet := .F.
	Else
		u_fGravaLog("[ZFINF053] Movimento processado com SUCESSO!")
		lRet := .T.
	EndIf

	RestArea(aAreaSE5)
	RestArea(aAreaSE2)
	RestArea(aArea)

Return lRet


/*/{Protheus.doc} u_fGravaLog
Grava log em arquivo texto
@type Static Function
@author Patini
@since 29/12/2025
@param cMensagem, character, Mensagem a ser gravada no log
/*/
User Function fGravaLog(cMensagem)
	Local cPastaBase := "C:\protheus\"
	Local cPastaLog  := "C:\protheus\log\"
	Local cNomeArq   := "ZFINF053_" + DToS(Date()) + ".log"
	Local cArqFull   := cPastaLog + cNomeArq
	Local nHandle    := 0
	Local cLinha     := ""
	Static lPrimeiraVez := .T.

	// Cria diretório base se não existir
	If !ExistDir(cPastaBase)
		MakeDir(cPastaBase)
	EndIf
	
	// Cria diretório log se não existir
	If !ExistDir(cPastaLog)
		MakeDir(cPastaLog)
	EndIf

	// Se é a primeira vez, exclui o arquivo anterior se existir
	If lPrimeiraVez
		If File(cArqFull)
			FErase(cArqFull)
		EndIf
		lPrimeiraVez := .F.
	EndIf

	// Monta linha do log com data/hora
	cLinha := DToC(Date()) + " " + Time() + " - " + cMensagem + CRLF

	// Abre arquivo em modo append ou cria novo
	nHandle := FOpen(cArqFull, FO_READWRITE)

	If nHandle == -1
		nHandle := FCreate(cArqFull)
	Else
		FSeek(nHandle, 0, FS_END)
	EndIf

	If nHandle <> -1
		FWrite(nHandle, cLinha)
		FClose(nHandle)
	EndIf

	ConOut(cMensagem)

Return

