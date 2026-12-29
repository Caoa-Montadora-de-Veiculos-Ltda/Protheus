#include "totvs.ch"

static xOldMVPAGANT := ""
static xOldMV_PAR05 := 0
static xOldMV_PAR09 := 0
//-------------------------------------------------------------------
/*/{Protheus.doc} EICFI400
Ponto de entrada do financeiro do Comercio Exterior (EICFI400).
Preenche centro de custo, item contabil e historico dos titulos
de despesa, invoice, processo e embarque.

@type user function
@author Pedro Henrique
@since 24/09/2026
@version 1.0.0
@return logical, .T.
@history 19/11/2026, Joni, chamado 000986: EFI4MotLiq leva ao PA o motivo informado na parcela de adiantamento e nao tira mais banco, agencia e conta do PA (PA sempre com movimento bancario)
@history 25/11/2026, Joni, chamado 001009: EFI4NumAdt (ANTES_GRAVACAO_TIT) garante numero unico do titulo de adiantamento quando dois processos tem os mesmos caracteres finais

@see EXECUTA_INTEGRACAO
@see FI400INCTIT
@see FI400EDIT_ATIT
@see DEP_GRAVACAO_TIT
@see FI400INIVALPA
@see ANTES_GRAVACAO_TIT
/*/
//-------------------------------------------------------------------
User Function EICFI400()
	Local cParam := ""
	Local lRet := .T.
	Local aArea		:= GetArea()
	Local aAreaSW2	:= SW2->(GetArea())
	Local aAreaZZ8	:= ZZ8->(GetArea())
	Local aAreaSW6	:= SW6->(GetArea())

	If Type("ParamIxb") == "A"
		cParam := ParamIxb[1]
	ElseIf Type("ParamIxb") == "C"
		cParam := ParamIxb
	ElseIf Type("PARAMIXB") == "A"
		cParam := PARAMIXB[1]
	ElseIf Type("PARAMIXB") == "C"
		cParam := PARAMIXB
	EndIf

	If cParam == "EXECUTA_INTEGRACAO"
		EFI4ExeInt()
	ElseIf cParam == "FI400EDIT_ATIT"
		EFI4EdtTit()
	ElseIf cParam == "DEP_GRAVACAO_TIT"
		EFI4DepGrv()
	ElseIf cParam == "FI400INCTIT"
		EFI4IncTit()
	ElseIf cParam == "FI400INIVALPA"
		EFI4IniVal()
	ElseIf cParam == "ANTES_GRAVACAO_TIT"
		//Gap 216 Controle de cambio
		//EFI4AntesGrv()
		//Chamado 001009: numero unico do titulo de adiantamento (PR) por processo
		EFI4NumAdt()
	ElseIf cParam == "APOS_GRAVACAO_TIT"
		//Gap 216 Controle de cambio
		EFI4AposGrv()
	ElseIf cParam == "FI400_BAIXAOK"	
	EndIf

	RestArea(aAreaSW2)
	RestArea(aAreaZZ8)
	RestArea(aAreaSW6)
	RestArea(aArea)

Return lRet

//-------------------------------------------------------------------
/*/{Protheus.doc} EFI4ExeInt
Nao exibe a inclusao do contas a pagar quando a despesa nao gera financeiro.

@type static function
@author Pedro Henrique
@since 24/09/2026
@version 1.0.0
@return void
/*/
//-------------------------------------------------------------------
Static Function EFI4ExeInt()

	If FunName() <> "EICEI100"
		Return
	EndIf

	If AllTrim(SYB->YB_XINTFIN) == "N"
		lSair := .T.
	Else
		lSair := .F.
	EndIf

Return

//-------------------------------------------------------------------
/*/{Protheus.doc} EFI4IncTit
Preenche o titulo na inclusao (FI400INCTIT).
Despesa do embarque (EICEI100) e centro de custo conforme a rotina chamadora.

@type static function
@author Pedro Henrique
@since 24/09/2026
@version 1.0.0
@return void
/*/
//-------------------------------------------------------------------
Static Function EFI4IncTit()

	If FunName() == "EICEI100"
		EFI4DspTit()
	EndIf

	EFI4CpoMem()
	EFI4HistDep()

Return

