#Include "TOTVS.ch"

/*/{Protheus.doc} F0119912
Nota de pedido com adiantamento (PA) que já teve IRRF e PIS/COFINS/CSLL retidos: grava o imposto do PA como abatimento (AB-) do
título da nota, para a compensação automática do documento de entrada (PA líquido x nota bruta) baixar a nota por completo.
O abatimento é tratado pelo padrão em todo o ciclo: compensação (FINXAPI.PRX, FinCmpAFK/FinBxAbat; FINA340.PRX, F340BxAbat),
estorno (FinCanAba/F340CanAba) e relatórios de saldo.
Só entra quando: a condição de pagamento usa adiantamento (E4_CTRADT = 1, mesma regra do MATA103), a nota não tem imposto
próprio retido no título, o PA é em reais, já movimentou o banco e tem saldo no vínculo com o pedido (FIE).
Chamada pelo SF1100I (dentro da transação do MATA103, com os títulos gravados e antes da compensação).
@type    User function
@author  Joni Lima
@since   11/12/2026
@version 12.1.2510
@param   nRecNF, numeric, recno do título da nota; sem ele, o primeiro título da SF1 posicionada
@param   aPA, array, adiantamentos {{pedido, recno do PA, saldo do vínculo}}; sem ele, os dos pedidos da nota (FIE)
@return  numeric, valor do abatimento gravado (0 = não se aplica)
@history 11/12/2026; Joni Lima; Chamado 001068 - criação
@history 11/12/2026; Joni Lima; Chamado 001068 - abatimento identificado pela origem (E2_ORIGEM = F0119912): o histórico é
         trocado pelo EVSHISTOR no MT103FIM; SE2 no título da nota antes da exclusão (U_F0119914, MT100AG)
/*/
User Function F0119912(nRecNF as numeric, aPA as array) as numeric

	Local aArea		as array
	Local nAbat		as numeric
	Local nBruto	as numeric
	Local nI		as numeric
	Local nImp		as numeric
	Local nLiq		as numeric
	Local nSaldo	as numeric

	Default nRecNF	:= 0
	Default aPA		:= {}

	nAbat	:= 0
	aArea	:= {SD1->(FWGetArea()), SA2->(FWGetArea()), FIE->(FWGetArea()), SE2->(FWGetArea()), FWGetArea()}

	If nRecNF == 0 .And. !Empty(SF1->F1_DUPL) .And. A120UsaAdi(SF1->F1_COND)
		nRecNF := fTitNF()
		If nRecNF > 0
			aPA := fPANota()
		EndIf
	EndIf

	If nRecNF > 0 .And. Len(aPA) > 0
		SE2->(DbGoTo(nRecNF))
		//Nota em reais, sem baixa, sem imposto próprio no título e ainda sem abatimento
		If SE2->E2_MOEDA == 1 .And. SE2->E2_SALDO == SE2->E2_VALOR .And. Empty(SE2->E2_BAIXA) .And.;
			SE2->(E2_PIS + E2_COFINS + E2_CSLL + E2_IRRF) == 0 .And. fRecAbat() == 0

			nSaldo := SE2->E2_SALDO
			For nI := 1 To Len(aPA)
				SE2->(DbGoTo(aPA[nI][2]))
				If nSaldo > 0 .And. SE2->E2_TIPO $ MVPAGANT .And. SE2->E2_MOEDA == 1 .And. SE2->E2_SALDO > 0 .And. aPA[nI][3] > 0 .And.;
					F340MovPA()[1]
					nImp := fImpPA()
					If nImp > 0
						nLiq	:= Min(aPA[nI][3], SE2->E2_SALDO)
						nBruto	:= nLiq + Round(nLiq * nImp / SE2->E2_VALOR, 2)
						If nBruto > nSaldo		//nota menor que o PA: imposto proporcional
							nBruto	:= nSaldo
							nLiq	:= nSaldo - Round(nSaldo * nImp / (SE2->E2_VALOR + nImp), 2)
						EndIf
						nAbat	+= nBruto - nLiq
						nSaldo	-= nBruto
					Else
						nSaldo	-= Min(nSaldo, Min(aPA[nI][3], SE2->E2_SALDO))
					EndIf
				EndIf
			Next nI

			nAbat := Round(nAbat, 2)
			If nAbat > 0
				SE2->(DbGoTo(nRecNF))
				fGravaAbat(nAbat)
			EndIf
		EndIf
	EndIf

	AEval(aArea, {|x| FWRestArea(x)})

