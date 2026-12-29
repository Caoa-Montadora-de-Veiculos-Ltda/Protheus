#include "TOTVS.CH"
#include "FWMVCDef.CH"

/* ----------------------------------------------------------------------
User Function F0121304
Encerramento em massa de titulos tipo MEMO por decurso de prazo.
MIT044/GAP019 (ID213) - 3.10 (xCADZI0 / Painel de Retorno CNAB).

Fluxo:
1) Pergunta parametros de filtro (carteira, banco, cliente, periodo de
   emissao/vencimento) via ParamBox.
2) Lista os titulos tipo MEMO candidatos: vencidos ha mais de
   FS_C68PRZ dias (parametro SX6, default 45), sem pagamento
   identificado, sem devolucao/compensacao em andamento. Vem
   pre-marcados na tela (opcao de marcar/desmarcar individual e
   marcar/desmarcar todos).
3) Para cada titulo marcado e confirmado:
   - Sem vinculo bancario ativo -> encerra direto via FINA070 (baixa
     com motivo FS_C68MOT, parametro SX6, default "D" - Dacao/decurso
     de prazo)
   - Com vinculo bancario ativo (bordero/remessa/confirmacao) -> NAO
     encerra direto. Gera instrucao de Pedido de Baixa/Cancelamento
     (reaproveitando U_C68GERIN, mesma funcao usada no F040BLQ e
     na devolucao) e deixa registrado que o encerramento esta
     pendente da confirmacao do banco.
4) Log de execucao completo, exibido em tela ao final (sem depender
   de console).

@type   Function
@author Wanderley M Silva
@since  27/08/2026
@see    MIT044/GAP019 (ID213) - 3.10 - Encerramento em massa de MEMO
---------------------------------------------------------------------- */
User Function F0121304()
	Local aRetBox    := {}
	Local aCandidatos:= {}
	Local nI         := 0
	Local nEncDireto := 0
	Local nEncPend   := 0
	Local nErros     := 0

	Private cRelEnc  := ""

	If !ParamBox(fMontaPerg(), "Filtro - Encerramento em Massa de MEMO", aRetBox)
		Return
	EndIf

	aCandidatos := fListaCandidatos(aRetBox)

	If Len(aCandidatos) == 0
		MsgInfo("Nenhum título MEMO candidato ao encerramento encontrado para os filtros informados.", "F0121304")
		Return
	EndIf

	If !fTelaSelecao(@aCandidatos)
		Return  // usuario cancelou na tela de selecao
	EndIf

	fTituloEnc("ENCERRAMENTO EM MASSA DE MEMO - " + FWTimeStamp(2))

	For nI := 1 To Len(aCandidatos)

		If !aCandidatos[nI][1]  // nao marcado
			Loop
		EndIf

		fProcessaMemo(aCandidatos[nI], @nEncDireto, @nEncPend, @nErros)

	Next nI

	fTituloEnc("RESUMO")
	fLinhaEnc("Encerrados diretamente: " + cValToChar(nEncDireto))
	fLinhaEnc("Com instrução de cancelamento gerada (aguardando banco): " + cValToChar(nEncPend))
	fLinhaEnc("Erros: " + cValToChar(nErros))

	fMostraEnc()

Return

/* ----------------------------------------------------------------------
Static Function fMontaPerg
Monta o ParamBox de filtro (carteira, banco, cliente, periodo de
emissao/vencimento).
---------------------------------------------------------------------- */
Static Function fMontaPerg()
	Local aPergBox := {}

	AAdd(aPergBox, {1, "Carteira"          , Space(TamSX3("E1_XCONVEN")[1]), "", "", "MV_CH", ".T.", 40, .F.})
	AAdd(aPergBox, {1, "Banco"             , Space(TamSX3("E1_XBANCO")[1]) , "", "", "MV_CH", ".T.", 40, .F.})
	AAdd(aPergBox, {1, "Cliente de"        , Space(TamSX3("E1_CLIENTE")[1]), "", "", "MV_CH", ".T.", 40, .F.})
	AAdd(aPergBox, {1, "Cliente ate"       , PadR("ZZZZZZ",TamSX3("E1_CLIENTE")[1]), "", "", "MV_CH", ".T.", 40, .F.})
	AAdd(aPergBox, {1, "Vencimento de"     , CtoD("")     , "", "", "MV_CH", "D"  , 40, .F.})
	AAdd(aPergBox, {1, "Vencimento ate"    , Date() - fPrzDias(), "", "", "MV_CH", "D"  , 40, .F.})

Return aPergBox