//-------------------------------------------------------------------
/*/{Protheus.doc} EFI4DspTit
Preenche parcela, tipo, natureza, fornecedor e vencimento da despesa do embarque.

@type static function
@author Pedro Henrique
@since 24/09/2026
@version 1.0.0
@return void
/*/
//-------------------------------------------------------------------
Static Function EFI4DspTit()
	Local dPagto := CToD("")

	dPagto := EFI4DtPgto()

	M->E2_PARCELA := SYB->YB_XFINPAR
	M->E2_TIPO := SYB->YB_XFINTIP
	M->E2_NATUREZ := SYB->YB_XFINAT
	M->E2_FORNECE := SYB->YB_XFINFOR
	M->E2_LOJA := SYB->YB_XFINLOJ
	M->E2_VENCTO := dPagto
	M->E2_VENCREAL := dPagto

	If !Empty(SYB->YB_XFINFOR) .And. !Empty(SYB->YB_XFINLOJ)
		M->E2_NUMERO := EFI4NumTit()
	EndIf

Return

//-------------------------------------------------------------------
/*/{Protheus.doc} EFI4DtPgto
Converte NDDDPAGTO (DDMMAAAA) em data.

@type static function
@author Pedro Henrique
@since 24/09/2026
@version 1.0.0
@return date, data de pagamento
/*/
//-------------------------------------------------------------------
Static Function EFI4DtPgto()
	Local cPagto := ""
	Local dPagto := CToD("")

	cPagto := INT_DSPDE->NDDDPAGTO
	dPagto := CToD(SubStr(cPagto, 1, 2) + "/" + SubStr(cPagto, 3, 2) + "/" + SubStr(cPagto, 5, 4))

Return dPagto

//-------------------------------------------------------------------
/*/{Protheus.doc} EFI4NumTit
Proximo numero de titulo do fornecedor/loja na SE2.
O incremento ocorre duas vezes, como na rotina anterior.

@type static function
@author Pedro Henrique
@since 24/09/2026
@version 1.0.0
@return character, numero do titulo
/*/
//-------------------------------------------------------------------
Static Function EFI4NumTit()
	local cQuery := ""
	local cAlias := ""
	local cNumero := ""

	cQuery := "SELECT NVL(MAX(E2_NUM), '000000000') AS NUMERO" + CRLF
	cQuery += "FROM " + RetSqlName("SE2") + CRLF
	cQuery += "WHERE D_E_L_E_T_ = ' '" + CRLF
	cQuery += "AND E2_FILIAL = '" + xFilial("SE2") + "'" + CRLF
	cQuery += "AND E2_FORNECE = '" + SYB->YB_XFINFOR + "'" + CRLF
	cQuery += "AND E2_LOJA = '" + SYB->YB_XFINLOJ + "'"

	cAlias := MPSysOpenQuery(cQuery)
	If (cAlias)->(!Eof())
		cNumero := Soma1(AllTrim((cAlias)->NUMERO))
		cNumero := Soma1(cNumero)
	EndIf
	(cAlias)->(DbCloseArea())

Return cNumero

//-------------------------------------------------------------------
/*/{Protheus.doc} EFI4CpoMem
Grava centro de custo, classe de valor, item contabil e processo/embarque na memoria do titulo.

@type static function
@author Pedro Henrique
@since 24/09/2026
@version 1.0.0
@return void
/*/
//-------------------------------------------------------------------
Static Function EFI4CpoMem()
	
	If IsInCallStack("EICDI502") .Or. IsInCallStack("EICDI503")
		If EFI4SeekZ8(SW6->W6_XTIPIMP)
			EFI4MemTit("EMB: " + SW6->W6_HAWB)
		EndIf
	EndIf
	If IsInCallStack("ape100Grava")
		If EFI4SeekZ8(SW2->W2_XTIPIMP)
			EFI4MemTit("PRO: " + SW2->W2_PO_NUM)
		EndIf
	EndIf
	If IsInCallStack("di500_grava")
		If EFI4SeekZ8(SW6->W6_XTIPIMP)
			EFI4MemTit("EMB: " + SW6->W6_HAWB)
		EndIf
	EndIf

Return

