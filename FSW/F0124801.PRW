#Include "Protheus.ch"

#DEFINE F248_PARAM	"COA_WFTRAP"

// Posições do array do título (fTitulo)
#DEFINE T_FIL		1
#DEFINE T_PREF		2
#DEFINE T_NUM		3
#DEFINE T_PARC		4
#DEFINE T_TIPO		5
#DEFINE T_CLIFOR	6
#DEFINE T_LOJA		7
#DEFINE T_NIVEL		8
#DEFINE T_STATUS	9
#DEFINE T_REC		10
#DEFINE T_VALOR		11
#DEFINE T_NOME		12
#DEFINE T_TAM		12

//-------------------------------------------------------------------
/*/{Protheus.doc} F0124801
Transferência pontual de aprovador do WF de títulos manuais (Contas a Pagar e Contas a Receber).
ID248 - Troca de aprovadores nas rotinas de WF de contas a pagar e a receber (MIT044 - Transferência Pontual de Aprovador, chamado 001027).

Passa a aprovação pendente de UM título, no nível da vez, de um aprovador para outro usuário, sem
mexer na Alçada, nos substitutos, nos níveis já aprovados nem nos níveis seguintes. Atualiza a fila
do WF (Z12) e o aprovador da vez no título (E2_XUAPROV / E1_XUAPROV), acrescenta uma linha no
histórico de alçadas (E2_XHISTAL / E1_XHISTAL), grava o histórico da transferência (P95) e avisa
só o novo aprovador por e-mail. Só executa quem estiver no parâmetro COA_WFTRAP.

Opções no Outras Ações (F050ROT / FA750BRW no Contas a Pagar; FI040ROT / FA740BRW no Contas a Receber):
	U_F0124801("SE2", 1)	Transferência de Aprovador
	U_F0124801("SE2", 2)	Histórico de Transferências
Rotina automática (sem tela), título pelo RECNO:
	U_F0124801(cOrigem, 3, nRecTit, cAprAnt, cAprNov, cJustif, lMail) --> {lOk, cMensagem}

@type 		User Function
@author 	Joni (TOTVS)
@since 		03/12/2026
@version 	1.0
@param 		cOrigem, Character, "SE2" (Contas a Pagar) ou "SE1" (Contas a Receber)
@param 		nOpc, Numeric, 1 = transferência, 2 = histórico, 3 = automática
@param 		nRecTit, Numeric, (automática) RECNO do título no SE2/SE1
@param 		cAprAnt, Character, (automática) aprovador pendente a substituir (vazio = o único pendente do nível)
@param 		cAprNov, Character, (automática) novo aprovador
@param 		cJustif, Character, (automática) justificativa
@param 		lMail, Logical, (automática) envia o e-mail ao novo aprovador (padrão .T.)
@return 	xRet, Array {lOk, cMensagem} na opção 3; Nil nas demais
/*/
//-------------------------------------------------------------------
User Function F0124801(cOrigem, nOpc, nRecTit, cAprAnt, cAprNov, cJustif, lMail)

	Local aArea := FWGetArea()
	Local xRet  := Nil

	Default cOrigem := "SE2"
	Default nOpc    := 1
	Default nRecTit := 0
	Default cAprAnt := ""
	Default cAprNov := ""
	Default cJustif := ""
	Default lMail   := .T.

	cOrigem := Upper(AllTrim(cOrigem))

	If !(cOrigem $ "SE2|SE1")
		xRet := {.F., "Origem inválida: " + cOrigem}
	ElseIf !AliasInDic("P95")
		xRet := {.F., "Tabela P95 (histórico de transferências) não encontrada. Aplique o update do chamado 001027 antes de usar a rotina."}
		If nOpc <> 3
			Help(NIL, NIL, "F0124801", NIL, xRet[2], 1, 0)
		EndIf
	ElseIf nOpc == 1
		fTransf(cOrigem)
	ElseIf nOpc == 2
		fHistor(cOrigem)
	ElseIf nOpc == 3
		xRet := fAuto(cOrigem, nRecTit, cAprAnt, cAprNov, cJustif, lMail)
	EndIf

	If nOpc <> 3
		xRet := Nil
	EndIf

	FWRestArea(aArea)

Return xRet