Return nAbat

/*/{Protheus.doc} F0119913
Exclui ou limita o abatimento gravado pelo U_F0119912.
Chamada pelo M103DSE2 (exclusão da nota, SE2 do título da nota posicionada): exclui o abatimento.
Chamada pelo MT103FIM (fim da inclusão/classificação, SF1 posicionada): sem compensação, exclui, para a nota não ficar com
desconto sem o PA; com compensação, limita o abatimento ao saldo da nota. A compensação automática do MATA103 (A103CompAdR)
usa o valor bruto da nota: com a nota menor que o PA bruto, o saldo que sobra é menor que o imposto do PA, e o abatimento
maior que o saldo deixaria a nota negativa.
@type    User function
@author  Joni Lima
@since   11/12/2026
@version 12.1.2510
@param   lExclui, logical, .T. = exclusão da nota; .F. = conferência no fim da inclusão
@return  logical, .T. se excluiu ou limitou
@history 11/12/2026; Joni Lima; Chamado 001068 - criação
@history 11/12/2026; Joni Lima; Chamado 001068 - abatimento limitado ao saldo da nota depois da compensação
/*/
User Function F0119913(lExclui as logical) as logical

	Local aArea		as array
	Local lRet		as logical
	Local nRec		as numeric
	Local nSaldoNF	as numeric

	Default lExclui := .T.

	lRet	:= .F.
	aArea	:= {SE2->(FWGetArea()), FWGetArea()}

	If !lExclui
		nRec := IIf(Empty(SF1->F1_DUPL), 0, fTitNF())
		If nRec > 0
			SE2->(DbGoTo(nRec))
		EndIf
	Else
		nRec := SE2->(Recno())
	EndIf

	If nRec > 0 .And. !(SE2->E2_TIPO $ MVABATIM)
		//Saldo que o abatimento pode cobrir: nenhum na exclusão ou sem compensação; o saldo da nota depois da compensação
		nSaldoNF := IIf(lExclui .Or. Empty(SE2->E2_BAIXA), 0, SE2->E2_SALDO)
		nRec := fRecAbat()
		If nRec > 0
			SE2->(DbGoTo(nRec))
			If SE2->E2_SALDO == SE2->E2_VALOR .And. SE2->E2_VALOR > nSaldoNF
				RecLock("SE2", .F.)
					If nSaldoNF > 0
						SE2->E2_VALOR	:= nSaldoNF
						SE2->E2_SALDO	:= nSaldoNF
						SE2->E2_VLCRUZ	:= nSaldoNF
					Else
						SE2->(DbDelete())
					EndIf
				SE2->(MsUnlock())
				lRet := .T.
			EndIf
		EndIf
	EndIf

	AEval(aArea, {|x| FWRestArea(x)})

Return lRet