//-------------------------------------------------------------------
/*/{Protheus.doc} EFI4HistDep
Historico da despesa de origem SWD na operacao 2, quando o historico ainda esta vazio.

@type static function
@author Pedro Henrique
@since 24/09/2026
@version 1.0.0
@return void
/*/
//-------------------------------------------------------------------
Static Function EFI4HistDep()

	If FunName() <> "EICDI502"
		Return
	EndIf
	If !IsInCallStack("di500despes")
		Return
	EndIf
	If cOrigem <> "SWD"
		Return
	EndIf
	If ValType(cOperacao) <> "C"
		Return
	EndIf
	If cOperacao <> "2" .Or. !Empty(M->E2_HIST)
		Return
	EndIf

	M->E2_HIST := AvKey("P: " + AllTrim(SW6->W6_HAWB) + " " + AllTrim(SYB->YB_DESCR), "E2_HIST")

Return

//-------------------------------------------------------------------
/*/{Protheus.doc} EFI4EdtTit
Inclui centro de custo no array do titulo de frete ou seguro (invoice) na DI.

@type static function
@author Pedro Henrique
@since 24/09/2026
@version 1.0.0
@return void
/*/
//-------------------------------------------------------------------
Static Function EFI4EdtTit()

	Local nPosTipo := 0
	Local nPosHist := 0
	Local cTipo := ""
	Local cHist := ""

	If !IsInCallStack("EICDI501") .And. !IsInCallStack("EICDI502")
		Return
	EndIf

	nPosTipo := aScan(aTit, {|x| AllTrim(x[1]) == "E2_TIPO"})
	nPosHist := aScan(aTit, {|x| AllTrim(x[1]) == "E2_HIST"})

	If nPosTipo > 0 .And. nPosHist > 0
		cTipo := AllTrim(aTit[nPosTipo][2])
		cHist := AllTrim(aTit[nPosHist][2])
		If cTipo $ "INV" .And. ("FRETE" $ cHist .Or. "SEGURO" $ cHist)
			If EFI4SeekZ8(SW6->W6_XTIPIMP)
				EFI4AddTit("EMB: " + SW6->W6_HAWB)
			EndIf
		EndIf
	EndIf

Return

//-------------------------------------------------------------------
/*/{Protheus.doc} EFI4DepGrv
Inclui centro de custo no array do titulo conforme o tipo (INV, PA, NF, PR).

@type static function
@author Pedro Henrique
@since 24/09/2026
@version 1.0.0
@return void
/*/
//-------------------------------------------------------------------
Static Function EFI4DepGrv()
	Local nPosTipo := 0
	Local cTipo := ""

	nPosTipo := aScan(aTit, {|x| AllTrim(x[1]) == "E2_TIPO"})
	If nPosTipo > 0
		cTipo := AllTrim(aTit[nPosTipo][2])
		If cTipo $ "INV" .And. IsInCallStack("di500_grava")
			If EFI4SeekZ8(SW6->W6_XTIPIMP)
				EFI4AddTit("EMB: " + SW6->W6_HAWB)
			EndIf
		ElseIf cTipo $ "PA"
			DbSelectArea("SW2")
			SW2->(DbSetOrder(1))
			If SW2->(DbSeek(xFilial("SW2") + AllTrim(SWA->WA_HAWB)))
				If EFI4SeekZ8(SW2->W2_XTIPIMP)
					EFI4AddTit("PRO: " + SW2->W2_PO_NUM)
				EndIf
			EndIf
		ElseIf cTipo $ "NF"
			DbSelectArea("SW6")
			SW6->(DbSetOrder(1))
			If SW6->(DbSeek(xFilial("SW6") + AllTrim(SWA->WA_HAWB)))
				If EFI4SeekZ8(SW6->W6_XTIPIMP)
					EFI4AddTit("EMB: " + SW6->W6_HAWB)
				EndIf
			EndIf
		ElseIf cTipo $ "PR"
			If EFI4SeekZ8(SW2->W2_XTIPIMP)
				EFI4AddTit("PRO: " + SW2->W2_PO_NUM)
			EndIf
		EndIf
	EndIf

	EFI4MotLiq()

Return