//-------------------------------------------------------------------
/*/{Protheus.doc} fTransf
Tela da transferência de aprovador do título posicionado.
@type Static Function
/*/
//-------------------------------------------------------------------
Static Function fTransf(cOrigem)

	Local aT      := {}
	Local aFila   := {}
	Local aPend   := {}
	Local aItens  := {}
	Local cMsg    := ""
	Local cAtual  := ""
	Local cNovo   := Space(TamSX3("Z12_APROVA")[1])
	Local cNomNov := ""
	Local cJust   := ""
	Local cCart   := IIf(cOrigem == "SE2", "Contas a Pagar", "Contas a Receber")
	Local cRotulo := IIf(cOrigem == "SE2", "Fornecedor:", "Cliente:")
	Local nI      := 0
	Local oDlg    := Nil
	Local oCbo    := Nil
	Local oGetNov := Nil
	Local oSayNom := Nil
	Local oJust   := Nil
	Local oFont   := TFont():New("Arial", , -12, , .T.)

	If !fAutoriz()
		Help(NIL, NIL, "F0124801", NIL, "Usuário não autorizado a realizar a transferência de aprovadores.", 1, 0, NIL, NIL, NIL, NIL, NIL, ;
			{"Solicite a inclusão do seu usuário no parâmetro " + F248_PARAM + "."})
		Return Nil
	EndIf

	aT    := fTitulo(cOrigem)
	aFila := fFila(cOrigem, aT)
	If !fValTit(aT, aFila, @cMsg)
		Help(NIL, NIL, "F0124801", NIL, cMsg, 1, 0)
		Return Nil
	EndIf

	aPend := fPendentes(aFila, aT[T_NIVEL])
	For nI := 1 To Len(aPend)
		aAdd(aItens, aPend[nI][1] + " - " + aPend[nI][2])
	Next nI
	cAtual := aItens[1]

	DEFINE MSDIALOG oDlg TITLE "Transferência de Aprovador - " + cCart FROM 0, 0 TO 470, 640 PIXEL

	@ 008, 010 SAY "Título:" OF oDlg PIXEL SIZE 060, 10 FONT oFont
	@ 008, 075 SAY AllTrim(aT[T_PREF]) + " / " + AllTrim(aT[T_NUM]) + " / " + AllTrim(aT[T_PARC]) + " / " + AllTrim(aT[T_TIPO]) + ;
		"   (filial " + AllTrim(aT[T_FIL]) + ")" OF oDlg PIXEL SIZE 240, 10

	@ 020, 010 SAY cRotulo OF oDlg PIXEL SIZE 060, 10 FONT oFont
	@ 020, 075 SAY aT[T_CLIFOR] + "/" + aT[T_LOJA] + " - " + AllTrim(aT[T_NOME]) OF oDlg PIXEL SIZE 240, 10

	@ 032, 010 SAY "Valor:" OF oDlg PIXEL SIZE 060, 10 FONT oFont
	@ 032, 075 SAY AllTrim(Transform(aT[T_VALOR], PesqPict(cOrigem, IIf(cOrigem == "SE2", "E2_VALOR", "E1_VALOR")))) OF oDlg PIXEL SIZE 120, 10

	@ 044, 010 SAY "Nível pendente:" OF oDlg PIXEL SIZE 060, 10 FONT oFont
	@ 044, 075 SAY aT[T_NIVEL] OF oDlg PIXEL SIZE 060, 10

	@ 060, 010 SAY "Aprovador atual:" OF oDlg PIXEL SIZE 060, 10 FONT oFont
	@ 058, 075 MSCOMBOBOX oCbo VAR cAtual ITEMS aItens SIZE 235, 12 OF oDlg PIXEL

	@ 078, 010 SAY "Novo aprovador:" OF oDlg PIXEL SIZE 060, 10 FONT oFont
	@ 076, 075 MSGET oGetNov VAR cNovo SIZE 045, 10 OF oDlg PIXEL F3 "USR" VALID fNomeNovo(cNovo, @cNomNov, oSayNom)
	@ 078, 130 SAY oSayNom VAR cNomNov OF oDlg PIXEL SIZE 180, 10

	@ 094, 010 SAY "Justificativa:" OF oDlg PIXEL SIZE 060, 10 FONT oFont
	@ 094, 075 GET oJust VAR cJust MEMO SIZE 235, 090 OF oDlg PIXEL

	@ 192, 010 SAY "A transferência vale só para este título e para o nível pendente. A alçada, os substitutos e os demais níveis não mudam. " + ;
		"Só o novo aprovador recebe o e-mail." OF oDlg PIXEL SIZE 300, 20

	@ 214, 180 BUTTON "Confirmar" SIZE 060, 014 OF oDlg PIXEL ;
		ACTION IIf(fConfirma(cOrigem, aT, Left(cAtual, Len(aPend[1][1])), cNovo, cJust, aPend), oDlg:End(), Nil)
	@ 214, 250 BUTTON "Cancelar" SIZE 060, 014 OF oDlg PIXEL ACTION oDlg:End()

	ACTIVATE MSDIALOG oDlg CENTERED

Return Nil

//-------------------------------------------------------------------
/*/{Protheus.doc} fNomeNovo
Mostra o nome do usuário informado como novo aprovador (a validação completa é feita no Confirmar).
@type Static Function
/*/
//-------------------------------------------------------------------
Static Function fNomeNovo(cNovo, cNomNov, oSayNom)

	If Empty(cNovo)
		cNomNov := ""
	Else
		cNomNov := AllTrim(UsrRetName(cNovo))
		If Empty(cNomNov)
			cNomNov := "(usuário não encontrado)"
		Else
			cNomNov += " - " + AllTrim(UsrFullName(cNovo))
		EndIf
	EndIf

	If oSayNom <> Nil
		oSayNom:SetText(cNomNov)
	EndIf