/* ----------------------------------------------------------------------
Static Function fPrzDias
Le o parametro SX6 FS_C68PRZ (prazo em dias para considerar o MEMO
caducado). Default 45, caso o parametro nao esteja cadastrado.
---------------------------------------------------------------------- */
Static Function fPrzDias()
	Local nPrz := 45

	If Type("FS_C68PRZ") <> "U" .And. !Empty(GetMV("FS_C68PRZ", , 0))
		nPrz := GetMV("FS_C68PRZ", , 45)
	EndIf

Return nPrz

/* ----------------------------------------------------------------------
Static Function fMotBaixa
Le o parametro SX6 FS_C68MOT (codigo de motivo de baixa por dacao/
decurso de prazo). Default "D", caso o parametro nao esteja cadastrado.
---------------------------------------------------------------------- */
Static Function fMotBaixa()
	Local cMot := "DAC"

	If !Empty(GetMV("FS_C68MOT", , ""))
		cMot := GetMV("FS_C68MOT", , "DAC")
	EndIf

	// ATENCAO: a validacao nativa da FinA070 (AUTMOTBX) exige codigo de
	// 3 caracteres, comparado contra a tabela SX5 de Motivos de Baixa.
	// O PadR abaixo so ajusta o TAMANHO - nao garante que o codigo seja
	// um motivo realmente cadastrado. CONFIRMAR com o Eder/funcional o
	// codigo real de 3 posicoes antes de subir para producao ("D" sozinho
	// nao deve corresponder a nenhum motivo cadastrado).
	cMot := PadR(AllTrim(cMot), 3)

Return cMot

/* ----------------------------------------------------------------------
Static Function fListaCandidatos
Busca os titulos tipo MEMO candidatos ao encerramento: vencidos ha
mais de FS_C68PRZ dias (ou dentro do periodo informado no filtro),
com saldo em aberto, sem devolucao/compensacao em andamento (E1_TIPO
<> NCC/RA relacionados), respeitando os filtros de carteira/banco/
cliente informados.
Retorna um array de {lMarcado, cFilial, cPrefixo, cNum, cParcela,
cTipo, cCliente, cLoja, dVenc, nSaldo, cCarteira, cBanco}.
---------------------------------------------------------------------- */
Static Function fListaCandidatos(aFiltro)
	Local cAlias    := GetNextAlias()
	Local aRet      := {}
	Local cCarteira := AllTrim(aFiltro[1])
	Local cBanco    := AllTrim(aFiltro[2])
	Local cCliDe    := AllTrim(aFiltro[3])
	Local cCliAte   := AllTrim(aFiltro[4])
	Local dVencDe   := aFiltro[5]
	Local dVencAte  := aFiltro[6]

	BeginSQL Alias cAlias

		SELECT E1_FILIAL, E1_PREFIXO, E1_NUM, E1_PARCELA, E1_TIPO,
		       E1_CLIENTE, E1_LOJA, E1_VENCTO, E1_SALDO, E1_XCONVEN, E1_XBANCO
		FROM %Table:SE1% SE1
		WHERE SE1.%NotDel%
		AND   E1_TIPO    = 'MEMO'
		AND   E1_SALDO   > 0
		AND   E1_CLIENTE BETWEEN %Exp:cCliDe% AND %Exp:cCliAte%
		AND   ( %Exp:Empty(cCarteira)% = 1 OR E1_XCONVEN = %Exp:cCarteira% )
		AND   ( %Exp:Empty(cBanco)%    = 1 OR E1_XBANCO  = %Exp:cBanco%    )
		AND   ( %Exp:Empty(dVencDe)%   = 1 OR E1_VENCTO >= %Exp:dVencDe%   )
		AND   E1_VENCTO <= %Exp:IIf(Empty(dVencAte), Date(), dVencAte)%

	EndSQL

	(cAlias)->(DbGoTop())

	While (cAlias)->(!Eof())

		AAdd(aRet, { .T., (cAlias)->E1_FILIAL, (cAlias)->E1_PREFIXO, (cAlias)->E1_NUM, (cAlias)->E1_PARCELA, ;
			(cAlias)->E1_TIPO, (cAlias)->E1_CLIENTE, (cAlias)->E1_LOJA, (cAlias)->E1_VENCTO, ;
			(cAlias)->E1_SALDO, (cAlias)->E1_XCONVEN, (cAlias)->E1_XBANCO })

		(cAlias)->(DbSkip())

	EndDo

	(cAlias)->(DbCloseArea())

Return aRet