//-------------------------------------------------------------------
/*/{Protheus.doc} EFI4MotLiq
Aplica o motivo de liquidacao decidido no Salvar (cAutMotbx, que o
padrao grava no E5_MOTBX do PA).
Chamado 000986: o PA e sempre com movimento bancario. O cambio tipo F
ja recusa motivo que nao movimenta banco (EICAP100_PE, EIC01MotMov);
se um chegar aqui, o PA segue com banco e o motivo padrao.

@type static function
@author Pedro Henrique
@since 05/10/2026
@version 1.1.0
@return void
@history 19/11/2026, Joni, chamado 000986: nao tira mais AUTBANCO/AUTAGENCIA/AUTCONTA do PA
/*/
//-------------------------------------------------------------------
Static Function EFI4MotLiq()
	Local cMot := ""
	Local lMov := .T.

	If Type("aTit") <> "A"
		Return
	EndIf
	If !FindFunction("U_F0121605")
		Return
	EndIf

	cMot := AllTrim(U_F0121605())

	lMov := .T.
	If !Empty(cMot) .And. FindFunction("MovBcoBx")
		lMov := MovBcoBx(SubStr(cMot, 1, 3))
	EndIf
	If !lMov
		//Chamado 000986: PA sempre com movimento; o banco da parcela fica no PA
		ConOut("EICFI400_PE EFI4MotLiq: motivo " + cMot + " nao movimenta banco; PA gerado com banco e motivo padrao")
		cMot := ""
	EndIf

	If Empty(cMot)
		If Type("cAutMotbx") <> "U"
			M->cAutMotbx := ""
		EndIf
		Return
	EndIf

	If Type("cAutMotbx") == "U"
		Public cAutMotbx := cMot
	Else
		M->cAutMotbx := cMot
	EndIf

Return

//-------------------------------------------------------------------
/*/{Protheus.doc} EFI4IniVal
Preenche centro de custo na geracao do contas a pagar do embarque (FI400GERPA).

@type static function
@author Pedro Henrique
@since 24/09/2026
@version 1.0.0
@return void
/*/
//-------------------------------------------------------------------
Static Function EFI4IniVal()
	If !IsInCallStack("FI400GERPA")
		Return
	EndIf

	DbSelectArea("SW6")
	SW6->(DbSetOrder(1))
	If SW6->(DbSeek(xFilial("SW6") + AllTrim(SWD->WD_HAWB)))
		If EFI4SeekZ8(SW6->W6_XTIPIMP)
			EFI4MemTit("EMB: " + SW6->W6_HAWB)
		EndIf
	EndIf

Return

//-------------------------------------------------------------------
/*/{Protheus.doc} EFI4SeekZ8
Posiciona ZZ8 pelo tipo de importacao (indice 1).

@type static function
@author Pedro Henrique
@since 24/09/2026
@version 1.0.0
@param cTipImp, character, tipo de importacao
@return logical, .T. se encontrou
/*/
//-------------------------------------------------------------------
Static Function EFI4SeekZ8(cTipImp)
	Local lAchou := .F.

	Default cTipImp := ""

	DbSelectArea("ZZ8")
	ZZ8->(DbSetOrder(1))
	If ZZ8->(DbSeek(xFilial("ZZ8") + cTipImp))
		lAchou := .T.
	EndIf

Return lAchou

//-------------------------------------------------------------------
/*/{Protheus.doc} EFI4AddTit
Adiciona centro de custo, classe, item e referencia no array aTit.

@type static function
@author Pedro Henrique
@since 24/09/2026
@version 1.0.0
@param cProFor, character, referencia de embarque ou processo
@return void
/*/
//-------------------------------------------------------------------
Static Function EFI4AddTit(cProFor)

	Default cProFor := ""

	aAdd(aTit, {"E2_CCUSTO", ZZ8->ZZ8_CUSTO, Nil})
	aAdd(aTit, {"E2_CLVL", ZZ8->ZZ8_XCLVL, Nil})
	aAdd(aTit, {"E2_ITEMCTA", ZZ8->ZZ8_XITEMC, Nil})
	aAdd(aTit, {"E2_ZPROFOR", cProFor, Nil})

Return

//-------------------------------------------------------------------
/*/{Protheus.doc} EFI4MemTit
Grava centro de custo, classe, item e referencia nos campos de memoria do titulo.

@type static function
@author Pedro Henrique
@since 24/09/2026
@version 1.0.0
@param cProFor, character, referencia de embarque ou processo
@return void
/*/
//-------------------------------------------------------------------
Static Function EFI4MemTit(cProFor)

	Default cProFor := ""

	M->E2_CCUSTO := ZZ8->ZZ8_CUSTO
	M->E2_CLVL := ZZ8->ZZ8_XCLVL
	M->E2_ITEMCTA := ZZ8->ZZ8_XITEMC
	M->E2_ZPROFOR := cProFor

Return