Return .T.

//-------------------------------------------------------------------
/*/{Protheus.doc} fConfirma
Valida, pede a confirmação e executa a transferência a partir da tela.
@type Static Function
@return lFecha, Logical, .T. quando a transferência foi gravada (fecha a tela)
/*/
//-------------------------------------------------------------------
Static Function fConfirma(cOrigem, aT, cAnt, cNovo, cJust, aPend)

	Local cMsg := ""

	If !fValNovo(cNovo, cAnt, aPend, @cMsg)
		Help(NIL, NIL, "F0124801", NIL, cMsg, 1, 0)
		Return .F.
	EndIf

	If Empty(AllTrim(cJust))
		Help(NIL, NIL, "F0124801", NIL, "Informe a justificativa para realizar a transferência de aprovador.", 1, 0)
		Return .F.
	EndIf

	If !MsgYesNo("Confirma a transferência da responsabilidade de aprovação do título para o usuário selecionado?" + CRLF + CRLF + ;
			"De: " + AllTrim(cAnt) + " - " + AllTrim(UsrRetName(cAnt)) + CRLF + ;
			"Para: " + AllTrim(cNovo) + " - " + AllTrim(UsrRetName(cNovo)), "Transferência de Aprovador")
		Return .F.
	EndIf

	If !fExecuta(cOrigem, aT, cAnt, cNovo, cJust, .T., @cMsg)
		Help(NIL, NIL, "F0124801", NIL, cMsg, 1, 0)
		Return .F.
	EndIf

	MsgInfo("Transferência de aprovador realizada com sucesso." + IIf(Empty(cMsg), "", CRLF + CRLF + cMsg), "Transferência de Aprovador")

Return .T.

//-------------------------------------------------------------------
/*/{Protheus.doc} fAuto
Transferência sem tela (rotina automática). Faz as mesmas validações da tela.
@type Static Function
@return aRet, Array, {lOk, cMensagem}
/*/
//-------------------------------------------------------------------
Static Function fAuto(cOrigem, nRecTit, cAnt, cNovo, cJust, lMail)

	Local aT    := {}
	Local aFila := {}
	Local aPend := {}
	Local cMsg  := ""

	If !fAutoriz()
		Return {.F., "Usuário não autorizado a realizar a transferência de aprovadores."}
	EndIf

	(cOrigem)->(DbGoTo(nRecTit))
	If (cOrigem)->(Eof()) .Or. (cOrigem)->(Deleted())
		Return {.F., "Título não encontrado (RECNO " + cValToChar(nRecTit) + ")."}
	EndIf

	aT    := fTitulo(cOrigem)
	aFila := fFila(cOrigem, aT)
	If !fValTit(aT, aFila, @cMsg)
		Return {.F., cMsg}
	EndIf

	aPend := fPendentes(aFila, aT[T_NIVEL])
	cAnt  := PadR(AllTrim(cAnt), Len(aPend[1][1]))
	cNovo := PadR(AllTrim(cNovo), Len(aPend[1][1]))
	If Empty(cAnt)
		If Len(aPend) > 1
			Return {.F., "O nível pendente tem mais de um aprovador: informe qual será substituído."}
		EndIf
		cAnt := aPend[1][1]
	ElseIf aScan(aPend, {|x| x[1] == cAnt}) == 0
		Return {.F., "O usuário " + AllTrim(cAnt) + " não é aprovador pendente do nível " + aT[T_NIVEL] + " deste título."}
	EndIf

	If !fValNovo(cNovo, cAnt, aPend, @cMsg)
		Return {.F., cMsg}
	EndIf

	If Empty(AllTrim(cJust))
		Return {.F., "Informe a justificativa para realizar a transferência de aprovador."}
	EndIf

	If !fExecuta(cOrigem, aT, cAnt, cNovo, cJust, lMail, @cMsg)
		Return {.F., cMsg}
	EndIf

Return {.T., "Transferência de aprovador realizada com sucesso." + IIf(Empty(cMsg), "", " " + cMsg)}

//-------------------------------------------------------------------
/*/{Protheus.doc} fAutoriz
Usuário logado está no parâmetro COA_WFTRAP (códigos separados por barra; aceita também ; , |).
@type Static Function
/*/
//-------------------------------------------------------------------
Static Function fAutoriz()

	Local cLista := AllTrim(SuperGetMV(F248_PARAM, .F., ""))

	cLista := StrTran(StrTran(StrTran(StrTran(cLista, ";", "/"), ",", "/"), "|", "/"), " ", "")

Return !Empty(cLista) .And. !Empty(__cUserID) .And. ("/" + AllTrim(__cUserID) + "/") $ ("/" + cLista + "/")