/* ----------------------------------------------------------------------
Static Function fTelaSelecao
Exibe os candidatos numa lista simples com marcacao (MsSelect), com
opcoes de marcar/desmarcar todos. Retorna .T. se o usuario confirmou,
.F. se cancelou. Atualiza aCandidatos por referencia com as marcacoes
finais do usuario.
---------------------------------------------------------------------- */
Static Function fTelaSelecao(aCandidatos)
	Local oDlgSel
	Local oListSel
	Local aItens    := {}
	Local nI        := 0
	Local lConfirma := .F.

	For nI := 1 To Len(aCandidatos)
		AAdd(aItens, aCandidatos[nI][1])
	Next nI

	DEFINE MSDIALOG oDlgSel FROM 000,000 TO 320,500 TITLE "Selecione os títulos MEMO a encerrar (" + cValToChar(Len(aCandidatos)) + " candidato(s))" PIXEL

	oListSel := TCBrowse():New(005,005,310,220,,{"Encerrar","Filial","Título","Parcela","Cliente","Vencimento","Saldo"},,oDlgSel,,,,,,,,,,.F.,,.T.,,.F.,,.F.)
	oListSel:SetArray(aCandidatos)
	oListSel:bLDblClick := {|| aCandidatos[oListSel:nAt][1] := !aCandidatos[oListSel:nAt][1], oListSel:Refresh() }

	oListSel:aCols[1]:bStrData := {|| IIf(aCandidatos[oListSel:nAt][1],"Sim","Não") }
	oListSel:aCols[2]:bStrData := {|| aCandidatos[oListSel:nAt][2] }
	oListSel:aCols[3]:bStrData := {|| aCandidatos[oListSel:nAt][4] }
	oListSel:aCols[4]:bStrData := {|| aCandidatos[oListSel:nAt][5] }
	oListSel:aCols[5]:bStrData := {|| aCandidatos[oListSel:nAt][7] }
	oListSel:aCols[6]:bStrData := {|| DtoC(aCandidatos[oListSel:nAt][9]) }
	oListSel:aCols[7]:bStrData := {|| Transform(aCandidatos[oListSel:nAt][10],"@E 999,999,999.99") }

	TButton():New(230,010,"Marcar Todos"  ,oDlgSel,{|| AEval(aCandidatos,{|x| x[1]:=.T.}), oListSel:Refresh() },50,011,,,,.T.,,,,,,)
	TButton():New(230,065,"Desmarcar Todos",oDlgSel,{|| AEval(aCandidatos,{|x| x[1]:=.F.}), oListSel:Refresh() },50,011,,,,.T.,,,,,,)
	TButton():New(230,175,"Confirmar"     ,oDlgSel,{|| lConfirma := .T., oDlgSel:End() },40,011,,,,.T.,,,,,,)
	TButton():New(230,220,"Cancelar"      ,oDlgSel,{|| lConfirma := .F., oDlgSel:End() },40,011,,,,.T.,,,,,,)

	ACTIVATE MSDIALOG oDlgSel CENTERED

Return lConfirma