//-------------------------------------------------------------------
/*/{Protheus.doc} EFI4AntesGrv
Antes da gravacao do titulo, chama configuracao de parametros para nao 
gerar a se5 no fina050

@type static function
@author Pedro Henrique
@since 24/09/2026
@version 1.0.0
@return void
/*/
//-------------------------------------------------------------------
Static Function EFI4AntesGrv()

	local _cPerg := "FIN050"

	Pergunte(_cPerg,.f.)

	xOldMVPAGANT := MVPAGANT
	xOldMV_PAR05:= MV_PAR05
	xOldMV_PAR09:= MV_PAR09
	
	If nOpcSWB == 6 .and.  AllTrim(cTipoDup) == "PA"
		//MVPAGANT := "  "
		SetMvValue(_cPerg,"MV_PAR05",2)
		SetMvValue(_cPerg,"MV_PAR09",2)
		Pergunte(_cPerg,.f.)
	end
return

//-------------------------------------------------------------------
/*/{Protheus.doc} EFI4AposGrv
Apos a gravacao do titulo, chama configuracao de parametros para nao 
gerar a se5 no fina050

@type static function
@author Pedro Henrique
@since 24/09/2026
@version 1.0.0
@return void
/*/
//-------------------------------------------------------------------
Static Function EFI4AposGrv()


	
	//local _cPerg := "FIN050"
	//Pergunte(_cPerg,.f.)
	//If nOpcSWB == 6 .and. AllTrim(cTipoDup) == "PA" 
	//	//MVPAGANT := xOldMVPAGANT
	//	SetMvValue(_cPerg,"MV_PAR05",xOldMV_PAR05)
	//	SetMvValue(_cPerg,"MV_PAR09",xOldMV_PAR09)
	//	Pergunte(_cPerg,.f.)
	//end



return


//-------------------------------------------------------------------
/*/{Protheus.doc} EFI4NumAdt
Chamado 001009: numero unico do titulo de adiantamento por processo.

O padrao (EicFi400, FI400Titulo) monta o titulo previsto (PR) do cambio
tipo F como "AD" + os ultimos caracteres do processo (tipo C: "CF").
Processos diferentes com o mesmo final (ex.: CTA025112026 e CTB025112026)
recebiam o mesmo numero (AD5112026) e o FINA050 recusava o segundo
(FA050NUM - numero de titulo ja existe para este fornecedor).

Aqui, no ANTES_GRAVACAO_TIT (antes de montar o titulo):
- numero do padrao livre ou ja deste processo: nada muda;
- numero do padrao ja usado por outro processo: usa o numero que este
  processo ja tem nas outras parcelas ou o primeiro livre entre
  prefixo + 6 ultimos caracteres do processo + uma letra (A a Z) e
  prefixo + 5 ultimos caracteres + duas letras (AA a ZZ).
O padrao grava o numero criado na parcela (WB_NUMDUP, FI400ValFin) e a
liquidacao gera o PA com ele: a ligacao titulo x processo continua.

@type static function
@author Joni
@since 25/11/2026
@version 1.0.0
@return void
/*/
//-------------------------------------------------------------------
Static Function EFI4NumAdt()
	Local cPref   := ""
	Local cHawb   := ""
	Local cPadrao := ""
	Local cNovo   := ""
	Local nTamNum := 0

	If Type("cOrigem") <> "C" .Or. AllTrim(cOrigem) <> "SWB_AP100"
		Return
	EndIf
	If Type("cOperacao") <> "C" .Or. AllTrim(cOperacao) <> "2"
		Return
	EndIf
	If Type("cIniDocto") <> "C" .Or. Type("cTipo_Tit") <> "C"
		Return
	EndIf
	If AllTrim(cTipo_Tit) <> "PR"
		Return
	EndIf
	If Type("M->WA_HAWB") <> "C" .Or. Type("M->WA_PO_DI") <> "C"
		Return
	EndIf

	If Left(M->WA_PO_DI, 1) == "F"
		cPref := "AD"
	ElseIf Left(M->WA_PO_DI, 1) == "C"
		cPref := "CF"
	Else
		Return
	EndIf

	nTamNum := TamSX3("E2_NUM")[1]
	cHawb   := AllTrim(M->WA_HAWB)
	cPadrao := cPref + Right(cHawb, nTamNum - 2)

	//so o numero que o padrao monta pelo final do processo
	If Empty(cHawb) .Or. AllTrim(cIniDocto) <> cPadrao
		Return
	EndIf

	cNovo := EFI4NumLivre(cPref, cHawb, nTamNum)
	If !Empty(cNovo) .And. cNovo <> cPadrao
		FwLogMsg("INFO", , "EICFI400", "EFI4NumAdt", "", "001009", "Processo " + cHawb + ": numero " + cPadrao + ;
			" ja usado por outro processo; titulo de adiantamento com o numero " + cNovo, 0, 0, {})
		cIniDocto := cNovo
	EndIf