//-------------------------------------------------------------------
/*/{Protheus.doc} fTitulo
Dados do título posicionado no SE2 ou SE1.
@type Static Function
/*/
//-------------------------------------------------------------------
Static Function fTitulo(cOrigem)

	Local aT := Array(T_TAM)

	If cOrigem == "SE2"
		aT[T_FIL]    := SE2->E2_FILIAL
		aT[T_PREF]   := SE2->E2_PREFIXO
		aT[T_NUM]    := SE2->E2_NUM
		aT[T_PARC]   := SE2->E2_PARCELA
		aT[T_TIPO]   := SE2->E2_TIPO
		aT[T_CLIFOR] := SE2->E2_FORNECE
		aT[T_LOJA]   := SE2->E2_LOJA
		aT[T_NIVEL]  := SE2->E2_XANIVEL
		aT[T_STATUS] := SE2->E2_XSTAPRO
		aT[T_REC]    := SE2->(RecNo())
		aT[T_VALOR]  := SE2->E2_VALOR
		aT[T_NOME]   := SE2->E2_NOMFOR
	Else
		aT[T_FIL]    := SE1->E1_FILIAL
		aT[T_PREF]   := SE1->E1_PREFIXO
		aT[T_NUM]    := SE1->E1_NUM
		aT[T_PARC]   := SE1->E1_PARCELA
		aT[T_TIPO]   := SE1->E1_TIPO
		aT[T_CLIFOR] := SE1->E1_CLIENTE
		aT[T_LOJA]   := SE1->E1_LOJA
		aT[T_NIVEL]  := SE1->E1_XANIVEL
		aT[T_STATUS] := SE1->E1_XSTAPRO
		aT[T_REC]    := SE1->(RecNo())
		aT[T_VALOR]  := SE1->E1_VALOR
		aT[T_NOME]   := SE1->E1_NOMCLI
	EndIf

Return aT

//-------------------------------------------------------------------
/*/{Protheus.doc} fFila
Fila do WF do título (Z12), todos os níveis e status: {RECNO, nível, aprovador, status}.
Mesma ligação das telas de aprovação: Z12_FILORI = filial do título.
@type Static Function
/*/
//-------------------------------------------------------------------
Static Function fFila(cOrigem, aT)

	Local aFila := {}
	Local cAli  := ""
	Local cSql  := ""

	cSql := "SELECT Z12.R_E_C_N_O_ AS REC, Z12.Z12_NIVEL, Z12.Z12_APROVA, Z12.Z12_STATUS "
	cSql += "  FROM " + RetSqlName("Z12") + " Z12 "
	cSql += " WHERE Z12.Z12_ORIGEM = '" + cOrigem + "' "
	cSql += "   AND Z12.Z12_FILORI = '" + aT[T_FIL] + "' "
	cSql += "   AND Z12.Z12_PREFIX = '" + aT[T_PREF] + "' "
	cSql += "   AND Z12.Z12_TITULO = '" + aT[T_NUM] + "' "
	cSql += "   AND Z12.Z12_PARCEL = '" + aT[T_PARC] + "' "
	cSql += "   AND Z12.Z12_TIPO   = '" + aT[T_TIPO] + "' "
	cSql += "   AND Z12.Z12_CLIFOR = '" + aT[T_CLIFOR] + "' "
	cSql += "   AND Z12.Z12_LOJA   = '" + aT[T_LOJA] + "' "
	cSql += "   AND Z12.D_E_L_E_T_ = ' ' "
	cSql += " ORDER BY Z12.Z12_NIVEL, Z12.R_E_C_N_O_ "

	cAli := MPSysOpenQuery(ChangeQuery(cSql))
	While (cAli)->(!Eof())
		aAdd(aFila, {(cAli)->REC, (cAli)->Z12_NIVEL, (cAli)->Z12_APROVA, (cAli)->Z12_STATUS})
		(cAli)->(DbSkip())
	EndDo
	(cAli)->(DbCloseArea())

Return aFila

//-------------------------------------------------------------------
/*/{Protheus.doc} fValTit
Título submetido ao WF e com aprovação pendente no nível da vez.
@type Static Function
/*/
//-------------------------------------------------------------------
Static Function fValTit(aT, aFila, cMsg)

	If Empty(aFila)
		cMsg := "O título selecionado não está submetido ao workflow de aprovação."
		Return .F.
	EndIf

	If AllTrim(aT[T_STATUS]) <> "P" .Or. Empty(aT[T_NIVEL]) .Or. ;
			aScan(aFila, {|x| x[4] == "P" .And. x[2] == aT[T_NIVEL]}) == 0
		cMsg := "O título selecionado não possui aprovação pendente para transferência."
		Return .F.
	EndIf

Return .T.

