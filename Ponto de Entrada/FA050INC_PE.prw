#Include "Totvs.ch"
#include "topconn.ch"
#INCLUDE "TBICONN.CH"

//-----------------------------------------------------------------------------
/*/{Protheus.doc} FA050INC
Ponto de entrada para validações customizadas na inclusão do Contas a Pagar (FINA050),
localizado no momento de confirmação da inclusão (TudoOK).
@type function
@version 3.0
@author Ronaldo.Dantas
@since 13/03/2025
@return _lRet, Logical, Retorna .T. para permitir a inclusão ou .F. para bloquear.
@obs Chamado 733: Gatilho E2_NATUREZ reativado para inclusões automáticas (isBlind).
     Para inclusões manuais (FINA050/FINA750) prevalece a regra de Depto/Finalidade (GAP002).
@history 20/12/2026; Joni ; Chamado 001085 (EIC08-ID01222): PA gerado pela Negociacao da Carta de Credito (F0122216) nasce aprovado
         (E2_XSTAPRO = "A"); E2_XBLOCKP vazio, salvo fornecedor com Bloqueio Administrativo (A2_XMSBLOQ = "1" -> "B").
@history 09/12/2026; Joni ; Chamado 001054 (MIT031 TSC, cenario 246): CP gerado pela Transferencia de Saldos entre Carteiras passa sempre pela alcada,
         sem exigir Departamento/Finalidade e mantendo o Tipo CAOA escolhido na TSC.
@history 30/11/2026; Renato B ; Chamado 001020: titulo incluido pela LSMW (P0100002 U_fProcCrg / PA100002 U_PA10002B) passa pelo WF de aprovacao como a inclusao manual, conforme ZE8_GERAWF.
/*/
//-----------------------------------------------------------------------------
User Function FA050INC()
	//--- Declaração de Variáveis ---
	Local aArea 	 As Array
	Local _lRet		 As Logical
	Local cFunBkp 	 As Character
	Local cMsg    	 As Character
	Local cAliasSE2	 As Character
	Local lJob		 As Logical
	Local cNumtit  	 As Character
	Local cFornece 	 As Character
	Local cLoja    	 As Character
	Local nValtit    As Number
	Local cTipoTit   As Character
	Local nMoeda     As Number
	Local nTxMoeda   As Number
	Local dVencto  	 As Character
	Local cQuery   	 As Character
	Local lAPROV 	 As Logical
    Local lExecAuto  As Logical
	Local cXBLOCKP   As Character
	Local cRotinas   As Character
	Local cGrupVal   As Character
	Local cCodUsr	 As Character
	Local nValMoe1	 As Number
	Local nGap		 As Number
	Local lLsmw		 As Logical	//Chamado 001020
	Local lTSC		 As Logical	//Chamado 001054

	//--- Inicialização de Variáveis ---
	aArea 	  := GetArea()
	_lRet		  := .T.
	cFunBkp   := FunName()
	cMsg      := ""
	lJob	  := Select('SX2') == 0
	cNumtit   := M->E2_NUM
	cFornece  := M->E2_FORNECE
	cLoja     := M->E2_LOJA
	nValtit   := M->E2_VALOR
	cTipoTit  := M->E2_TIPO
	nMoeda    := M->E2_MOEDA
	nTxMoeda  := M->E2_TXMOEDA
	dVencto   := DTOS(M->E2_VENCREA)
	lAPROV 	  := U_CheckWF()
	cCodUsr   := RetCodUsr()
	cXBLOCKP  := SuperGetMv("COA_WFBLCK",.F.,"")
	cRotinas  := Upper(SuperGetMv("COA_WFROTP",.F.,""))
	cGrupVal  := SuperGetMv("FS_C011997",.F.,"002327|002331|002332|002311|002745")
    lExecAuto := isBlind()
	nValMoe1  := 0
	nGap      := 0
	// Chamado 001020: inclusao pela LSMW (P0100002 -> U_fProcCrg / PA100002 -> U_PA10002B -> MsExecAuto FINA050 em thread propria).
	// Nessa thread o FunName() e "RPC", fora da lista FINA050/FINA750/COA_WFROTP; sem isto o titulo da LSMW nascia sem o WF de aprovacao.
	lLsmw     := FwIsInCallStack("U_FPROCCRG") .Or. FwIsInCallStack("U_PA10002B")	//Chamado 001020
	// Chamado 001054: CP de destino gerado pela Transferencia de Saldos entre Carteiras (U_F0192731)
	lTSC      := FwIsInCallStack("U_F0192731")


	//PCCRFO - 15/09/2026 - Bloqueio Administrativo (ID 006)
	If Empty(M->E2_XBLOCKP) .And. Posicione("SA2", 1, xFilial("SA2") + M->E2_FORNECE + M->E2_LOJA, "A2_XMSBLOQ") == "1"
		M->E2_XBLOCKP := "B"
	EndIf

	//-------------------------------------------------------------------
	// Chamado 733 - GAP022: Para inclusões AUTOMÁTICAS (isBlind ou job),
	// executa o comportamento dos gatilhos E2_NATUREZ (seq 001 e 502)
	// que foram removidos do SX7, preenchendo E2_CONTAD e E2_XTPSAP
	// a partir do cadastro de Naturezas (SED).
	// Para inclusões MANUAIS (FINA050/FINA750), esses campos são
	// preenchidos via regra de Depto x Finalidade (P75/P76) — gatilhos
	// E2_XFINAL seq 501-506. Os gatilhos E2_NATUREZ NAO devem existir
	// no SX7 para nao interferir na entrada manual.
	//-------------------------------------------------------------------
	If (lExecAuto .Or. lJob) .And. !Empty(M->E2_NATUREZ)
		M->E2_CONTAD := Posicione("SED", 1, xFilial("SED") + M->E2_NATUREZ, "ED_CONTA")
		If !(lTSC .And. !Empty(M->E2_XTPSAP))	//Chamado 001054: na TSC vale o Tipo CAOA escolhido na tela
			M->E2_XTPSAP := Posicione("SED", 1, xFilial("SED") + M->E2_NATUREZ, "ED_XTIPO")
		EndIf
	EndIf
	//-------------------------------------------------------------------

	//Só Valida caso não seja JOB
	If !lJob

		IF !lExecAuto .and. (FunName() $ "FINA050/FINA750") .And. !lTSC	//Chamado 001054: a TSC nao tem Depto/Finalidade
            _lRet := !EMPTY(M->E2_XDEPTO) .AND. !EMPTY(M->E2_XFINAL)
            
            If !_lRet
                Help(" ",,"FA050INC",,"Os campos DEPARTAMENTO e/ou FINALIDADE não foram preenchidos",1,0,,,,,, {"Estes campos são obrigatórios."})
                RestArea(aArea)
                Return(_lRet)
            EndIf
        EndIF

        IF FWIsInCallStack("fExecTit") //Inclusao de titulo via API REST AUTOWARE - 10/10/2025
			_lRet := .T.
			RestArea(aArea)
			Return _lRet
		ENDIF

		If _lRet .And. Alltrim(cTipoTit) == "PA" .And. FunName() <> "MATA121" .And. (FunName() $ "FINA050/FINA750") .And. !(cCodUsr) $ (cGrupVal)		
			Help( ,, 'Help',, "Obrigatoriamente devido a regras de negocios da Caoa, documentos do tipo PA devem ser incluidos via rotina pedido de compras MATA121", 1, 0 )
			_lRet :=.F.
		else
			IF !FunName() $("EICAP100/XCADP19") //Desconsiderar as trativas para qual for Controle de Cambio, pois a regra é deixar alterar o Titulo conforme GAP-EIC-001
				If fBuscaUnq()

					// Query para verificar duplicidade
					cQuery:=   " SELECT SE2.R_E_C_N_O_ as RECNO  "			       + CRLF
					cQuery+= 	"  FROM  "+ RetSqlName("SE2") + " SE2"			   + CRLF
					cQuery+=	" WHERE E2_FILIAL  = '" + xFilial("SE2") + "' "	   + CRLF
					cQuery+=	"   AND E2_NUM   = '" + cNumtit + "' " 		       + CRLF
					cQuery+=	"   AND E2_TIPO  = '" + cTipoTit + "' " 		       + CRLF			
					cQuery+=	"   AND E2_FORNECE = '" + cFornece + "' " 		   + CRLF
					cQuery+=	"   AND E2_LOJA    = '" + cLoja + "' " 		       + CRLF
					cQuery+=	"   AND E2_VALOR   = " + cValToChar(nValtit) + " "  + CRLF
					cQuery+=	"   AND E2_VENCREA  = '" + dVencto + "' " 		   + CRLF
					cQuery+=	"   AND D_E_L_E_T_ = ' '"
					cQuery+=	" "

					cAliasSE2 := MPSysOpenQuery(cQuery)

					DbSelectArea((cAliasSE2))
					(cAliasSE2)->(DbGoTop())

					If (cAliasSE2)->(!EOF())
						If MsgYesNo("Título já cadastrado com o mesmo Número,  Fornecedor, Valor e Data de Vencimento." +  CRLF + 'Deseja Visualizar o título?' , "Duplicidade Encontrada")
							U_VIEWSE2((cAliasSE2)->RECNO)
							If !MsgYesNo('Deseja Prosseguir com a inclusão mesmo assim?' , "Duplicidade Encontrada")
								_lRet := .F. // Bloqueia a inclusão
								// Mensagem de Help para esclarescer o motivo de interromper a inclusão
								Help( ,, 'Help',, "Inclusão Interrompida, não faz parte da função do contas a pagar", 1, 0 )

								// Alterando lMsErroAuto para .T. (verdadeiro), devido aos casos de integrações ou ExecAuto
								lMsErroAuto := .T.
							Endif
						Else
							If !MsgYesNo("Deseja Prosseguir com a inclusão mesmo sem visualizar o título duplicado?", "Duplicidade Encontrada")
								_lRet := .F. // Bloqueia a inclusão
								// Mensagem de Help para esclarescer o motivo de interromper a inclusão
								Help( ,, 'Help',, "Inclusão Interrompida, não faz parte da função do contas a pagar", 1, 0 )

								// Alterando lMsErroAuto para .T. (verdadeiro), devido aos casos de integrações ou ExecAuto
								lMsErroAuto := .T.
							Endif
						Endif
					Endif

					(cAliasSE2)->(DbCloseArea())
				Else
					MsfInfo("Título já cadastrado com o mesmo Filial + Prefixo + Num + Tipo + Fornecedor + Loja" , "Duplicidade Encontrada")
					_lRet :=.F.
				Endif
			Endif

			If _lRet
				If Findfunction("U_CMVFIN01")
					U_CMVFIN01()
				EndIf
			Endif

			// AJUSTE PARA PERMITIR QUE SEJA GERADO TITULOS COM ZE8_GERAWF = 'N'
			If lAPROV
				lAprov := ( Posicione("ZE8",1,xfilial("ZE8")+M->E2_XTPSAP,"ZE8_GERAWF") == 'S')
			EndIf
			
			// Chamado 001020: no MsExecAuto da LSMW o TudoOk passa duas vezes; a alcada ja gerada nesta inclusao nao se repete
			If lAPROV .And. _lRet .And. M->E2_DESDOBR <> 'S' .And. !(lLsmw .And. M->E2_XSTAPRO == "P")	//Chamado 001020

				If nMoeda <> 1
					nValtit := nValtit * nTxMoeda
				Endif

				if (cFunBkp $ "FINA050 | FINA750 | "+cRotinas) .Or. lLsmw .Or. lTSC //Chamado 001020 / Chamado 001054 (TSC: alcada sempre) //.and. (Alltrim(M->E1_ORIGEM) $ "FINA050 | FINA750 |"+cRotinas)

					cMsg := U_F050Aprov(xFilial("SE2"),M->E2_PREFIXO,M->E2_NUM,M->E2_PARCELA,M->E2_TIPO,M->E2_FORNECE,M->E2_LOJA,nValtit,M->E2_XTPSAP,"SE2",M->E2_MOEDA,M->E2_TXMOEDA)
					If !Empty(cMsg)
						M->E2_XSTAPRO := "P"
						M->E2_XHISTAL := cMsg
						M->E2_XBLOCKP := cXBLOCKP
					Else
						Help(" ",,"FA050INC",,"Inclusão Interrompida, não foi encontrada alçada para esse tipo de título.",1,0,,,,,, {"Busque a gerência financeira para o cadastro de alçada."})
						_lRet := .F.
						lMsErroAuto := .T.
					Endif
				EndIf
			EndIf
		EndIf
	Endif

	//-------------------------------------------------------------------
	// COMEX-EIC01: PR e PA x FS_N012162.
	// Ate o gap: liberado. Acima: alcada CAOA.
	// Duplicidade continua desligada para EICAP100 (GAP-EIC-001).
	//-------------------------------------------------------------------
	If _lRet .And. FindFunction("U_F0121601") .And. U_F0121601()
		nValMoe1 := M->E2_VALOR
		If nMoeda <> 1 .And. nTxMoeda <> 0
			nValMoe1 := M->E2_VALOR * nTxMoeda
		EndIf
		nGap := SuperGetMV("FS_N012162",, 5)
		If AllTrim(cTipoTit) == "PA" .Or. AllTrim(cTipoTit) == "PR"
			If nValMoe1 <= nGap
				M->E2_XSTAPRO := "A"
				M->E2_XBLOCKP := " "
			ElseIf lAPROV .And. M->E2_DESDOBR <> 'S'
				lAprov := ( Posicione("ZE8",1,xfilial("ZE8")+M->E2_XTPSAP,"ZE8_GERAWF") == 'S')
				If lAPROV
					cMsg := U_F050Aprov(xFilial("SE2"),M->E2_PREFIXO,M->E2_NUM,M->E2_PARCELA,M->E2_TIPO,M->E2_FORNECE,M->E2_LOJA,nValMoe1,M->E2_XTPSAP,"SE2",M->E2_MOEDA,M->E2_TXMOEDA)
					If !Empty(cMsg)
						M->E2_XSTAPRO := "P"
						M->E2_XHISTAL := cMsg
						M->E2_XBLOCKP := cXBLOCKP
					Else
						Help(" ",,"FA050INC",,"Inclusão Interrompida, não foi encontrada alçada para esse tipo de título.",1,0,,,,,, {"Busque a gerência financeira para o cadastro de alçada."})
						_lRet := .F.
						lMsErroAuto := .T.
					EndIf
				EndIf
			EndIf
		EndIf
	EndIf

	//ACSJ 27/10/2027 [Titulos EIC Adiantamento a Fornecedor Tipo PA devem nascer sem bloqueio]
	//CHAMADO 907
	If _lRet
		
		If AllTrim(cTipoTit) == "PA" .and. FWIsInCallStack("EICAP100")
			M->E2_XSTAPRO := "A"
			M->E2_XBLOCKP := " "
		ElseIf AllTrim(cTipoTit) == "PA" .And. ((Type("__lNegLC") == "L" .And. __lNegLC) .Or. FWIsInCallStack("F22NEGOC"))	//Chamado 001085
			// Chamado 001085 (EIC08-ID01222): PA gerado pela Negociacao da Carta de Credito (F0122216 F22Negoc -> F22BxTit -> FINA050)
			// roda fora do EICAP100 e nascia com E2_XSTAPRO/E2_XBLOCKP vazios. Nasce aprovado, como o PA do cambio.
			// Diferente do EICAP100, mantem o Bloqueio Administrativo do fornecedor (A2_XMSBLOQ = "1" -> "B", ID 006).
			M->E2_XSTAPRO := "A"
			If Posicione("SA2", 1, xFilial("SA2") + M->E2_FORNECE + M->E2_LOJA, "A2_XMSBLOQ") == "1"
				M->E2_XBLOCKP := "B"
			Else
				M->E2_XBLOCKP := " "
			EndIf
		Endif

	Endif
	//---------
	
	RestArea(aArea)