Return

//-------------------------------------------------------------------
/*/{Protheus.doc} EFI4NumLivre
Chamado 001009: escolhe o numero do titulo de adiantamento do processo.
Ordem: o numero que o processo ja usa nas outras parcelas, o numero do
padrao, prefixo + 6 ultimos caracteres + letra, prefixo + 5 ultimos +
duas letras. Devolve o primeiro que nao e de outro processo.

@type static function
@author Joni
@since 25/11/2026
@version 1.0.0
@param cPref, character, prefixo do numero (AD ou CF)
@param cHawb, character, processo (sem espacos)
@param nTamNum, numeric, tamanho do E2_NUM
@return character, numero escolhido ou vazio se nenhum estiver livre
/*/
//-------------------------------------------------------------------
Static Function EFI4NumLivre(cPref, cHawb, nTamNum)
	Local aCand := {}
	Local cRaiz := ""
	Local cNum  := ""
	Local nI    := 0
	Local nJ    := 0

	cNum := EFI4NumProc(cPref, cHawb)
	If !Empty(cNum)
		aAdd(aCand, cNum)
	EndIf
	aAdd(aCand, cPref + Right(cHawb, nTamNum - 2))

	cRaiz := cPref + Right(cHawb, nTamNum - 3)
	For nI := 1 To 26
		aAdd(aCand, cRaiz + Chr(64 + nI))
	Next nI

	cRaiz := cPref + Right(cHawb, nTamNum - 4)
	For nI := 1 To 26
		For nJ := 1 To 26
			aAdd(aCand, cRaiz + Chr(64 + nI) + Chr(64 + nJ))
		Next nJ
	Next nI

	For nI := 1 To Len(aCand)
		If EFI4NumOk(aCand[nI], cHawb, nTamNum)
			Return aCand[nI]
		EndIf
	Next nI

Return ""

//-------------------------------------------------------------------
/*/{Protheus.doc} EFI4NumProc
Chamado 001009: numero de adiantamento que o processo ja usa nas
parcelas do cambio (SWB), para as parcelas seguintes ficarem com o
mesmo numero.

@type static function
@author Joni
@since 25/11/2026
@version 1.0.0
@param cPref, character, prefixo do numero (AD ou CF)
@param cHawb, character, processo (sem espacos)
@return character, numero ou vazio
/*/
//-------------------------------------------------------------------
Static Function EFI4NumProc(cPref, cHawb)
	Local cQuery := ""
	Local cAlias := ""
	Local cNum   := ""

	cQuery := "SELECT WB_NUMDUP FROM " + RetSqlName("SWB") + CRLF
	cQuery += "WHERE D_E_L_E_T_ = ' '" + CRLF
	cQuery += "AND WB_FILIAL = '" + xFilial("SWB") + "'" + CRLF
	cQuery += "AND WB_HAWB = '" + EFI4Sql(PadR(cHawb, TamSX3("WB_HAWB")[1])) + "'" + CRLF
	cQuery += "AND WB_PREFIXO = '" + EFI4Sql(EFI4Pref()) + "'" + CRLF
	cQuery += "AND WB_NUMDUP LIKE '" + cPref + "%'" + CRLF
	cQuery += "ORDER BY R_E_C_N_O_"

	cAlias := MPSysOpenQuery(cQuery)
	If (cAlias)->(!Eof())
		cNum := AllTrim((cAlias)->WB_NUMDUP)
	EndIf
	(cAlias)->(DbCloseArea())

Return cNum