//-------------------------------------------------------------------
/*/{Protheus.doc} fPendentes
Aprovadores pendentes (sem repetir) no nível da vez: {código, login}.
@type Static Function
/*/
//-------------------------------------------------------------------
Static Function fPendentes(aFila, cNivel)

	Local aPend := {}
	Local nI    := 0

	For nI := 1 To Len(aFila)
		If aFila[nI][4] == "P" .And. aFila[nI][2] == cNivel .And. aScan(aPend, {|x| x[1] == aFila[nI][3]}) == 0
			aAdd(aPend, {aFila[nI][3], AllTrim(UsrRetName(aFila[nI][3]))})
		EndIf
	Next nI

Return aPend

//-------------------------------------------------------------------
/*/{Protheus.doc} fValNovo
Valida o novo aprovador: informado, cadastrado, ativo, com e-mail e diferente dos aprovadores
pendentes do nível.
@type Static Function
/*/
//-------------------------------------------------------------------
Static Function fValNovo(cNovo, cAnt, aPend, cMsg)

	Local aUsr := {}

	If Empty(cNovo)
		cMsg := "Selecione o usuário que será responsável pela aprovação do título."
		Return .F.
	EndIf

	PswOrder(1)
	If !PswSeek(AllTrim(cNovo), .T.)
		cMsg := "O usuário " + AllTrim(cNovo) + " não foi encontrado no cadastro de usuários do Protheus."
		Return .F.
	EndIf

	aUsr := PswRet()
	If Len(aUsr) > 0 .And. Len(aUsr[1]) >= 17 .And. ValType(aUsr[1][17]) == "L" .And. aUsr[1][17]
		cMsg := "O usuário selecionado encontra-se inativo na base do Protheus."
		Return .F.
	EndIf

	If Empty(AllTrim(UsrRetMail(cNovo)))
		cMsg := "O usuário selecionado não possui e-mail cadastrado no Protheus. O WF exige e-mail para avisar o aprovador."
		Return .F.
	EndIf

	If AllTrim(cNovo) == AllTrim(cAnt)
		cMsg := "O usuário selecionado já é o aprovador atual deste nível do título."
		Return .F.
	EndIf

	If aScan(aPend, {|x| AllTrim(x[1]) == AllTrim(cNovo)}) > 0
		cMsg := "O usuário selecionado já é aprovador pendente deste nível do título."
		Return .F.
	EndIf

Return .T.

//-------------------------------------------------------------------
/*/{Protheus.doc} fExecuta
Grava a transferência e, se pedido, avisa o novo aprovador.
@type Static Function
/*/
//-------------------------------------------------------------------
Static Function fExecuta(cOrigem, aT, cAnt, cNovo, cJust, lMail, cMsg)

	Local lOk := .F.

	cMsg := ""
	lOk  := fGrava(cOrigem, aT, cAnt, cNovo, cJust, @cMsg)

	If lOk .And. lMail
		If !fMail(cOrigem, aT, cAnt, cNovo, cJust)
			cMsg := "Atenção: o e-mail ao novo aprovador não foi enviado (veja o log de e-mails). A transferência está gravada."
		EndIf
	EndIf

Return lOk

