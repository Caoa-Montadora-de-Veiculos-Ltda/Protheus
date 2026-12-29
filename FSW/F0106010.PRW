#include "TOTVS.ch"
#include "FWMVCDEF.ch"
#include "FILEIO.CH"

//------------------------------------------------------------------
/*/{Protheus.doc} F0106010
Estrategia de alcada na revisao de contratos - MIT041 ID60

Regras (MIT041):
  - CN1_CTRFIX = 1 (Por Quantidade): alcada apenas se CNB_VLUNIT alterado
  - CN1_CTRFIX = 3 (Por Valor)     : alcada apenas se CNA_VLTOT  alterado
  - Demais tipos ou campos          : nao vai para alcada

Comportamento:
  - Sem alteracao de valor (CNB_VLUNIT e CNA_VLTOT iguais a revisao anterior):
      1. CN9_APROV zerado no model (pre-commit) -> bloqueia geracao de SCR
      2. CN300GerApr nao gera SCR
      3. F010601B (pos-commit, no MODELCOMMITNTTS):
         - Restaura CN9_APROV com valor original
         - Seta CN9_SITUAC = '05' (Vigente/Verde)
         Resultado identico ao de uma revisao aprovada pelo sistema
  - Com alteracao de valor (CNB_VLUNIT ou CNA_VLTOT diferente da revisao
    anterior):
      1. CN9_APROV zerado no model (pre-commit) -> bloqueia a geracao de
         uma NOVA pendencia de SCR pelo fluxo padrao (CN300GerApr)
      2. F0106013 (pos-commit, no MODELCOMMITNTTS):
         - Copia os registros de SCR da revisao anterior para a revisao
           atual, preservando todos os campos (status, aprovador, nivel
           etc.) - ou seja, a nova revisao herda o mesmo status de
           alcada que a revisao anterior ja tinha, em vez de reabrir uma
           aprovacao do zero.

@author     Wanderley M Silva
@since      06/05/2026
@version    5.8
@type       User function
@history    04/08/2026 - Saulo Colpa - MIT031 ID207
            F010601B passou a informar a Trilha de Seguranca das gravacoes
            que efetua fora do modelo de dados, atraves de U_F0120716.
            O CN9_APROV passou a ser registrado pelo efeito liquido, para
            que a passagem temporaria por vazio nao apareca na trilha.
/*/
//------------------------------------------------------------------

// Flags estaticas: compartilhadas entre F0106010, F010601B e F0106013
Static lAtivarVigente := .F.  // .T. = aplicar status vigente pos-commit (sem alteracao de valor)
Static cAprovOrigCN9  := ""   // Valor original de CN9_APROV
Static cAprAntCN9     := ""   // CN9_APROV gravado na revisao anterior (trilha)
Static cNumCtrCN9     := ""   // Numero do contrato
Static cRevisaCN9     := ""   // Revisao atual (sendo gravada)
Static cFilialCN9     := ""   // Filial
Static lCopiarAlcada  := .F.  // .T. = copiar alcadas (SCR) da revisao anterior pos-commit
Static cRevAntAlc     := ""   // Revisao anterior, usada como origem da copia de alcada