/*/{Protheus.doc} F0119914
Exclusão da nota com o abatimento do U_F0119912: deixa a SE2 no título da nota antes da transação do MATA103.
A validação da exclusão do padrão (A103VldEXC, MATA103.PRW) posiciona a SE2 no primeiro título da chave prefixo + número da
nota, que passa a ser o AB- (ordem 6: tipo AB- antes de NF). O estorno da compensação do adiantamento do padrão usa a SE2
posicionada: no AB- não estorna (Help NAOCOMPEN) e desacerta o saldo do vínculo PA x pedido (FIE).
Chamada pelo MT100AG (depois da confirmação da tela e antes da gravação). Só posiciona se a nota tem o abatimento; senão
devolve a SE2 como estava.
@type    User function
@author  Joni Lima
@since   11/12/2026
@version 12.1.2510
@return  logical, .T. se posicionou a SE2 no título da nota
@history 11/12/2026; Joni Lima; Chamado 001068 - criação
/*/
User Function F0119914() as logical

	Local aArea	as array
	Local lRet	as logical
	Local nRec	as numeric

	lRet := .F.

	If Type("Inclui") == "L" .And. !Inclui .And. SF1->(!EoF()) .And. !Empty(SF1->F1_DUPL)
		aArea	:= SE2->(FWGetArea())
		nRec	:= fTitNF()
		If nRec > 0
			SE2->(DbGoTo(nRec))
			lRet := fRecAbat() > 0
		EndIf
		If !lRet
			FWRestArea(aArea)
		EndIf
	EndIf

Return lRet

//Recno do primeiro título da nota posicionada na SF1 (o que o MATA103 compensa com o PA)
Static Function fTitNF() as numeric

	Local cChave	as character
	Local nRec		as numeric

	nRec	:= 0
	cChave	:= xFilial("SE2") + SF1->(F1_FORNECE + F1_LOJA + F1_PREFIXO + F1_DUPL)

	SE2->(DbSetOrder(6))	//E2_FILIAL+E2_FORNECE+E2_LOJA+E2_PREFIXO+E2_NUM+E2_PARCELA+E2_TIPO
	SE2->(MsSeek(cChave))
	While SE2->(!Eof()) .And. SE2->(E2_FILIAL + E2_FORNECE + E2_LOJA + E2_PREFIXO + E2_NUM) == cChave
		If AllTrim(SE2->E2_TIPO) == AllTrim(MVNOTAFIS) .And. AllTrim(SE2->E2_ORIGEM) == "MATA100"
			nRec := SE2->(Recno())
			Exit
		EndIf
		SE2->(DbSkip())
	EndDo

Return nRec

//Adiantamentos dos pedidos da nota posicionada na SF1, pela mesma função do MATA103
Static Function fPANota() as array

	Local aPed		as array
	Local aRet		as array
	Local cChave	as character
	Local nI		as numeric

	aPed	:= {}
	aRet	:= {}
	cChave	:= xFilial("SD1") + SF1->(F1_DOC + F1_SERIE + F1_FORNECE + F1_LOJA)

	SD1->(DbSetOrder(1))	//D1_FILIAL+D1_DOC+D1_SERIE+D1_FORNECE+D1_LOJA+D1_COD+D1_ITEM
	SD1->(MsSeek(cChave))
	While SD1->(!Eof()) .And. SD1->(D1_FILIAL + D1_DOC + D1_SERIE + D1_FORNECE + D1_LOJA) == cChave
		If !Empty(SD1->D1_PEDIDO) .And. aScan(aPed, SD1->D1_PEDIDO) == 0
			aAdd(aPed, SD1->D1_PEDIDO)
		EndIf
		SD1->(DbSkip())
	EndDo

	For nI := 1 To Len(aPed)
		AEval(FPedAdtPed("P", {aPed[nI]}, .F.), {|x| aAdd(aRet, x)})
	Next nI

Return aRet

//Imposto já descontado do PA posicionado: IRRF (retido na inclusão) e PIS/COFINS/CSLL retidos (E2_VRETxxx, U_F0119909 ou padrão)
Static Function fImpPA() as numeric

	Local nImp as numeric

	nImp := IIf(SE2->E2_PRETPIS == "1", 0, SE2->E2_PIS) + IIf(SE2->E2_PRETCOF == "1", 0, SE2->E2_COFINS) +;
		IIf(SE2->E2_PRETCSL == "1", 0, SE2->E2_CSLL)

	If SE2->E2_IRRF > 0
		SA2->(DbSetOrder(1))	//A2_FILIAL+A2_COD+A2_LOJA
		If SA2->(MsSeek(xFilial("SA2") + SE2->(E2_FORNECE + E2_LOJA))) .And. SA2->A2_CALCIRF <> "2"
			nImp += SE2->E2_IRRF
		EndIf
	EndIf