//-------------------------------------------------------------------
/*/{Protheus.doc} fGrava
Trava o título e as linhas pendentes do aprovador anterior no nível, reconfere e grava:
Z12 (novo aprovador), título (aprovador da vez e histórico de alçadas) e P95 (histórico da transferência).
Se o título foi aprovado, reprovado ou transferido por outra pessoa no mesmo instante, nada é gravado.
@type Static Function
/*/
//-------------------------------------------------------------------
Static Function fGrava(cOrigem, aT, cAnt, cNovo, cJust, cMsg)

	Local aFila  := {}
	Local aRecs  := {}
	Local cPre   := IIf(cOrigem == "SE2", "E2_", "E1_")
	Local cHist  := ""
	Local cFilWF := ""
	Local cHora  := Time()
	Local lOk    := .T.
	Local nI     := 0

	// Linhas pendentes do aprovador anterior no nível da vez
	aFila := fFila(cOrigem, aT)
	For nI := 1 To Len(aFila)
		If aFila[nI][4] == "P" .And. aFila[nI][2] == aT[T_NIVEL] .And. AllTrim(aFila[nI][3]) == AllTrim(cAnt)
			aAdd(aRecs, aFila[nI][1])
		EndIf
	Next nI

	If Empty(aRecs)
		cMsg := "O título não está mais pendente com o aprovador " + AllTrim(cAnt) + " no nível " + aT[T_NIVEL] + ;
			" (foi aprovado, reprovado ou transferido por outro usuário). Nada foi gravado."
		Return .F.
	EndIf

	BEGIN TRANSACTION

		// Título: trava e reconfere status e nível
		(cOrigem)->(DbGoTo(aT[T_REC]))
		If (cOrigem)->(Eof()) .Or. !(cOrigem)->(RecLock(cOrigem, .F.))
			lOk  := .F.
			cMsg := "Não foi possível travar o título para a transferência. Tente de novo."
		ElseIf AllTrim((cOrigem)->(FieldGet(FieldPos(cPre + "XSTAPRO")))) <> "P" .Or. ;
				(cOrigem)->(FieldGet(FieldPos(cPre + "XANIVEL"))) <> aT[T_NIVEL]
			lOk  := .F.
			cMsg := "O título mudou de situação enquanto a transferência era feita (aprovado, reprovado ou mudou de nível). Nada foi gravado."
		EndIf

		// Fila: trava cada linha e reconfere status, nível e aprovador
		For nI := 1 To Len(aRecs)
			If !lOk
				Exit
			EndIf
			Z12->(DbGoTo(aRecs[nI]))
			If Z12->(Eof()) .Or. !Z12->(RecLock("Z12", .F.))
				lOk  := .F.
				cMsg := "Não foi possível travar a fila de aprovação do título. Tente de novo."
			ElseIf Z12->Z12_STATUS <> "P" .Or. Z12->Z12_NIVEL <> aT[T_NIVEL] .Or. AllTrim(Z12->Z12_APROVA) <> AllTrim(cAnt)
				lOk  := .F.
				cMsg := "O título foi aprovado, reprovado ou transferido por outro usuário no mesmo instante. Nada foi gravado."
			EndIf
		Next nI

		If lOk
			For nI := 1 To Len(aRecs)
				Z12->(DbGoTo(aRecs[nI]))
				Z12->Z12_APROVA := cNovo
				Z12->Z12_APRNOM := UsrRetName(cNovo)
				cFilWF          := Z12->Z12_FILIAL
				Z12->(MsUnLock())
			Next nI

			(cOrigem)->(DbGoTo(aT[T_REC]))
			If AllTrim((cOrigem)->(FieldGet(FieldPos(cPre + "XUAPROV")))) == AllTrim(cAnt)
				(cOrigem)->(FieldPut(FieldPos(cPre + "XUAPROV"), cNovo))
			EndIf
			cHist := (cOrigem)->(FieldGet(FieldPos(cPre + "XHISTAL"))) + CRLF
			cHist += " TRANSFERÊNCIA DE APROVADOR - Data: " + DToC(dDataBase) + " - Hora: " + cHora + ;
				" - Usuario: " + __cUserID + "-" + UsrRetName(__cUserID) + CRLF
			cHist += " Nivel: " + aT[T_NIVEL] + " - De: " + AllTrim(cAnt) + "-" + UsrRetName(cAnt) + ;
				" - Para: " + AllTrim(cNovo) + "-" + UsrRetName(cNovo) + CRLF
			cHist += " Justificativa: " + AllTrim(cJust) + CRLF
			cHist += " Status: AGUARDANDO APROVAÇÃO " + CRLF
			cHist += " ------------------------------------------------------------ " + CRLF
			(cOrigem)->(FieldPut(FieldPos(cPre + "XHISTAL"), cHist))
			(cOrigem)->(MsUnLock())

			RecLock("P95", .T.)
			P95->P95_FILIAL := IIf(Empty(cFilWF), xFilial("P95"), cFilWF)
			P95->P95_ORIGEM := cOrigem
			P95->P95_FILORI := aT[T_FIL]
			P95->P95_PREFIX := aT[T_PREF]
			P95->P95_TITULO := aT[T_NUM]
			P95->P95_PARCEL := aT[T_PARC]
			P95->P95_TIPO   := aT[T_TIPO]
			P95->P95_CLIFOR := aT[T_CLIFOR]
			P95->P95_LOJA   := aT[T_LOJA]
			P95->P95_NIVEL  := aT[T_NIVEL]
			P95->P95_APRANT := cAnt
			P95->P95_APRNOV := cNovo
			P95->P95_USUARI := __cUserID
			P95->P95_DATA   := dDataBase
			P95->P95_HORA   := cHora
			P95->P95_JUSTIF := AllTrim(cJust)
			P95->(MsUnLock())
		Else
			DisarmTransaction()
		EndIf

	END TRANSACTION

	MsUnLockAll()

Return lOk