//------------------------------------------------------------------
// U_F0106010 - Chamada pelo CN300PCMT (pre-commit, dentro da transacao)
//------------------------------------------------------------------
User Function F0106010(oModel)
	Local aArea          := FWGetArea()
	Local oCN9           := NIL
	Local oCNA           := NIL
	Local oCNB           := NIL
	Local cCtrFix        := ""
	Local cNumCtr        := ""
	Local cRevisa        := ""
	Local cRevAnt        := ""
	Local cTipRev        := ""
	Local cTpcto         := ""
	Local cNumPla        := ""
	Local cItemAtual     := ""
	Local lAlcada        := .F.
	Local lRet           := .T.
	Local nLinha         := 0
	Local nTotLinhas     := 0
	Local nVlUnitAntes   := 0
	Local nVlUnitDepois  := 0
	Local nVlTotAntes    := 0
	Local nVlTotDepois   := 0

	// Reseta flags
	lAtivarVigente	:= .F.
	cAprovOrigCN9  	:= ""
	cAprAntCN9      := ""
	cNumCtrCN9    := ""
	cRevisaCN9    := ""
	cFilialCN9    := ""
	lCopiarAlcada  	:= .F.
	cRevAntAlc     	:= ""

	If ValType(oModel) <> "O"
		FWRestArea(aArea)
		Return .T.
	EndIf

	oCN9 := oModel:GetModel("CN9MASTER")
	If ValType(oCN9) <> "O"
		FWRestArea(aArea)
		Return .T.
	EndIf

	cNumCtr := AllTrim(oCN9:GetValue("CN9_NUMERO"))
	cRevisa := AllTrim(oCN9:GetValue("CN9_REVISA"))
	cTipRev := AllTrim(oCN9:GetValue("CN9_TIPREV"))
	cTpcto  := AllTrim(oCN9:GetValue("CN9_TPCTO"))

	// Executa apenas em revisao - inclusao de novo contrato tem CN9_TIPREV vazio
	If Empty(cTipRev)
		FWRestArea(aArea)
		Return .T.
	EndIf

	// Revisao anterior
	cRevAnt := CnRevAnt(.F., cRevisa)

	// Busca CN1_CTRFIX na tabela fisica
	DbSelectArea("CN1")
	DbSetOrder(1)
	If MsSeek(xFilial("CN1") + cTpcto)
		cCtrFix       := AllTrim(CN1->CN1_CTRFIX)
		cAprovOrigCN9 := AllTrim(CN1->CN1_GRPSIT)  // Fonte correta do CN9_APROV
	EndIf

	// Somente contratos Por Quantidade (1) ou Por Valor (3)
	If cCtrFix <> "1" .And. cCtrFix <> "3"
		FWRestArea(aArea)
		Return .T.
	EndIf

	//------------------------------------------------------------------
	// CONTRATO POR QUANTIDADE (CN1_CTRFIX = 1)
	// Indice 1 CNB: CNB_FILIAL+CNB_CONTRA+CNB_REVISA+CNB_NUMERO+CNB_ITEM
	//------------------------------------------------------------------
	If cCtrFix == "1" .Or.  cCtrFix == "3"

		oCNB := oModel:GetModel("CNBDETAIL")
		If ValType(oCNB) == "O"

			nTotLinhas := oCNB:Length()

			oCNA := oModel:GetModel("CNADETAIL")
			If ValType(oCNA) == "O"
				cNumPla := AllTrim(oCNA:GetValue("CNA_NUMERO"))
			EndIf

			DbSelectArea("CNB")
			DbSetOrder(1)

			For nLinha := 1 To nTotLinhas
				oCNB:GoLine(nLinha)
				If oCNB:IsDeleted()
					Loop
				EndIf

				nVlUnitDepois := oCNB:GetValue("CNB_VLUNIT")
				cItemAtual    := AllTrim(oCNB:GetValue("CNB_ITEM"))

				If MsSeek(xFilial("CNB") + cNumCtr + cRevAnt + cNumPla + cItemAtual)
					nVlUnitAntes := CNB->CNB_VLUNIT
				Else
					nVlUnitAntes := nVlUnitDepois
				EndIf

				If Abs(nVlUnitDepois - nVlUnitAntes) > 0.0001
					lAlcada := .T.
					Exit
				EndIf
			Next nLinha

		EndIf

		//------------------------------------------------------------------
		// CONTRATO POR VALOR (CN1_CTRFIX = 3)
		// Indice 1 CNA: CNA_FILIAL+CNA_CONTRA+CNA_REVISA+CNA_NUMERO
		//------------------------------------------------------------------
		If !lAlcada

			oCNA := oModel:GetModel("CNADETAIL")
			If ValType(oCNA) == "O"

				nTotLinhas := oCNA:Length()

				DbSelectArea("CNA")
				DbSetOrder(1)

				For nLinha := 1 To nTotLinhas
					oCNA:GoLine(nLinha)
					If oCNA:IsDeleted()
						Loop
					EndIf

					nVlTotDepois := oCNA:GetValue("CNA_VLTOT")
					cItemAtual   := AllTrim(oCNA:GetValue("CNA_NUMERO"))

					If MsSeek(xFilial("CNA") + cNumCtr + cRevAnt + cItemAtual)
						nVlTotAntes := CNA->CNA_VLTOT
					Else
						nVlTotAntes := nVlTotDepois
					EndIf

					If Abs(nVlTotDepois - nVlTotAntes) > 0.0001
						lAlcada := .T.
						Exit
					EndIf
				Next nLinha

			EndIf

		EndIf
	EndIf
	//------------------------------------------------------------------
	// Aplica estrategia:
	//   Em QUALQUER revisao nova (com ou sem alteracao de valor), a
	//   revisao NAO deve cair na rotina de aprovacao (nao abre pendencia
	//   nova de SCR) - em vez disso, herda os registros de SCR
	//   (aprovadores/status) que a revisao anterior ja tinha.
	//
	//   lAlcada = .T. (CNB_VLUNIT ou CNA_VLTOT mudou):
	//      zera CN9_APROV no model -> bloqueia geracao padrao de SCR
	//      agenda F0106013 (pos-commit) para copiar a alcada anterior
	//   lAlcada = .F. (nada mudou):
	//      zera CN9_APROV no model -> bloqueia geracao padrao de SCR
	//      agenda F010601B (pos-commit) para status Vigente
	//      agenda F0106013 (pos-commit) para copiar a alcada anterior
	//------------------------------------------------------------------
	If lAlcada
		// Com alteracao: bloqueia geracao padrao de SCR e agenda a copia
		// da alcada da revisao anterior (com o mesmo status) para a atual

		lCopiarAlcada := .F.
	Else
		// Sem alteracao: zera CN9_APROV para nao cair na rotina de
		// aprovacao, mas TAMBEM copia a alcada da revisao anterior,
		// alem de marcar a revisao como Vigente (F010601B)

		// MIT031 ID207 - guarda o conteudo da revisao anterior e pede a
		// trilha para desprezar o campo nesta execucao. O efeito liquido
		// (revisao anterior x conteudo final) e registrado pelo F010601B,
		// evitando que a trilha apresente a passagem temporaria por vazio.
		cAprAntCN9 := ""
		DbSelectArea("CN9")
		DbSetOrder(1)
		If MsSeek(xFilial("CN9") + PadR(cNumCtr, TamSX3("CN9_NUMERO")[1]) + ;
			PadR(cRevAnt, TamSX3("CN9_REVISA")[1]))
			cAprAntCN9 := CN9->CN9_APROV
		EndIf

		If FindFunction("U_F0120718")
			U_F0120718("CN9_APROV")
		EndIf

		oCN9:LoadValue("CN9_APROV", "")
		lAtivarVigente := .T.
		lCopiarAlcada  := .T.
		cNumCtrCN9     := cNumCtr
		cRevisaCN9     := cRevisa
		cFilialCN9     := xFilial("CN9")
		cRevAntAlc     := cRevAnt
	EndIf

	FWRestArea(aArea)