Return(_lRet)


//-----------------------------------------------------------------------------
/*/{Protheus.doc} VIEWSE2
Abre a tela de consulta de Contas a Pagar (CA06SE2) posicionada em um 
registro específico para visualização.
@type Function
@author R. Melo 
@since 20/11/2024
@param nRec, Number, R_E_C_N_O_ do registro a ser visualizado na SE2.
/*/
//-----------------------------------------------------------------------------
User Function VIEWSE2(nRec)
	Local aArea As Array
	aArea := SE2->(FWGetArea())

	Default nRec:= ''

	DbSelectArea('SE2')
	SE2->(DbSetOrder(1)) //Filial + Código
	SE2->(DBGoTo(nRec))

	FWExecView('VERIFIQUE ESTE TÍTULO DUPLICADO ANTES DE INCLUIR', 'CA06SE2', 1)
	
	FWRestArea(aArea)
Return


//-----------------------------------------------------------------------------
/*/{Protheus.doc} fBuscaUnq
Verifica se já existe um título de Contas a Pagar com a mesma chave única
(Filial, Prefixo, Número, Parcela, Tipo, Fornecedor, Loja).
@type Function
@author R. Melo 
@since 20/11/2024
@return lRet, Logical, Retorna .T. se a chave for única, .F. caso contrário.
/*/
//-----------------------------------------------------------------------------
Static Function fBuscaUnq()
	Local lRet      As Logical
	Local cQuery    As Character
	Local cAliasSE2 As Character
	lRet      := .T.
	
	cQuery:=   " SELECT SE2.R_E_C_N_O_ as RECNO  "			       + CRLF
	cQuery+= 	"  FROM  "+ RetSqlName("SE2") + " SE2"			   + CRLF
	cQuery+=	" WHERE E2_FILIAL  = '" + xFilial("SE2") + "' "	   + CRLF
	cQuery+=	"   AND E2_PREFIXO = '" +  M->E2_PREFIXO + "' "    + CRLF
	cQuery+=	"   AND E2_NUM = '" 	+  M->E2_NUM + "' " 	   + CRLF
	cQuery+=	"   AND E2_PARCELA = '" +  M->E2_PARCELA + "' "    + CRLF
	cQuery+=	"   AND E2_TIPO = '" 	+  M->E2_TIPO + "' "       + CRLF
	cQuery+=	"   AND E2_FORNECE = '" +  M->E2_FORNECE + "' "    + CRLF
	cQuery+=	"   AND E2_LOJA    = '" +  M->E2_LOJA + "' "       + CRLF
	cQuery+=	"   AND D_E_L_E_T_ = ' '"

	cAliasSE2 := MPSysOpenQuery(cQuery)

	DbSelectArea((cAliasSE2))
	(cAliasSE2)->(DbGoTop())

	If (cAliasSE2)->(!EOF())
		lRet:= .F.
	Endif

	//Fábio Andrade - 22/12/2025 -Correção chamado 000485
	if Select(cAliasSE2) > 0
		(cAliasSE2)->(DbCloseArea())
	endif