//-------------------------------------------------------------------
/*/{Protheus.doc} EFI4NumOk
Chamado 001009: o numero pode ser usado pelo processo quando nenhum
titulo (SE2) nem parcela de cambio (SWB) de OUTRO processo o usa.
Titulo do proprio processo: E2_HAWBEIC igual ao processo ou parcela
do processo (SWB) com o mesmo prefixo e numero.

@type static function
@author Joni
@since 25/11/2026
@version 1.0.0
@param cNum, character, numero candidato
@param cHawb, character, processo (sem espacos)
@param nTamNum, numeric, tamanho do E2_NUM
@return logical, .T. se o numero esta livre para o processo
/*/
//-------------------------------------------------------------------
Static Function EFI4NumOk(cNum, cHawb, nTamNum)
	Local cQuery := ""
	Local cAlias := ""
	Local cPrefE := EFI4Sql(EFI4Pref())
	Local cNumP  := EFI4Sql(PadR(cNum, nTamNum))
	Local cHawbW := EFI4Sql(PadR(cHawb, TamSX3("WB_HAWB")[1]))
	Local nQtd   := 0

	//titulos com o numero que nao sao do processo
	cQuery := "SELECT COUNT(*) QTD FROM " + RetSqlName("SE2") + " SE2" + CRLF
	cQuery += "WHERE SE2.D_E_L_E_T_ = ' '" + CRLF
	cQuery += "AND SE2.E2_FILIAL = '" + xFilial("SE2") + "'" + CRLF
	cQuery += "AND SE2.E2_PREFIXO = '" + cPrefE + "'" + CRLF
	cQuery += "AND SE2.E2_NUM = '" + cNumP + "'" + CRLF
	If SE2->(FieldPos("E2_HAWBEIC")) > 0
		cQuery += "AND SE2.E2_HAWBEIC <> '" + EFI4Sql(PadR(cHawb, TamSX3("E2_HAWBEIC")[1])) + "'" + CRLF
	EndIf
	cQuery += "AND NOT EXISTS (SELECT 1 FROM " + RetSqlName("SWB") + " SWB" + CRLF
	cQuery += "    WHERE SWB.D_E_L_E_T_ = ' '" + CRLF
	cQuery += "    AND SWB.WB_FILIAL = '" + xFilial("SWB") + "'" + CRLF
	cQuery += "    AND SWB.WB_HAWB = '" + cHawbW + "'" + CRLF
	cQuery += "    AND SWB.WB_PREFIXO = SE2.E2_PREFIXO" + CRLF
	cQuery += "    AND SWB.WB_NUMDUP = SE2.E2_NUM)"

	cAlias := MPSysOpenQuery(cQuery)
	If (cAlias)->(!Eof())
		nQtd := (cAlias)->QTD
	EndIf
	(cAlias)->(DbCloseArea())

	If nQtd > 0
		Return .F.
	EndIf

	//parcelas de cambio de outro processo com o numero
	cQuery := "SELECT COUNT(*) QTD FROM " + RetSqlName("SWB") + CRLF
	cQuery += "WHERE D_E_L_E_T_ = ' '" + CRLF
	cQuery += "AND WB_FILIAL = '" + xFilial("SWB") + "'" + CRLF
	cQuery += "AND WB_PREFIXO = '" + cPrefE + "'" + CRLF
	cQuery += "AND WB_NUMDUP = '" + cNumP + "'" + CRLF
	cQuery += "AND WB_HAWB <> '" + cHawbW + "'"

	cAlias := MPSysOpenQuery(cQuery)
	If (cAlias)->(!Eof())
		nQtd := (cAlias)->QTD
	EndIf
	(cAlias)->(DbCloseArea())

Return nQtd == 0

//-------------------------------------------------------------------
/*/{Protheus.doc} EFI4Pref
Chamado 001009: prefixo do titulo de adiantamento (EIC no padrao).

@type static function
@author Joni
@since 25/11/2026
@version 1.0.0
@return character, prefixo
/*/
//-------------------------------------------------------------------
Static Function EFI4Pref()
	Local cPref := "EIC"

	If Type("cPrefixo") == "C" .And. !Empty(cPrefixo)
		cPref := cPrefixo
	EndIf

Return PadR(cPref, TamSX3("E2_PREFIXO")[1])

//-------------------------------------------------------------------
/*/{Protheus.doc} EFI4Sql
Chamado 001009: texto para literal SQL (aspas simples dobradas).

@type static function
@author Joni
@since 25/11/2026
@version 1.0.0
@param cTxt, character, texto
@return character, texto pronto para ficar entre aspas simples
/*/
//-------------------------------------------------------------------
Static Function EFI4Sql(cTxt)
Return StrTran(cTxt, "'", "''")