Return lRet

//------------------------------------------------------------------
// U_F010601B - Chamada pelo MODELCOMMITNTTS (pos-gravacao, fora da transacao)
// Deve ser o ULTIMO a executar no MODELCOMMITNTTS.
// Aplica o estado final identico a uma revisao aprovada pelo sistema:
//   CN9_SITUAC = '05' (Vigente/Verde)
//   CN9_APROV  = valor original (mesmo estado dos contratos aprovados)
// Feito em um unico RecLock para evitar que processos intermediarios
// releiam o banco e disparem SCR de alcada.
//
// MIT031 ID207: as gravacoes feitas aqui nao passam pelo modelo de dados e
// por isso nao sao percebidas pela Trilha de Seguranca. O conteudo gravado
// antes e depois do RecLock e informado a trilha atraves de U_F0120716.
// O modelo de dados NAO deve ser alterado apos a gravacao - caso contrario a
// ocorrencia de saida do conteudo deixa de ser gerada pela trilha.
//------------------------------------------------------------------
User Function F010601B()
	Local aArea    := FWGetArea()
	Local aOcorr   := {}
	Local cSitAnt  := ""
	Local cAprNovo := ""

	If !lAtivarVigente
		FWRestArea(aArea)
		Return
	EndIf

	DbSelectArea("CN9")
	DbSetOrder(1) // CN9_FILIAL + CN9_NUMERO + CN9_REVISA

	// 1. Seta revisao atual como Vigente (Verde = '05') + restaura CN9_APROV
	If MsSeek(cFilialCN9 + cNumCtrCN9 + cRevisaCN9)

		// Conteudo gravado antes da restauracao, para registro na trilha
		cSitAnt  := CN9->CN9_SITUAC
		cAprNovo := PadR(cAprovOrigCN9, Len(CN9->CN9_APROV))

		If RecLock("CN9", .F.)
			CN9->CN9_SITUAC := "05"
			CN9->CN9_APROV  := cAprNovo
			MsUnlock()
		EndIf

		// A situacao e registrada como gravada. Ja o grupo de aprovacao e
		// registrado pelo efeito liquido - conteudo da revisao anterior
		// contra o conteudo final - para que a passagem temporaria por
		// vazio nao apareca na trilha. Sendo iguais, nada e registrado.
		AAdd(aOcorr, {"CN9_SITUAC", cSitAnt   , "05"     })
		AAdd(aOcorr, {"CN9_APROV" , cAprAntCN9, cAprNovo })

	EndIf

	// 2. Seta registros anteriores Vigentes ('05') do mesmo contrato
	//    como Revisado (Branca = '10')
	//    O registro anterior pode ter CN9_REVISA vazio (contrato original)
	//    ou preenchido (revisao anterior) - por isso usamos indice por SITUAC
	DbSetOrder(7) // CN9_FILIAL + CN9_NUMERO + CN9_SITUAC
	If MsSeek(cFilialCN9 + cNumCtrCN9 + "05")
		While !CN9->(EoF())                                    .And. ;
				AllTrim(CN9->CN9_FILIAL) == AllTrim(cFilialCN9)  .And. ;
				AllTrim(CN9->CN9_NUMERO) == AllTrim(cNumCtrCN9)  .And. ;
				AllTrim(CN9->CN9_SITUAC) == "05"
			If AllTrim(CN9->CN9_REVISA) <> AllTrim(cRevisaCN9)
				If RecLock("CN9", .F.)
					CN9->CN9_SITUAC := "10"
					MsUnlock()
				EndIf
			EndIf
			CN9->(DbSkip())
		EndDo
	EndIf

	// 3. Informa a Trilha de Seguranca das gravacoes feitas fora do modelo
	If Len(aOcorr) > 0 .And. FindFunction("U_F0120716")
		U_F0120716(cNumCtrCN9, cRevisaCN9, aOcorr)
	EndIf

	// Reseta flags
	lAtivarVigente := .F.
	cAprovOrigCN9  := ""
	//cNumCtrCN9     := ""
	//cRevisaCN9     := ""
	//cFilialCN9     := ""

	FWRestArea(aArea)