//-------------------------------------------------------------------
/*/{Protheus.doc} fMail
E-mail ao novo aprovador, no layout do aviso do WF ("aguardando análise"), SEM cópias.
@type Static Function
/*/
//-------------------------------------------------------------------
Static Function fMail(cOrigem, aT, cAnt, cNovo, cJust)

	Local cAli      := cOrigem
	Local cPre      := IIf(cOrigem == "SE2", "E2_", "E1_")
	Local cCart     := IIf(cOrigem == "SE2", "AP", "AR")
	Local cPara     := AllTrim(UsrRetMail(cNovo))
	Local cNomeUser := AllTrim(UsrRetName(cNovo))
	Local cAssunto  := ""
	Local cCorpo    := ""
	Local cObsMail  := ""
	Local cCriador  := ""
	Local cSubst    := ""

	(cAli)->(DbGoTo(aT[T_REC]))
	cCriador := (cAli)->(FWLeUserlg(cPre + "USERLGI"))
	cSubst   := U_GetSubst(cNovo)
	cAssunto := "[WF INTERNO CAOA] TITULO " + cCart + " MANUAL AGUARDANDO ANALISE Nro." + AllTrim(aT[T_NUM]) + " - TRANSFERENCIA DE APROVADOR"

	cCorpo := "<p style='font-family:Arial;font-size:12px;'>Olá, " + cNomeUser + ".<br>"
	cCorpo += "A aprovação do título manual " + cCart + " abaixo foi transferida para você e aguarda a sua análise.</p>"
	cCorpo += "<table border='1' cellspacing='0' cellpadding='4' style='border-collapse:collapse;font-family:Arial;font-size:12px;'>"
	cCorpo += fLinha("Empresa do grupo", fCampo(cAli, cPre + "FILIAL"))
	cCorpo += fLinha("Filial", fCampo(cAli, cPre + "FILORIG"))
	cCorpo += fLinha("Número do registro " + cCart, fCampo(cAli, cPre + "NUM"))
	cCorpo += fLinha("Parcela " + cCart, fCampo(cAli, cPre + "PARCELA"))
	If cOrigem == "SE2"
		cCorpo += fLinha("Código do fornecedor", fCampo(cAli, "E2_FORNECE"))
		cCorpo += fLinha("Loja do fornecedor", fCampo(cAli, "E2_LOJA"))
		cCorpo += fLinha("Nome do fornecedor", fCampo(cAli, "E2_NOMFOR"))
	Else
		cCorpo += fLinha("Código do cliente", fCampo(cAli, "E1_CLIENTE"))
		cCorpo += fLinha("Loja do cliente", fCampo(cAli, "E1_LOJA"))
		cCorpo += fLinha("Nome do cliente", fCampo(cAli, "E1_NOMCLI"))
	EndIf
	cCorpo += fLinha("Emissão", fCampo(cAli, cPre + "EMISSAO"))
	cCorpo += fLinha("Vencimento", fCampo(cAli, cPre + "VENCTO"))
	cCorpo += fLinha("Vencimento real", fCampo(cAli, cPre + "VENCREA"))
	cCorpo += fLinha("Valor", AllTrim(Transform(aT[T_VALOR], PesqPict(cAli, cPre + "VALOR"))))
	cCorpo += fLinha("Tipo Protheus", fCampo(cAli, cPre + "TIPO"))
	cCorpo += fLinha("Tipo CAOA", fCampo(cAli, cPre + "XTPSAP"))
	cCorpo += fLinha("Natureza financeiro", fCampo(cAli, cPre + "NATUREZ"))
	If cOrigem == "SE2"
		cCorpo += fLinha("Natureza CAOA", fCampo(cAli, "E2_XTNATUR"))
	EndIf
	cCorpo += fLinha("Histórico de inclusão CAOA", fCampo(cAli, cPre + "HIST"))
	cCorpo += fLinha("Observações e justificativas", fCampo(cAli, cPre + "XOBSJUT"))
	cCorpo += fLinha("Historico de Alçadas", StrTran(fCampo(cAli, cPre + "XHISTAL"), CRLF, "<br>"))
	cCorpo += fLinha("Usuário de inclusão", cCriador)
	cCorpo += fLinha("Nível de aprovação", aT[T_NIVEL])
	cCorpo += fLinha("Aprovador anterior", AllTrim(cAnt) + " - " + AllTrim(UsrRetName(cAnt)))
	cCorpo += fLinha("Destinado ao aprovador", cNomeUser)
	If !Empty(cSubst)
		cCorpo += fLinha("Aprovador Substituto", UsrRetName(cSubst))
	EndIf
	cCorpo += fLinha("Transferido por", AllTrim(__cUserID) + " - " + AllTrim(UsrRetName(__cUserID)))
	cCorpo += fLinha("Justificativa da transferência", StrTran(AllTrim(cJust), CRLF, "<br>"))
	cCorpo += fLinha("Status do título", "EM APROVAÇÃO")
	cCorpo += "</table>"
	cCorpo += "<br><br>"
	cCorpo += "Atenciosamente"
	cCorpo += "<br>"
	cCorpo += "Setor Financeiro - CAOA"
	cCorpo += "<br>"

	cObsMail := "Usuario: " + cNovo + " - " + cNomeUser + CRLF
	cObsMail += "Transferencia de aprovador (F0124801): " + DToC(Date())

	// Só o novo aprovador: sem cópias (RN16 + resposta do Financeiro de 03/12/2026)
	//        (cMailDestino, cMailCopia, cAssunto, cHtml, aAttach, lMsgErro, lMsgOK, Rotina, Observação)
Return U_ZGENMAIL(cPara, "", cAssunto, cCorpo, , .F., .F., "F0124801", cObsMail)