Return nImp

//Recno do abatimento do U_F0119912 para o título posicionado: pela origem (o EVSHISTOR, no MT103FIM, troca o histórico dos
//títulos filhos da nota); pelo histórico, para o abatimento gravado antes da origem própria
Static Function fRecAbat() as numeric

	Local aArea		as array
	Local cChave	as character
	Local nRec		as numeric

	nRec	:= 0
	aArea	:= SE2->(FWGetArea())
	cChave	:= SE2->(E2_FILIAL + E2_FORNECE + E2_LOJA + E2_PREFIXO + E2_NUM + E2_PARCELA)

	SE2->(DbSetOrder(6))	//E2_FILIAL+E2_FORNECE+E2_LOJA+E2_PREFIXO+E2_NUM+E2_PARCELA+E2_TIPO
	SE2->(MsSeek(cChave))
	While SE2->(!Eof()) .And. SE2->(E2_FILIAL + E2_FORNECE + E2_LOJA + E2_PREFIXO + E2_NUM + E2_PARCELA) == cChave
		If SE2->E2_TIPO == "AB-" .And. (AllTrim(SE2->E2_ORIGEM) == "F0119912" .Or. "IMPOSTO RETIDO NO PA" $ Upper(SE2->E2_HIST))
			nRec := SE2->(Recno())
			Exit
		EndIf
		SE2->(DbSkip())
	EndDo

	FWRestArea(aArea)

Return nRec

//Grava o título de abatimento (AB-) do título da nota posicionado
Static Function fGravaAbat(nValor as numeric)

	Local aCpo	as array
	Local cTit	as character
	Local nI	as numeric

	cTit := SE2->(E2_PREFIXO + E2_NUM + E2_PARCELA + E2_TIPO + E2_FORNECE + E2_LOJA)
	aCpo := {}
	AEval({"E2_FILIAL", "E2_FILORIG", "E2_PREFIXO", "E2_NUM", "E2_PARCELA", "E2_NATUREZ", "E2_FORNECE", "E2_LOJA", "E2_NOMFOR", "E2_EMISSAO",;
		"E2_EMIS1", "E2_VENCTO", "E2_VENCREA", "E2_VENCORI", "E2_MOEDA", "E2_TXMOEDA", "E2_RATEIO", "E2_FLUXO", "E2_DESDOBR",;
		"E2_MULTNAT", "E2_DATALIB", "E2_STATLIB", "E2_DIRF", "E2_MDCONTR"},;
		{|x| IIf(SE2->(FieldPos(x)) > 0, aAdd(aCpo, {x, SE2->(FieldGet(FieldPos(x)))}), Nil)})

	RecLock("SE2", .T.)
		For nI := 1 To Len(aCpo)
			SE2->(FieldPut(FieldPos(aCpo[nI][1]), aCpo[nI][2]))
		Next nI
		SE2->E2_TIPO	:= "AB-"
		SE2->E2_VALOR	:= nValor
		SE2->E2_SALDO	:= nValor
		SE2->E2_VLCRUZ	:= nValor
		SE2->E2_HIST	:= "IMPOSTO RETIDO NO PA"
		SE2->E2_TITPAI	:= cTit
		SE2->E2_ORIGEM	:= "F0119912"
	SE2->(MsUnlock())

	FINGrvFK7("SE2", SE2->(E2_FILIAL + "|" + E2_PREFIXO + "|" + E2_NUM + "|" + E2_PARCELA + "|" + E2_TIPO + "|" + E2_FORNECE + "|" + E2_LOJA))

Return