Return

//------------------------------------------------------------------
// U_F0106013 - Chamada pelo MODELCOMMITNTTS (pos-gravacao, fora da
// transacao), assim como F010601B. Roda para os DOIS cenarios (com ou
// sem alteracao de valor) - a revisao nova nunca abre pendencia nova
// de aprovacao, sempre herda o status que a revisao anterior tinha.
//
// Copia para a revisao atual os registros de SCR (Documentos com
// Alcada) gravados na revisao anterior, preservando TODOS os campos
// originais (inclusive CR_STATUS, CR_APROV, CR_LIBAPRO, CR_DATALIB,
// CR_NIVEL, etc.) - ou seja, a nova revisao "herda" o mesmo status de
// alcada que a revisao anterior ja tinha, em vez de reabrir uma
// aprovacao do zero.
//
// CR_NUM = CN9_NUMERO + CN9_REVISA, concatenados no tamanho real do
// dicionario de dados (via TamSX3), sem padding arbitrario.
// Exemplo confirmado: Contrato 000188000001 (revisao anterior, sem
// sufixo) + nova revisao 001 -> CR_NUM da nova revisao = "000188000001001"
//
// *** ATENCAO - CR_TIPO abaixo assume "RV" (Revisao). Se no ambiente
// real a geracao padrao usar outro codigo para revisao de contrato,
//------------------------------------------------------------------
User Function F0106013()
	Local aArea      := FWGetArea()
	Local aAreaSCR   := {}
	Local aCampos    := {}
	Local aRegistros := {}
	Local nX         := 0
	Local nY         := 0
	Local nCampos    := 0
	Local nTamNum    := 0
	Local nTamRev    := 0
	Local cNumAnt    := ""
	Local cNumNovo   := ""
	Local cTipRev    := If(Empty(cRevAntAlc),"CT","RV")

	If !lCopiarAlcada
		FWRestArea(aArea)
		Return
	EndIf

	// Tamanho real dos campos, direto do dicionario de dados (SX3) -
	// evita depender de um numero "chutado" de posicoes
	nTamNum := TamSX3("CN9_NUMERO")[1]
	nTamRev := TamSX3("CN9_REVISA")[1]

	cNumAnt  := PadR(cNumCtrCN9, nTamNum) + PadR(cRevAntAlc, nTamRev)
	cNumNovo := PadR(cNumCtrCN9, nTamNum) + PadR(cRevisaCN9, nTamRev)

	DbSelectArea("SCR")
	aAreaSCR := SCR->(GetArea())

	nCampos := FCount()
	aCampos := Array(nCampos)
	For nX := 1 To nCampos
		aCampos[nX] := FieldName(nX)
	Next nX

	DbSetOrder(1) // CR_FILIAL+CR_TIPO+CR_NUM+CR_NIVEL

	// 1a passada: le para a memoria todos os registros de alcada
	// (um por nivel/aprovador) da revisao anterior
	If MsSeek(cFilialCN9 + cTipRev + cNumAnt)
		While !SCR->(EoF())                                    .And. ;
				AllTrim(SCR->CR_FILIAL) == AllTrim(cFilialCN9) .And. ;
				AllTrim(SCR->CR_TIPO)   == cTipRev              .And. ;
				AllTrim(SCR->CR_NUM)    == AllTrim(cNumAnt)

			aAdd(aRegistros, Array(nCampos))
			nY := Len(aRegistros)
			For nX := 1 To nCampos
				aRegistros[nY][nX] := SCR->(FieldGet(nX))
			Next nX

			SCR->(DbSkip())
		EndDo
	EndIf

	// 2a passada: grava um novo SCR para a revisao atual a partir de
	// cada registro lido, preservando todos os campos (inclusive o
	// status de aprovacao) - so troca a chave CR_NUM
	For nY := 1 To Len(aRegistros)
		If RecLock("SCR", .T.)
			For nX := 1 To nCampos
				If aCampos[nX] == "CR_NUM"
					SCR->CR_NUM := cNumNovo
				ElseIf aCampos[nX] == "CR_TIPO"
					SCR->CR_TIPO := "RV"
				Else
					FieldPut(FieldPos(aCampos[nX]), aRegistros[nY][nX])
				EndIf
			Next nX
			MsUnlock()
		EndIf
	Next nY

	SCR->(RestArea(aAreaSCR))

	// Reseta flags
	lCopiarAlcada := .F.
	cRevAntAlc    := ""

	FWRestArea(aArea)

Return