//-------------------------------------------------------------------
/*/{Protheus.doc} fLinha
Linha da tabela do e-mail.
@type Static Function
/*/
//-------------------------------------------------------------------
Static Function fLinha(cRotulo, cValor)
Return "<tr><td><b>" + cRotulo + "</b></td><td>" + cValor + "</td></tr>"

//-------------------------------------------------------------------
/*/{Protheus.doc} fCampo
Conteúdo do campo do título posicionado, como texto (vazio se o campo não existir).
@type Static Function
/*/
//-------------------------------------------------------------------
Static Function fCampo(cAli, cCampo)

	Local nPos := (cAli)->(FieldPos(cCampo))
	Local xVal := Nil

	If nPos == 0
		Return ""
	EndIf

	xVal := (cAli)->(FieldGet(nPos))
	If ValType(xVal) == "D"
		Return DToC(xVal)
	ElseIf ValType(xVal) == "N"
		Return cValToChar(xVal)
	EndIf

Return AllTrim(cValToChar(xVal))

//-------------------------------------------------------------------
/*/{Protheus.doc} fHistor
Histórico de transferências do título posicionado (P95).
@type Static Function
/*/
//-------------------------------------------------------------------
Static Function fHistor(cOrigem)

	Local aT     := fTitulo(cOrigem)
	Local aDados := {}
	Local cAli   := ""
	Local cSql   := ""
	Local cCart  := IIf(cOrigem == "SE2", "Contas a Pagar", "Contas a Receber")
	Local oDlg   := Nil
	Local oLbx   := Nil

	cSql := "SELECT P95.R_E_C_N_O_ AS REC "
	cSql += "  FROM " + RetSqlName("P95") + " P95 "
	cSql += " WHERE P95.P95_ORIGEM = '" + cOrigem + "' "
	cSql += "   AND P95.P95_FILORI = '" + aT[T_FIL] + "' "
	cSql += "   AND P95.P95_PREFIX = '" + aT[T_PREF] + "' "
	cSql += "   AND P95.P95_TITULO = '" + aT[T_NUM] + "' "
	cSql += "   AND P95.P95_PARCEL = '" + aT[T_PARC] + "' "
	cSql += "   AND P95.P95_TIPO   = '" + aT[T_TIPO] + "' "
	cSql += "   AND P95.P95_CLIFOR = '" + aT[T_CLIFOR] + "' "
	cSql += "   AND P95.P95_LOJA   = '" + aT[T_LOJA] + "' "
	cSql += "   AND P95.D_E_L_E_T_ = ' ' "
	cSql += " ORDER BY P95.P95_DATA, P95.P95_HORA, P95.R_E_C_N_O_ "

	cAli := MPSysOpenQuery(ChangeQuery(cSql))
	While (cAli)->(!Eof())
		P95->(DbGoTo((cAli)->REC))
		aAdd(aDados, {DToC(P95->P95_DATA), P95->P95_HORA, P95->P95_NIVEL, ;
			AllTrim(P95->P95_APRANT) + " - " + AllTrim(UsrRetName(P95->P95_APRANT)), ;
			AllTrim(P95->P95_APRNOV) + " - " + AllTrim(UsrRetName(P95->P95_APRNOV)), ;
			AllTrim(P95->P95_USUARI) + " - " + AllTrim(UsrRetName(P95->P95_USUARI)), ;
			StrTran(AllTrim(P95->P95_JUSTIF), CRLF, " ")})
		(cAli)->(DbSkip())
	EndDo
	(cAli)->(DbCloseArea())

	If Empty(aDados)
		MsgInfo("Não há transferências de aprovador registradas para o título " + AllTrim(aT[T_PREF]) + " / " + ;
			AllTrim(aT[T_NUM]) + " / " + AllTrim(aT[T_PARC]) + ".", "Histórico de Transferências")
		Return Nil
	EndIf

	DEFINE MSDIALOG oDlg TITLE "Histórico de Transferências - " + cCart + " - Título " + AllTrim(aT[T_PREF]) + " / " + ;
		AllTrim(aT[T_NUM]) + " / " + AllTrim(aT[T_PARC]) + " / " + AllTrim(aT[T_TIPO]) FROM 0, 0 TO 360, 900 PIXEL

	@ 005, 005 LISTBOX oLbx FIELDS HEADER "Data", "Hora", "Nível", "Aprovador anterior", "Novo aprovador", "Transferido por", "Justificativa" ;
		SIZE 440, 150 OF oDlg PIXEL
	oLbx:SetArray(aDados)
	oLbx:bLine := {|| {aDados[oLbx:nAt][1], aDados[oLbx:nAt][2], aDados[oLbx:nAt][3], aDados[oLbx:nAt][4], ;
		aDados[oLbx:nAt][5], aDados[oLbx:nAt][6], aDados[oLbx:nAt][7]}}

	@ 162, 385 BUTTON "Fechar" SIZE 060, 014 OF oDlg PIXEL ACTION oDlg:End()

	ACTIVATE MSDIALOG oDlg CENTERED

Return Nil