Return lRet

//-----------------------------------------------------------------------------
/*/{Protheus.doc} fBuscaSD1
Verifica duplicidade de Nota Fiscal de Entrada (SF1/SD1) com base nos
dados do título de Contas a Pagar que está sendo incluído.
@type Function
@author R. Melo 
@since 20/11/2024
@return lRet, Logical, Retorna .T. para permitir a inclusão, .F. caso contrário.
/*/
//-----------------------------------------------------------------------------
Static Function fBuscaSD1()
	Local lRet      As Logical
	Local cQuery    As Character
	Local cAliasSF1 As Character
	Local lContinua As Logical
	lRet      := .T.
	lContinua := .T.

	cQuery:=   " SELECT SF1.F1_DOC, SUM(SD1.D1_TOTAL) AS TOTAL, SF1.R_E_C_N_O_ AS RECNOSF1  " + CRLF
	cQuery+= 	"  FROM "+ RetSqlName("SF1") + " SF1   " + CRLF
	cQuery+= 	"  JOIN "+ RetSqlName("SD1") + " SD1   " + CRLF
	cQuery+= 	"    ON SF1.F1_FILIAL = SD1.D1_FILIAL  " + CRLF
	cQuery+= 	"   AND SF1.F1_DOC    = SD1.D1_DOC     " + CRLF
	cQuery+= 	"   AND SF1.F1_SERIE  = SD1.D1_SERIE   " + CRLF
	cQuery+=	"   AND SD1.D_E_L_E_T_ = ' '          " + CRLF
	cQuery+=	" WHERE SF1.F1_FILIAL   = '" + xFilial("SF1") + "' "   + CRLF
	cQuery+=	"   AND SF1.F1_FORNECE  = '" + M->E2_FORNECE + "' "	   + CRLF
	cQuery+=	"   AND SF1.F1_DOC      = '" + M->E2_NUM + "' " 	   + CRLF
	cQuery+=	"   AND SF1.F1_LOJA     = '" + M->E2_LOJA + "' " 	   + CRLF
	//cQuery+=	"   AND SF1.F1_SERIE    = '" + cSerie + "' "           + CRLF
	cQuery+=	"   AND SF1.F1_EMISSAO  = '" + DTOS(M->E2_EMISSAO) + "' "   + CRLF
	cQuery+=	"   AND SF1.D_E_L_E_T_ = ' ' " + CRLF
	cQuery+=	" GROUP BY F1_DOC, SF1.R_E_C_N_O_"

	cAliasSF1 := MPSysOpenQuery(cQuery)

	DbSelectArea((cAliasSF1))
	(cAliasSF1)->(DbGoTop())

	While (cAliasSF1)->(!EOF()) .AND. lContinua

		If (cAliasSF1)->TOTAL == M->E2_VALOR

			lContinua:= .F.

			If MsgYesNo("NF já cadastrada com o mesmo Número, Fornecedor, Valor e Data." +  CRLF + 'Deseja Visualizar a nota já existente?' , "Duplicidade Encontrada")
				U_VIEWSF1((cAliasSF1)->RECNOSF1)
				If !MsgYesNo('Deseja Prosseguir com a inclusão mesmo assim?' , "Duplicidade Encontrada")
					lRet:= .F. // Bloqueia a inclusão
				Endif
			Else
				If !MsgYesNo("Deseja Prosseguir com a inclusão mesmo sem visualizar a NOTA duplicada?", "Duplicidade Encontrada")
					lRet:= .F. // Bloqueia a inclusão
				Endif
			Endif
		Endif

		(cAliasSF1)->(DBSkip())
	Enddo

	(cAliasSF1)->(DbCloseArea())

Return lRet