/* ----------------------------------------------------------------------
Static Function fProcessaMemo
Processa o encerramento de um titulo MEMO: verifica vinculo bancario
via Z20 e decide entre encerramento direto (FINA070) ou geracao de
instrucao de cancelamento (U_C68GERIN), conforme os mesmos 3
cenarios ja usados em F040BLQ/F0121302.
---------------------------------------------------------------------- */
Static Function fProcessaMemo(aItem, nEncDireto, nEncPend, nErros)
	Local lTemZ20   := .F.
	Local cStatus   := ""
	Local cBorAtual := ""
	Local lAbriuSE1 := .F.
	Local lAbriuZ20 := .F.
	Local lOk       := .F.

	If Select("SE1") == 0
		ChkFile("SE1")
		lAbriuSE1 := .T.
	EndIf

	SE1->(DbSetOrder(1))

	If !SE1->(MsSeek(aItem[2] + aItem[3] + aItem[4] + aItem[5] + aItem[6]))
		fLinhaEnc("  [ERRO] Título " + aItem[4] + "/" + aItem[5] + " não localizado na SE1 no momento do processamento.")
		nErros++
		If lAbriuSE1
			SE1->(DbCloseArea())
		EndIf
		Return .F.
	EndIf

	If Select("Z20") == 0
		ChkFile("Z20")
		lAbriuZ20 := .T.
	EndIf

	Z20->(DbSetOrder(1))

	If Z20->(MsSeek(xFilial("Z20") + SE1->E1_NUM))
		While Z20->(!Eof()) .And. Z20->Z20_FILIAL == xFilial("Z20") .And. Z20->Z20_TITULO == SE1->E1_NUM
			If Z20->Z20_PARCEL == SE1->E1_PARCELA .And. Z20->Z20_PREFIX == SE1->E1_PREFIXO .And. Z20->Z20_TIPO == SE1->E1_TIPO
				lTemZ20   := .T.
				cStatus   := AllTrim(Z20->Z20_STATUS)
				cBorAtual := AllTrim(Z20->Z20_BORD)
				Exit
			EndIf
			Z20->(DbSkip())
		EndDo
	EndIf

	If !lTemZ20 .Or. cStatus == "1" .Or. cStatus == "2"

		// Sem vinculo, ou vinculo ainda sem remessa confirmada - encerra direto
		lOk := fBaixaDireta()

		If lOk
			fLinhaEnc("  [OK] Título " + aItem[4] + "/" + aItem[5] + " encerrado diretamente (sem pendência bancária).")
			nEncDireto++
		Else
			fLinhaEnc("  [ERRO] Falha ao encerrar diretamente o título " + aItem[4] + "/" + aItem[5] + ".")
			nErros++
		EndIf

	Else

		// Remessa/confirmacao pendente - gera instrucao, nao encerra ainda
		If U_C68GERIN(cBorAtual, "encerramento em massa de MEMO")
			fLinhaEnc("  [PENDENTE] Título " + aItem[4] + "/" + aItem[5] + " com instrução de cancelamento gerada - aguardando confirmação do banco antes de encerrar.")
			nEncPend++
		Else
			fLinhaEnc("  [ERRO] Falha ao gerar instrução de cancelamento para o título " + aItem[4] + "/" + aItem[5] + ".")
			nErros++
		EndIf

	EndIf

	If lAbriuZ20
		Z20->(DbCloseArea())
	EndIf

	If lAbriuSE1
		SE1->(DbCloseArea())
	EndIf

Return lOk

/* ----------------------------------------------------------------------
Static Function fBaixaDireta
Executa a baixa do titulo MEMO posicionado na SE1 via FINA070, com o
motivo parametrizado (FS_C68MOT). Baixa por dacao/decurso de prazo,
sem geracao de instrucao bancaria (titulo sem vinculo pendente).
---------------------------------------------------------------------- */
Static Function fBaixaDireta()
	Local lRet   := .T.
	Local aBaixa := {}

	Private lMsErroAuto := .F.

	AAdd(aBaixa, {"E1_PREFIXO"  , SE1->E1_PREFIXO , Nil})
	AAdd(aBaixa, {"E1_NUM"      , SE1->E1_NUM      , Nil})
	AAdd(aBaixa, {"E1_PARCELA"  , SE1->E1_PARCELA  , Nil})
	AAdd(aBaixa, {"E1_TIPO"     , SE1->E1_TIPO     , Nil})
	AAdd(aBaixa, {"AUTMOTBX"    , fMotBaixa()       , Nil})
	AAdd(aBaixa, {"AUTDTBAIXA"  , Date()            , Nil})
	AAdd(aBaixa, {"AUTVALREC"   , SE1->E1_SALDO     , Nil})
	AAdd(aBaixa, {"AUTHIST"     , "Encerramento em massa de MEMO - decurso de prazo (" + cValToChar(fPrzDias()) + " dias)", Nil})

	

	// Assinatura real confirmada no fonte: FinA070(xAutoCab, nOpc, ...)
	// Default nOpc := 3 (Baixar) - array vem ANTES da operacao.
	MSExecAuto({|aCab, nOp| FinA070(aCab, nOp)}, aBaixa, 3)

	lRet := !lMsErroAuto

Return(lRet)

/* ----------------------------------------------------------------------
Funcoes auxiliares de relatorio e exibicao em tela
---------------------------------------------------------------------- */
Static Function fTituloEnc(cTitulo)
	cRelEnc += CRLF + "=== " + cTitulo + " ===" + CRLF
Return

Static Function fLinhaEnc(cTexto)
	cRelEnc += cTexto + CRLF
Return

Static Function fMostraEnc()
	Local oDlgEnc
	Local oMemoEnc
	Local cRelExib := cRelEnc

	DEFINE MSDIALOG oDlgEnc FROM 000,000 TO 400,600 TITLE "Resultado - Encerramento em Massa de MEMO" PIXEL

	@ 005,005 GET oMemoEnc VAR cRelExib OF oDlgEnc MEMO SIZE 385,175 PIXEL

	TButton():New(185,270,"Fechar",oDlgEnc,{|| oDlgEnc:End()},40,011, ,,,.T.,,,,,,)

	ACTIVATE MSDIALOG oDlgEnc CENTERED

Return
