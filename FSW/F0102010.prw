#Include 'Protheus.ch'
#Include "Totvs.Ch"
#include 'parmtype.ch'
#include "TBICONN.CH"
#include 'TOPCONN.CH'
#include "tryexception.ch"

//-----------------------------------------------------------------------------
/*/{Protheus.doc} F0102010
Realiza a aglutinação de títulos a pagar de borderôs selecionados.
Recebe a Filial via parâmetro para garantir a integridade.
@type User Function
@author Rodrigo Salomão / Wanderley M Silva
@since 08/10/2025
@version 2.1 (Correção Chamado 000368)
@history 08/10/2025; Rodrigo Salomão; Criação
@history 08/10/2025; Wanderley M Silva; Implementado MsExecAuto.
@history 18/11/2025; Wanderley M Silva; Refatoração do loop de aglutinação para suportar múltiplos grupos.
@param _Marcado, Array, Vetor de arrays {{cNumBor, cFilial}, .}
/*/
//-----------------------------------------------------------------------------
User Function F0102010(_Marcado)
	//--- Declaração de Variáveis Locais ---
	Local aAreaSA2  As Array
	Local aAreaSE2  As Array   
	Local aAreaSEA  As Array
	Local aAreaSED	As Array
	Local nI        As Number
	Local nAtual	As Numeric
	Local aTits     As Array
	Local aE2Forn   As Array
	Local cQrySEA   As Character
	Local cAliasQry As Character
	Local lOk       As Logical

	//--- Variáveis de Controle ---
	Local cRaizAtual As Character
	Local cModAtual  As Character
	Local cRaizProx  As Character
	Local cModProx   As Character
	Local lQuebra    As Logical
	Local cFilBord   As Character
	Local cFilOrigGrp As Character

	//--- Variáveis da Aglutinação ---
	Local dDataDe   As Date
	Local dDataAte  As Date
	Local dDtPagt	As Date
	Local cNaturez  As Character
	Local cFatura	As Character
	Local cCond     As Character
	Local cTipo     As Character
	Local cModelos  As Character
	Local lRemessa  As Logical
	Local lAglutina As Logical
	Local nTotal	As Numeric

	//Exatamente o tamanho dos campos
	Local nTamPref	As Numeric
	Local nTamTit	As Numeric
	Local nTamParc	As Numeric
	Local nTamForn	As Numeric
	Local nTamLoja	As Numeric
	Local nTamTipo	As Numeric
	Local nTamFil 	As Numeric
	Local nRecnoAtual As Numeric
	Local aBordJob  As Array // Lista para o Job de CNAB

	//--- Variáveis Privadas (Escopo Global da Rotina) ---
	Private cNumBor     As Character
	Private nRadio      As Numeric
	Private __cFilBor   As Character

	// Variáveis auxiliares do Header do Borderô
	Private cPort590    As Character
	Private cAgen590    As Character
	Private cConta590   As Character
	Private cModPgto    As Character
	Private cTipoPag    As Character
	Private dDataBor    As Date
	Private dXDtpAg     As Date
	Private cAprovad    As Character
	Private cAprovac    As Character
	Private cDtAprov    As Character

	//--- Inicialização de Variáveis ---
	aAreaSA2  := SA2->(GetArea())
	aAreaSE2  := SE2->(GetArea())
	aAreaSEA  := SEA->(GetArea())
	aAreaSED  := SED->(GetArea())

	nTamPref  := TamSx3("E2_PREFIXO")[1]
	nTamTit	  := TamSx3("E2_NUM")[1]
	nTamParc  := TamSx3("E2_PARCELA")[1]
	nTamForn  := TamSx3("E2_FORNECE")[1]
	nTamLoja  := TamSx3("E2_LOJA")[1]
	nTamTipo  := TamSx3("E2_TIPO")[1]
	nTamFil   := TamSx3("E2_FILIAL")[1]

	nRadio    := 2 // Pagar
	cAliasQry := GetNextAlias()
	lOk       := .T.

	cTipo     := SuperGetMv("COA_AGLTIP",.T.,"AGC")
	cCond     := SuperGetMv("COA_AGLCPG",.T.,"00 ")
	cModelos  := SuperGetMv("COA_AGLMOD",.T.,"01,05,41,45")
	lRemessa  := SuperGetMv("COA_AGLREM",.T.,.T.)
	lAglutina := SuperGetMv("COA_AGLUTI",.T.,.T.)

	cFatura   := Soma1(GetMv("MV_NUMFATP"), nTamTit)
	__cFilBor := ""
	aBordJob  := {}     

	Default _Marcado := {}
	nTotal := Len(_Marcado)

	// ----------------------------------------------------------------------
	// Loop Principal: Processa um Borderô por vez
	// ----------------------------------------------------------------------
	For nI := 1 To Len(_Marcado)

		// Recupera Número e Filial do array passado pelo CAFINA01
		cNumBor   := _Marcado[nI][1]
		cFilBord  := _Marcado[nI][2]
		nAtual	  := 0

		If lAglutina

			If Select(cAliasQry) > 0
				(cAliasQry)->(DbCloseArea())
			Endif

			// Query principal
			// IMPORTANTE: O Join com SE2 valida FORNECE e LOJA para evitar mistura de títulos
			cQrySEA := " SELECT * FROM ( "
			cQrySEA += "   SELECT EA_NUMBOR, EA_NUM, EA_PREFIXO, EA_PARCELA, EA_TIPO, EA_FORNECE, EA_LOJA, EA_APROVAC, EA_XDTPAG, EA_MODELO, "
			cQrySEA += "      EA_FILIAL, EA_FILORIG, EA_PORTADO, EA_AGEDEP, EA_NUMCON, EA_TIPOPAG, EA_DATABOR, EA_APROVAD, EA_DTAPROV, "
			cQrySEA += "      A2_CGC, E2_ORIGEM, E2_NATUREZ, SE2.R_E_C_N_O_ AS E2_RECNO, "
			cQrySEA += "      COUNT(*) OVER (PARTITION BY SUBSTR(A2_CGC, 1, 8), EA_MODELO) as QTD_GRP "
			cQrySEA += "   FROM "+RetSQLName("SEA")+" SEA "
			cQrySEA += "   INNER JOIN "+RetSQLName("SA2")+" SA2 "
			cQrySEA += "  	ON A2_FILIAL = '"+xFilial('SA2')+"' AND A2_COD = EA_FORNECE AND A2_LOJA = EA_LOJA AND SA2.D_E_L_E_T_ = ' ' "
			cQrySEA += "   INNER JOIN "+RetSqlName("SE2")+" SE2 "
			cQrySEA += "  	ON E2_FILORIG = EA_FILORIG AND E2_PREFIXO = EA_PREFIXO AND E2_NUM = EA_NUM AND E2_PARCELA = EA_PARCELA AND E2_TIPO = EA_TIPO "
			cQrySEA += "       AND E2_FORNECE = EA_FORNECE AND E2_LOJA = EA_LOJA "
			cQrySEA += "       AND SE2.D_E_L_E_T_ = ' ' "
			cQrySEA += "   WHERE EA_NUMBOR = '"+cNumBor+"' "
			cQrySEA += "     AND EA_FILIAL = '"+cFilBord+"' "
			cQrySEA += "     AND EA_APROVAC IN ('D','M') "
			cQrySEA += "     AND EA_MODELO IN " + FormatIN(cModelos, ",")
			cQrySEA += "     AND SEA.D_E_L_E_T_ = ' ' "
			cQrySEA += " ) A "
			cQrySEA += " WHERE A.QTD_GRP > 1 " // Só traz quem tem par para aglutinar
			cQrySEA += " ORDER BY SUBSTR(A.A2_CGC, 1, 8), A.EA_MODELO " // Ordenação obrigatória para a quebra

			cQrySEA := ChangeQuery(cQrySEA)
			cAliasQry := MPSysOpenQuery(cQrySEA)

			(cAliasQry)->( DbGoTop() )

			If (cAliasQry)->( !EoF() )

				// Se encontrou aglutinação, usa a filial retornada do banco
				__cFilBor := (cAliasQry)->EA_FILIAL

				// --- CARREGA DADOS DO PRIMEIRO GRUPO ---
				cPort590  := (cAliasQry)->EA_PORTADO
				cAgen590  := (cAliasQry)->EA_AGEDEP
				cConta590 := (cAliasQry)->EA_NUMCON
				cModPgto  := (cAliasQry)->EA_MODELO
				cTipoPag  := (cAliasQry)->EA_TIPOPAG
				dDataBor  := STOD((cAliasQry)->EA_DATABOR)
				dXDtpAg   := STOD((cAliasQry)->EA_XDTPAG )
				cAprovad  := (cAliasQry)->EA_APROVAD
				cAprovac  := (cAliasQry)->EA_APROVAC
				cDtAprov  := (cAliasQry)->EA_DTAPROV

				aTits     := {}
				aE2Forn   := {}
				dDataDe   := CToD("")
				dDataAte  := CToD("")

				// Inicializa variáveis de controle com o PRIMEIRO registro
				cRaizAtual  := Substr((cAliasQry)->A2_CGC,1,8)
				cModAtual   := (cAliasQry)->EA_MODELO
				cNaturez    := (cAliasQry)->E2_NATUREZ
				dDtPagt     := STOD((cAliasQry)->EA_XDTPAG)
				cFilOrigGrp := (cAliasQry)->EA_FILORIG // Guarda a filial de origem deste grupo

				Begin Transaction

					While (cAliasQry)->(!EOF())

						nAtual++
						MsProcTxt("Processando borderô " + cNumBor + ": Item " + cValToChar(nAtual) + "...")

						// Adiciona o título atual ao grupo
						SE2->(DbGoto((cAliasQry)->E2_RECNO))

						If (SE2->E2_EMISSAO < dDataDe) .OR. Empty(dDataDe)
							dDataDe := (SE2->E2_EMISSAO) - 1
						Endif
						If (SE2->E2_EMISSAO > dDataAte) .OR. Empty(dDataAte)
							dDataAte := (SE2->E2_EMISSAO) + 1
						Endif

						AADD(aTits,{ PADR((cAliasQry)->EA_PREFIXO,nTamPref),;
							PADR((cAliasQry)->EA_NUM,nTamTit),;
							PADR((cAliasQry)->EA_PARCELA,nTamParc),;
							PADR((cAliasQry)->EA_TIPO,nTamTipo),;
							.T.,;
							PADR((cAliasQry)->EA_FORNECE,nTamForn),;
							PADR((cAliasQry)->EA_LOJA,nTamLoja),;
							PADR((cAliasQry)->EA_FILIAL,nTamFil) })

						nRecnoAtual := (cAliasQry)->E2_RECNO
						If AScan(aE2Forn, {|x| x[1] == nRecnoAtual}) == 0
							AADD(aE2Forn,{nRecnoAtual,(cAliasQry)->EA_FORNECE,(cAliasQry)->EA_LOJA,(cAliasQry)->E2_ORIGEM})
						EndIf

						// Lê o próximo registro para decidir se quebra ou continua
						(cAliasQry)->(DbSkip())

						lQuebra := .F.
						If (cAliasQry)->(EOF())
							lQuebra := .T. // Acabou o arquivo, tem que processar o último grupo
						Else
							// Lê as chaves do próximo registro
							cRaizProx := Substr((cAliasQry)->A2_CGC,1,8)
							cModProx  := (cAliasQry)->EA_MODELO

							// Se mudou a Raiz OU mudou o Modelo, QUEBRA!
							If (cRaizProx != cRaizAtual) .OR. (cModProx != cModAtual)
								lQuebra := .T.
							EndIf
						EndIf

						If lQuebra
							// --- PROCESSA A AGLUTINAÇÃO DO GRUPO ATUAL ---

							sAglutina(cAliasQry, cRaizAtual, cNaturez, dDtPagt, cTipo, cCond, nTamPref, nTamTit, nTamTipo, ;
								@lOk, .T., @dDataDe, @dDataAte, @aTits, @aE2Forn, @cFatura, cFilOrigGrp )

							If lOk
								PutMv("MV_NUMFATP", cFatura, .F., .T.)
							EndIf

							// Reseta acumuladores para o próximo grupo
							aTits     := {}
							aE2Forn   := {}
							dDataDe   := CToD("")
							dDataAte  := CToD("")

							// Se não for EOF, atualiza as chaves de controle para o NOVO grupo que vai começar
							If !(cAliasQry)->(EOF())
								// --- CORREÇÃO: RECARREGA TODAS AS VARIÁVEIS DE CONTROLE E CABEÇALHO ---
								cRaizAtual := cRaizProx
								cModAtual  := cModProx

								// Variáveis de dados do título/borderô do NOVO grupo
								cNaturez    := (cAliasQry)->E2_NATUREZ
								dDtPagt     := STOD((cAliasQry)->EA_XDTPAG)
								cFilOrigGrp := (cAliasQry)->EA_FILORIG

								// Variáveis PRIVATE de controle do Borderô (essenciais para sIncFatBord)
								cPort590  := (cAliasQry)->EA_PORTADO
								cAgen590  := (cAliasQry)->EA_AGEDEP
								cConta590 := (cAliasQry)->EA_NUMCON
								cModPgto  := (cAliasQry)->EA_MODELO
								cTipoPag  := (cAliasQry)->EA_TIPOPAG
								dDataBor  := STOD((cAliasQry)->EA_DATABOR)
								dXDtpAg   := STOD((cAliasQry)->EA_XDTPAG )
								cAprovad  := (cAliasQry)->EA_APROVAD
								cAprovac  := (cAliasQry)->EA_APROVAC
								cDtAprov  := (cAliasQry)->EA_DTAPROV
							EndIf
						EndIf
					EndDo

				End Transaction

				SEA->(DbCommitAll())
				SE2->(DbCommitAll())

			Else
				// Sem aglutinação, apenas CNAB
				__cFilBor := cFilBord
			EndIf

			(cAliasQry)->(DbCloseArea())

		EndIf
		// Geração do CNAB
		IF lRemessa .AND. !Empty(__cFilBor)
			AAdd(aBordJob, { cNumBor, __cFilBor })
			//U_CAOCNABP(cNumBor, __cFilBor)
		EndIf

	Next nI

	If Len(aBordJob) > 0
        // Dispara o processo em background para tratar múltiplas filiais com segurança
        //StartJob("U_JCNAB", GetEnvServer(), .F., aBordJob, cEmpAnt, cFilAnt)
		U_CnabGeral(aBordJob)

	    //FWAlertSuccess("A aglutinação foi concluída." + CRLF + ;
        //               "A geração dos arquivos CNAB foi enviada para processamento em segundo plano (JOB).", "Processo Concluído")
    EndIf

	SA2->(RestArea(aAreaSA2))
	SE2->(RestArea(aAreaSE2))
	SEA->(RestArea(aAreaSEA))
	SED->(RestArea(aAreaSED))

Return

//-----------------------------------------------------------------------------
/*/{Protheus.doc} sAglutina
[FUNÇÃO INTERNA] Executa a lógica de aglutinação de um grupo de títulos.
Esta função é chamada quando ocorre a quebra de CNPJ ou Modelo na query
principal.
@type Static Function
@author Wanderley M Silva
@since 28/10/2025
@param cAliasQry, Character, Alias da query de títulos
@param cRaizCNPJ, Character, Raiz do CNPJ do grupo atual
@param cNaturez, Character, Natureza para o novo título
@param dDtPagt, Date, Data de pagamento do borderô
@param cTipo, Character, Tipo de título para aglutinação (MV_COA_AGLTIP)
@param cCond, Character, Condição de pagto (COA_AGLCPG)
@param nTamPref, Numeric, Tamanho do campo Prefixo
@param nTamTit, Numeric, Tamanho do campo Número
@param nTamTipo, Numeric, Tamanho do campo Tipo
@param lOk, Logical, Passado por referência. Indica se a operação foi bem-sucedida.
@param lTitulo, Logical, Passado por referência. Flag de controle.
@param dDataDe, Date, Passado por referência. Data de emissão inicial.
@param dDataAte, Date, Passado por referência. Data de emissão final.
@param aTits, Array, Passado por referência. Array de títulos a aglutinar.
@param aE2Forn, Array, Passado por referência. Array de fornecedores originais.
/*/
//-----------------------------------------------------------------------------
Static Function sAglutina(cAliasQry, cRaizCNPJ, cNaturez, dDtPagt, cTipo, cCond, nTamPref, nTamTit, nTamTipo, ;
		lOk, lTitulo, dDataDe, dDataAte, aTits, aE2Forn, cFatura, cParamFilOrig)

	Local aMatrix   As Array
	Local nK        As Number
	Local aFatPag   As Array
	Local nRecno    As Number
	Local cFilOrig  As Character
	Local cXTPSAP   As Character

	aMatrix   := {}
	nK        := 0
	aFatPag   := {}
	nRecno    := 0
	cXTPSAP   := Alltrim(SuperGetMv("COA_AGLTPC",.T.,"AGC"))


	aMatrix := _AchaMatriz(cRaizCNPJ)
	lOk 	:= .T.
	lTitulo	:= .F.

	If Empty(aMatrix)
		aMatrix := _AchaFilial(aTits)
		If Empty(aMatrix)
			lOk := .F.
			FWAlertWarning("Não foi possível determinar uma loja de destino para a aglutinação. O grupo não será processado.","F010200")
		Endif
	Endif

	If lOk
		// --- Remove títulos do Borderô original ---
		For nK := 1 To Len(aE2Forn)
			If !sCanTitBor( aE2Forn[nK, 1] )
				FWAlertWarning("Falha ao remover título (Recno SE2: " + LTrim(Str(aE2Forn[nK, 1])) + ") do borderô " + cNumBor + ". Aglutinação deste grupo abortada.", "sAglutina")
				lOk := .F.
				DisarmTransaction()
				Exit
			EndIf
		Next nK

		If lOk
			// --- Cria a nova fatura ---
			cFilOrig := cParamFilOrig
			nRecno := sFatAglut(aMatrix, aE2Forn, cNaturez, cTipo, cFatura, dDtPagt, cFilOrig)

			If nRecno > 0
				// --- Inclusão do novo título no Borderô ---
				SE2->(DbGoto(nRecno))
				RecLock("SE2",.F.)
				SE2->E2_XTPSAP  := cXTPSAP
				SE2->E2_HIST    := "Fatura AP auto: ["+Alltrim(SE2->E2_NUM)+"] Proposta pgto: ["+cNumBor+"] Forn: ["+Alltrim(SE2->E2_FORNECE)+" "+ALLTRIM(SE2->E2_LOJA)+"]"
				SE2->(MsUnLock())

				If !sIncFatBord(nRecno)
					lOk := .F.
					FWAlertWarning("Não foi possível incluir o novo título aglutinado no borderô " + cNumBor + ".","F010200")
					DisarmTransaction()
				Else
					//FWAlertInfo("Fatura: "+SE2->E2_NUM + " Aglutinada e em bordero!","F010200")
					cFatura := Soma1(cFatura, nTamTit)
				Endif
			Else
				lOk := .F.
				FWAlertWarning("A rotina de aglutinação customizada não conseguiu criar o novo título.","F010200")
				DisarmTransaction()
			Endif
		EndIf
	EndIf

	dDataDe   := CToD("")
	dDataAte  := CToD("")
	aTits     := {}
	aE2Forn   := {}
	lOk       := .T.
Return

//-----------------------------------------------------------------------------
/*/{Protheus.doc} sFatAglut
[FUNÇÃO INTERNA] Cria uma fatura aglutinada ("NOTFAT") e dá baixa nos
títulos originais e seus respectivos abatimentos.
Substitui a chamada complexa à FINA290.
@type Static Function
@author Wanderley M Silva
@since 28/10/2025
@param aMatrix, Array, Dados do fornecedor/loja de destino {cCod, cLoja}
@param aE2Forn, Array, Array de recnos dos títulos originais {{nRecno, cForn, cLoja, cOrigem}, ...}
@param cNaturez, Character, Natureza para o novo título
@param cTipo, Character, Tipo do novo título (ex: "AGC")
@param cFatura, Character, Número da nova fatura
@param dDtPagt, Date, Data de Vencimento/Pagamento para o novo título
@return nRecnoRet, Numeric, O Recno() do novo título "NOTFAT" criado, ou 0 se falhar.
/*/
//-----------------------------------------------------------------------------
Static Function sFatAglut(aMatrix, aE2Forn, cNaturez, cTipo, cFatura, dDtPagt, cFilOrig)

	Local nK 				As Number
	Local nRecnoTit			As Number
	Local nValorTotal 		As Numeric
	Local nTotalAbat		As Numeric
	Local nAbatTitulo		As Numeric
	Local nRecnoRet			As Numeric
	Local cForneceDest		As Character
	Local cLojaDest			As Character
	Local cPrefixoFat		As Character
	Local cAliasSA2			As Character
	Local aAreaSA2      	As Array
	Local cXREFERE          As Character
	Local cXREFER2			As Character

	Local nBIRF_Tot 		As Numeric
	Local nBPIS_Tot 		As Numeric
	Local nPIS_Tot     		As Numeric
	Local nCOF_Tot     		As Numeric
	Local nCSL_Tot     		As Numeric
	Local nIRF_Tot          As Numeric
	Local cPretIRF    		As Character
	Local cPretPIS     		As Character
	Local cPretCOF     		As Character
	Local cPretCSL     		As Character
	Local _cFilOri          As Character
	Local cXBCOPAG          As Character
	Local cXAGEPAG          As Character
	Local cXCTAPAG          As Character
	nValorTotal 	:= 0
	nTotalAbat		:= 0
	nRecnoRet		:= 0
	cPrefixoFat		:= "FAT"
	cForneceDest	:= aMatrix[1]
	cLojaDest		:= aMatrix[2]
	aAreaSA2    	:= SA2->(GetArea())
	cAliasSA2		:= SA2->(Alias())

	nBIRF_Tot 	:= 0
	nBPIS_Tot 	:= 0
	nPIS_Tot    := 0
	nCOF_Tot    := 0
	nCSL_Tot    := 0
	nIRF_Tot    := 0
	cPretIRF    := " "
	cPretPIS    := " "
	cPretCOF    := " "
	cPretCSL    := " "
	cXREFERE    := ""
	cXREFER2    := ""
	cFORBCO 	:= "" 
	cFORAGE 	:= "" 
	cFAGEDV 	:= "" 
	cFORCTA 	:= ""
	cFCTADV 	:= ""
	

	(cAliasSA2)->(DbSetOrder(1))
	If !(cAliasSA2)->(DbSeek(xFilial("SA2") + cForneceDest + cLojaDest))
		FWAlertWarning("Fornecedor de destino ("+cForneceDest+"/"+cLojaDest+") não encontrado no SA2.","sFatAglut")
		RestArea(aAreaSA2)
		Return 0
	EndIf

	_cFilOri := ""
	For nK := 1 To Len(aE2Forn)
		nRecnoTit := aE2Forn[nK, 1]
		SE2->(DbGoto(nRecnoTit))

		cFORBCO := iif(Empty(cFORBCO),SE2->E2_FORBCO,cFORBCO)   
		cFORAGE := iif(Empty(cFORAGE),SE2->E2_FORAGE,cFORAGE)   
		cFAGEDV := iif(Empty(cFAGEDV),SE2->E2_FAGEDV,cFAGEDV)   
		cFORCTA := iif(Empty(cFORCTA),SE2->E2_FORCTA,cFORCTA)   
		cFCTADV := iif(Empty(cFCTADV),SE2->E2_FCTADV,cFCTADV)   

		cXREFERE :=  IIF(Empty(cXREFERE),SE2->E2_XREFERE,cXREFERE)
		cXREFER2 :=  IIF(Empty(cXREFER2),SE2->E2_XREFER2,cXREFER2)

		cXBCOPAG := iif(Empty(cXBCOPAG),SE2->E2_XBCOPAG,cXBCOPAG)
		cXAGEPAG := iif(Empty(cXAGEPAG),SE2->E2_XAGEPAG,cXAGEPAG)
		cXCTAPAG := iif(Empty(cXCTAPAG),SE2->E2_XCTAPAG,cXCTAPAG)

		nValorTotal += (SE2->E2_SALDO + SE2->E2_SDACRES - SE2->E2_SDDECRE)

		nBIRF_Tot += SE2->E2_BASEIRF
		nBPIS_Tot += SE2->E2_BASEPIS

		nIRF_Tot += SE2->E2_IRRF
		nPIS_Tot += SE2->E2_PIS
		nCOF_Tot += SE2->E2_COFINS
		nCSL_Tot += SE2->E2_CSLL
		If Empty(_cFilOri)
			_cFilOri := SE2->E2_FILORIG
		EndIf

		If SE2->E2_PRETIRF == "1"
			cPretIRF := "1"
		EndIf
		If SE2->E2_PRETPIS == "1"
			cPretPIS := "1"
		EndIf
		If SE2->E2_PRETCOF == "1"
			cPretCOF := "1"
		EndIf
		If SE2->E2_PRETCSL == "1"
			cPretCSL := "1"
		EndIf


		// Validação de Fornecedor e Loja no SomaAbat
		nAbatTitulo := SomaAbat(SE2->E2_PREFIXO, SE2->E2_NUM, SE2->E2_PARCELA, "P", SE2->E2_MOEDA, , SE2->E2_FORNECE, SE2->E2_LOJA, , ,SE2->E2_TIPO)
		nTotalAbat  += nAbatTitulo

		If nAbatTitulo > 0
			// Validação de Fornecedor e Loja no sBxAbat
			sBxAbat(SE2->E2_PREFIXO, SE2->E2_NUM, SE2->E2_PARCELA, SE2->E2_FORNECE, SE2->E2_LOJA, ;
				cFatura, cPrefixoFat, cTipo, aMatrix)
		EndIf
	Next nK

	nValorTotal := nValorTotal - nTotalAbat

	If nValorTotal <= 0
		FWAlertWarning("Valor líquido da fatura é zero ou negativo após abatimentos.","sFatAglut")
		RestArea(aAreaSA2)
		Return 0
	EndIf

	// Baixa dos Títulos Originais
	For nK := 1 To Len(aE2Forn)
		nRecnoTit := aE2Forn[nK, 1]
		SE2->(DbGoto(nRecnoTit))

		nAbatTitulo := SomaAbat(SE2->E2_PREFIXO, SE2->E2_NUM, SE2->E2_PARCELA, "P", SE2->E2_MOEDA, , SE2->E2_FORNECE, SE2->E2_LOJA, , ,SE2->E2_TIPO)

		RecLock("SE2", .F.)
		SE2->E2_BAIXA   := dDatabase
		SE2->E2_VALLIQ	:= (SE2->E2_SALDO + SE2->E2_SDACRES - SE2->E2_SDDECRE) - nAbatTitulo
		SE2->E2_SALDO	:= 0
		SE2->E2_MOVIMEN := dDatabase
		SE2->E2_FATURA  := cFatura
		SE2->E2_FATPREF := cPrefixoFat
		SE2->E2_TIPOFAT := cTipo
		SE2->E2_DTFATUR := dDatabase
		SE2->E2_FLAGFAT := "S"
		SE2->E2_SDACRES := 0
		SE2->E2_SDDECRE := 0
		SE2->E2_FATFOR  := cForneceDest
		SE2->E2_FATLOJ  := cLojaDest
		SE2->(MsUnlock())
	Next nK

	// Cria o Novo Título
	RecLock("SE2", .T.)
	SE2->E2_FILIAL 	:= __cFilBor
	SE2->E2_PREFIXO	:= cPrefixoFat
	SE2->E2_NUM		:= cFatura
	SE2->E2_PARCELA	:= "1"
	SE2->E2_TIPO	:= cTipo
	SE2->E2_FORNECE := cForneceDest
	SE2->E2_LOJA	:= cLojaDest
	SE2->E2_NATUREZ	:= cNaturez
	SE2->E2_EMISSAO	:= dDatabase
	SE2->E2_EMIS1	:= dDatabase
	SE2->E2_VENCTO 	:= dDtPagt
	SE2->E2_VENCREA	:= dDtPagt
	SE2->E2_XAGECAO := dDtPagt
	SE2->E2_VALOR	:= nValorTotal
	SE2->E2_SALDO	:= nValorTotal
	SE2->E2_MOEDA	:= 1
	SE2->E2_VLCRUZ	:= nValorTotal
	SE2->E2_FATURA 	:= "NOTFAT"
	SE2->E2_NOMFOR 	:= (cAliasSA2)->A2_NREDUZ
	SE2->E2_FILORIG := IIF(!Empty(_cFilOri),_cFilOri,cFilOrig)
	SE2->E2_ORIGEM  := "U_F0102010"

	SE2->E2_BASEIRF := nBIRF_Tot
	SE2->E2_BASEPIS := nBPIS_Tot
	SE2->E2_BASECOF := nBPIS_Tot
	SE2->E2_BASECSL := nBPIS_Tot

	SE2->E2_IRRF    := nIRF_Tot
	SE2->E2_PIS     := nPIS_Tot
	SE2->E2_COFINS  := nCOF_Tot
	SE2->E2_CSLL    := nCSL_Tot

	SE2->E2_PRETIRF := cPretIRF
	SE2->E2_PRETPIS := cPretPIS
	SE2->E2_PRETCOF := cPretCOF
	SE2->E2_PRETCSL := cPretCSL

	SE2->E2_XREFERE := cXREFERE
	SE2->E2_XREFER2 := cXREFER2

	SE2->E2_FORBCO  := cFORBCO
	SE2->E2_FORAGE  := cFORAGE
	SE2->E2_FAGEDV  := cFAGEDV
	SE2->E2_FORCTA  := cFORCTA
	SE2->E2_FCTADV  := cFCTADV

	SE2->E2_XBCOPAG := cXBCOPAG
	SE2->E2_XAGEPAG := cXAGEPAG
	SE2->E2_XCTAPAG := cXCTAPAG

	nRecnoRet := SE2->(Recno())
	SE2->(MsUnlock())

	RestArea(aAreaSA2)

Return nRecnoRet

//-----------------------------------------------------------------------------
/*/{Protheus.doc} sBxAbat
[FUNÇÃO INTERNA] Busca e dá baixa em todos os títulos de abatimento (MV_ABATIM)
associados a um título principal.
@type Static Function
@author Wanderley M Silva
@since 28/10/2025
@param cPref, Character, Prefixo do título principal
@param cNum, Character, Número do título principal
@param cParc, Character, Parcela do título principal
@param cForn, Character, Fornecedor do título principal
@param cLoja, Character, Loja do título principal
@param cFatura, Character, Número da fatura que está sendo gerada
@param cPrefFat, Character, Prefixo da fatura ("FAT")
@param cTipoFat, Character, Tipo da fatura ("AGC")
@param aMatrix, Array, Dados do fornecedor/loja de destino {cCod, cLoja}
/*/
//-----------------------------------------------------------------------------
Static Function sBxAbat(cPref, cNum, cParc, cForn, cLoja, cFatura, cPrefFat, cTipoFat, aMatrix)

	Local aAreaSE2   	As Array
	Local cAliasAux	    As Character
	Local cChaveBusca	As Character

	aAreaSE2    := SE2->(GetArea())
	cAliasAux   := SE2->(Alias())
	cChaveBusca := xFilial("SE2") + cPref + cNum + cParc

	(cAliasAux)->(DbSetOrder(1))

	If (cAliasAux)->(MsSeek(cChaveBusca))

		While (cAliasAux)->(!EOF()) .AND. (cAliasAux)->(E2_FILIAL+E2_PREFIXO+E2_NUM+E2_PARCELA) == cChaveBusca

			// Validação de Segurança: Confere se o fornecedor e loja batem
			If (cAliasAux)->E2_TIPO $ MVABATIM .AND. ;
					(cAliasAux)->E2_FORNECE == cForn .AND. (cAliasAux)->E2_LOJA == cLoja .AND. ;
					Empty((cAliasAux)->E2_BAIXA) .AND. (cAliasAux)->E2_SALDO > 0

				RecLock(cAliasAux, .F.)
				(cAliasAux)->E2_BAIXA 	:= dDatabase
				(cAliasAux)->E2_VALLIQ	:= (cAliasAux)->E2_SALDO
				(cAliasAux)->E2_SALDO	:= 0
				(cAliasAux)->E2_MOVIMEN	:= dDatabase
				(cAliasAux)->E2_FATURA	:= cFatura
				(cAliasAux)->E2_FATPREF	:= cPrefFat
				(cAliasAux)->E2_TIPOFAT	:= cTipoFat
				(cAliasAux)->E2_DTFATUR	:= dDatabase
				(cAliasAux)->E2_FLAGFAT	:= "S"
				(cAliasAux)->E2_FATFOR	:= aMatrix[1]
				(cAliasAux)->E2_FATLOJ	:= aMatrix[2]
				(cAliasAux)->(MsUnlock())
			EndIf

			(cAliasAux)->(DbSkip())
		EndDo
	EndIf

	RestArea(aAreaSE2)
Return

//-----------------------------------------------------------------------------
/*/{Protheus.doc} sCanTitBor
[FUNÇÃO INTERNA] Remove um título (SE2) do seu borderô (SEA) correspondente.
Substitui a chamada à Fa590Canc, operando diretamente nos registros.
@type Static Function
@author Wanderley M Silva
@since 29/10/2025
@param nRecnoSE2, Numeric, O Recno() do título na SE2 a ser removido do borderô.
@return lSuccess, Logical, .T. se a remoção (SEA + SE2) foi bem-sucedida, .F. caso contrário.

@obs Esta função assume que a variável PRIVATE __cFilBor (Filial do Borderô)
     foi corretamente preenchida no escopo principal (F0102010).
     Ela também verifica se o E2_NUMBOR do título corresponde ao cNumBor PRIVATE.
/*/
//-----------------------------------------------------------------------------
Static Function sCanTitBor(nRecnoSE2)

	Local lSuccess     As Logical
	Local aAreaSE2     As Array
	Local aAreaSEA     As Array
	Local cAliasSE2    As Character
	Local cAliasSEA    As Character
	Local cChaveSEA    As Character
	Local cNumBorSE2   As Character

	lSuccess     := .F.
	aAreaSE2     := SE2->(GetArea())
	aAreaSEA     := SEA->(GetArea())
	cAliasSE2    := "SE2"
	cAliasSEA    := "SEA"

	DbSelectArea(cAliasSE2)
	(cAliasSE2)->(DbGoTo(nRecnoSE2))
	cNumBorSE2 := (cAliasSE2)->E2_NUMBOR

	If Empty(cNumBorSE2)
		RestArea(aAreaSEA)
		RestArea(aAreaSE2)
		Return .T.
	ElseIf Alltrim(cNumBorSE2) != Alltrim(cNumBor)
		FWAlertWarning("Título Recno "+LTrim(Str(nRecnoSE2))+" pertence ao borderô ["+cNumBorSE2+"], diferente do borderô atual ["+cNumBor+"]. Cancelamento abortado.","sCanTitBor")
		RestArea(aAreaSEA)
		RestArea(aAreaSE2)
		Return .F.
	EndIf

	DbSelectArea(cAliasSEA)
	(cAliasSEA)->(DbSetOrder(1))
	cChaveSEA := __cFilBor + ;
		cNumBorSE2 + ;
		(cAliasSE2)->E2_PREFIXO + ;
		(cAliasSE2)->E2_NUM + ;
		(cAliasSE2)->E2_PARCELA + ;
		(cAliasSE2)->E2_TIPO + ;
		(cAliasSE2)->E2_FORNECE + ;
		(cAliasSE2)->E2_LOJA

	If (cAliasSEA)->(DbSeek(cChaveSEA))
		If RecLock(cAliasSEA, .F., .T.)
			(cAliasSEA)->(dbDelete())
			(cAliasSEA)->(MsUnlock())
		Else
			FWAlertWarning("Falha ao travar registro no SEA para o título Recno "+LTrim(Str(nRecnoSE2))+". Cancelamento abortado.","sCanTitBor")
			RestArea(aAreaSEA)
			RestArea(aAreaSE2)
			Return .F.
		EndIf
	Else
		FWAlertWarning("Registro não encontrado no SEA para o título Recno "+LTrim(Str(nRecnoSE2))+" (Chave: "+cChaveSEA+"). Limpando SE2 mesmo assim.","sCanTitBor")
	EndIf

	DbSelectArea(cAliasSE2)
	(cAliasSE2)->(DbGoTo(nRecnoSE2))
	If RecLock(cAliasSE2, .F.)
		(cAliasSE2)->E2_NUMBOR  := ""
		(cAliasSE2)->E2_PORTADO := ""
		If cPaisLoc == "BRA"
			(cAliasSE2)->E2_DTBORDE := CTOD ("//")
		EndIf
		(cAliasSE2)->(MsUnlock())
		lSuccess := .T.
	Else
		FWAlertWarning("Falha ao travar o título SE2 (Recno: "+LTrim(Str(nRecnoSE2))+") para limpar dados do borderô.","sCanTitBor")
		lSuccess := .F.
	EndIf

	RestArea(aAreaSEA)
	RestArea(aAreaSE2)

Return lSuccess

//-----------------------------------------------------------------------------
/*/{Protheus.doc} sIncFatBord
[FUNÇÃO INTERNA] Inclui um título (SE2) recém-criado no borderô (SEA).
Substitui a chamada à Fa590Inclu, utilizando as variáveis PRIVATE
necessárias (cNumBor, cPort590, cAgen590, cConta590, etc.).
@type Static Function
@author Wanderley M Silva
@since 29/10/2025
@param nRecNew, Numeric, O Recno() do título na SE2 a ser incluído.
@return lSuccess, Logical, .T. se a inclusão foi bem-sucedida, .F. caso contrário.

@obs Esta função assume que as seguintes variáveis PRIVATE foram
     corretamente preenchidas antes de sua chamada:
     * cNumBor: Número do Borderô
     * cPort590: Banco/Portador do Borderô
     * cAgen590: Agência do Borderô
     * cConta590: Conta do Borderô
     * dDataBor: Data do Borderô (geralmente dDataBase na FINA590)
     * cModPgto: Modelo de Pagamento (do SEA original)
     * cTipoPag: Tipo de Pagamento (do SEA original)
     * __cFilBor: Filial do Borderô (SEA->EA_FILIAL original)

@important **IMPORTANTE:** Esta função *não* replica a lógica complexa de
           recálculo de impostos (PCC/IRRF/ISS) que a F590Impost faria.
           Se o seu processo de aglutinação envolve títulos com impostos
           retidos na baixa e que precisam ser recalculados ao nível do
           borderô, esta função precisará ser complementada.
/*/
//-----------------------------------------------------------------------------
Static Function sIncFatBord(nRecNew)

	Local lSuccess     As Logical
	Local aAreaSE2_Inc As Array
	Local aAreaSEA_Inc As Array
	Local aAlt         As Array

	lSuccess     := .F.
	aAreaSE2_Inc := SE2->(GetArea())
	aAreaSEA_Inc := SEA->(GetArea())
	aAlt         := {}

	SE2->(DbGoTo(nRecNew))

	DbSelectArea("SEA")
	If RecLock("SEA", .T.)
		SEA->EA_FILIAL	:= __cFilBor
		SEA->EA_PORTADO	:= cPort590
		SEA->EA_AGEDEP	:= cAgen590
		SEA->EA_NUMCON	:= cConta590
		SEA->EA_NUMBOR	:= cNumBor
		SEA->EA_DATABOR	:= dDataBor
		SEA->EA_PREFIXO	:= SE2->E2_PREFIXO
		SEA->EA_NUM		:= SE2->E2_NUM
		SEA->EA_PARCELA	:= SE2->E2_PARCELA
		SEA->EA_TIPO	:= SE2->E2_TIPO
		SEA->EA_FORNECE	:= SE2->E2_FORNECE
		SEA->EA_LOJA	:= SE2->E2_LOJA
		SEA->EA_CART	:= "P"
		SEA->EA_MODELO	:= cModPgto
		SEA->EA_TIPOPAG	:= cTipoPag
		SEA->EA_FILORIG	:= SE2->E2_FILORIG
		SEA->EA_ORIGEM	:= "F0102010"
		SEA->EA_SALDO   := SE2->E2_SALDO
		SEA->EA_BORAPI  := "N"
		SEA->EA_XDTPAG  := dXDtpAg
		SEA->EA_APROVAD := cAprovad
		SEA->EA_APROVAC := cAprovac
		SEA->EA_DTAPROV := cDtAprov
		SEA->EA_IDTRANS := 0

		If SEA->(FieldPos("EA_VERSAO")) > 0
			SEA->EA_VERSAO := "0001"
		EndIf

		SEA->(MsUnlock())

		aAlt := {}
		aadd( aAlt,{ 'MANUTENÇÃO BORDERÔ CP','','','',' Efetuada inclusão do Título a Pagar no borderô CP '+ Alltrim(cNumBor) })
		FinaCONC(aAlt)

		DbSelectArea("SE2")
		SE2->(DbGoTo(nRecNew))
		If RecLock("SE2", .F.)
			SE2->E2_NUMBOR  := cNumBor
			SE2->E2_PORTADO := cPort590
			If cPaisLoc == "BRA"
				SE2->E2_DTBORDE := dDataBor
			EndIf
			SE2->(MsUnlock())
			lSuccess := .T.
		Else
			FWAlertWarning("Falha ao travar o título SE2 (Recno: " + LTrim(Str(nRecNew)) + ") para atualizar dados do borderô.","sIncFatBord")
		EndIf
	Else
		FWAlertWarning("Falha ao iniciar inclusão no SEA. O registro pode estar travado.","sIncFatBord")
	EndIf

	RestArea(aAreaSEA_Inc)
	RestArea(aAreaSE2_Inc)

Return lSuccess

//-----------------------------------------------------------------------------
/*/{Protheus.doc} _AchaMatriz
[FUNÇÃO INTERNA] Busca no cadastro de fornecedores (SA2) o código e a loja
da matriz, com base na raiz do CNPJ (8 primeiros dígitos).
@type Static Function
@author Wanderley M Silva
@since 09/10/2025
@param cCNPJRoot, Character, Os 8 primeiros dígitos do CNPJ.
@return aRet, Array, Vetor no formato {código, loja} ou um vetor vazio se não encontrar.
/*/
//-----------------------------------------------------------------------------
Static Function _AchaMatriz(cCNPJRoot)
	Local cAlias   As Character
	Local cQuery   As Character
	Local aRet     As Array
	cAlias := GetNextAlias()
	cQuery := ""
	aRet   := {}

	cQuery := "SELECT A2_COD, A2_LOJA,A2_COND FROM " + RetSqlName("SA2") + " SA2 "
	cQuery += " WHERE A2_FILIAL = '" + FWxFilial("SA2") + "' "
	cQuery += " AND SUBSTR(A2_CGC, 1, 8) = '" + cCNPJRoot + "' "
	cQuery += " AND SUBSTR(A2_CGC, 9, 4) = '0001' "
	cQuery += " AND D_E_L_E_T_ = ' ' "

	cQuery := ChangeQuery(cQuery)
	cAlias := MPSysOpenQuery(cQuery)

	If (cAlias)->(!EOF())
		aRet := { (cAlias)->A2_COD, (cAlias)->A2_LOJA, (cAlias)->A2_COND }
	Endif

	(cAlias)->(DbCloseArea())

Return aRet

//-----------------------------------------------------------------------------
/*/{Protheus.doc} _AchaFilial
[FUNÇÃO INTERNA] Identifica o fornecedor/loja com a maior quantidade de
títulos dentro de um grupo, para ser usado como fallback quando a matriz
não é encontrada.
@type Static Function
@author Wanderley M Silva
@since 09/10/2025
@param aTitles, Array, Vetor com os títulos do grupo.
@return aRet, Array, Vetor no formato {código, loja} do "vencedor".
/*/
//-----------------------------------------------------------------------------
Static Function _AchaFilial(aTitles)
	Local aStoreCount As Array
	Local nK          As Number
	Local nPos        As Number
	Local cFornec     As Character
	Local cLoja       As Character
	Local cFornWin    As Character
	Local cLojaWin    As Character
	Local nMaxCount   As Number
	Local aRet        As Array
	Local cCond       As Character
	Local nTamForn	  As Numeric
	Local nTamLoja	  As Numeric

	aStoreCount    := {}
	nK             := 0
	nPos           := 0
	cFornec        := ""
	cLoja          := ""
	cFornWin       := ""
	cLojaWin       := ""
	nMaxCount      := 0
	cCond          := ""
	aRet           := {}
	nTamForn	   := TamSx3("E2_FORNECE")[1]
	nTamLoja	   := TamSx3("E2_LOJA")[1]

	For nK := 1 To Len(aTitles)
		cFornec := aTitles[nK][6]
		cLoja   := aTitles[nK][7]

		nPos := AScan(aStoreCount, {|aItem| aItem[1] == cFornec .AND. aItem[2] == cLoja})

		If nPos > 0
			aStoreCount[nPos][3]++
		Else
			AAdd(aStoreCount, {cFornec, cLoja, 1})
		Endif
	Next nK

	For nK := 1 To Len(aStoreCount)
		If aStoreCount[nK][3] > nMaxCount
			nMaxCount  := aStoreCount[nK][3]
			cFornWin   := aStoreCount[nK][1]
			cLojaWin   := aStoreCount[nK][2]
		Endif
	Next nK

	If !Empty(cLojaWin)
		cCond := POSICIONE("SA2",1,xFilial("SA2")+cFornWin+cLojaWin,"A2_COND")
		aRet  := {cFornWin, cLojaWin, cCond }
	Endif

Return aRet


//-----------------------------------------------------------------------------
/*/{Protheus.doc} sGeraCNABP
@description [FUNÇÃO INTERNA] Gera o arquivo CNAB de Pagamento (FINA240)
             para o borderô (cNumBor) que está em memória (PRIVATE).
             A rotina é executada instantaneamente após o processamento
             de cada borderô.
@type Static Function
@author Wanderley M Silva
@since 02/11/2025
@version 5.1 (DbSeek Formatado)
@return lSuccess, Logical, .T. se o CNAB foi gerado, .F. caso contrário.
@obs Esta função lê as novas regras do cadastro de Bancos da Empresa (SEE)
     conforme campos customizados (EE_CFGPAG, EE_XDIRREM, EE_EXTEN).
/*/
//-----------------------------------------------------------------------------
User Function CAOCNABP(aLoteFilial)
	FWMsgRun(, {|| sGeraCNABP(aLoteFilial) }, "Processando", "Gerando arquivos CNAB")
Return(NIL)


/*/{Protheus.doc} sGeraCNABP
Função Customizada de Geração de CNAB.
Ajustada para processar LOTE de borderôs da mesma Filial/Banco.

@author     Wanderley M Silva (Adaptado)
@since      17/12/2025
@param      aLote, Array, Lista de borderôs { {Num, Fil}, ... }
/*/
Static Function sGeraCNABP(aLote)

    Local lRet       As Logical
    Local lOk        As Logical
    Local aAreaSEE   As Array
    Local aAreaSEA   As Array
    Local cLayout    As Character
    Local cDirRem    As Character

    Local cChaveSEE  As Character
    Local cFilSEE    As Character
    Local cSubConta  As Character
    Local cExtensao  As Character
    Local cFilial4D  As Character

    Local cPort590   As Character
    Local cAgen590   As Character
    Local cConta590  As Character
    
    // Variaveis de controle do primeiro registro para configurar o header
    Local cNumBor1   As Character
    Local cFilBord1  As Character
    
    Local nTamNumBor As Numeric
    Local cChaveBusca As Character
	Local cBorINI    As Character
    Local cBorFIM    As Character

	Local nX        As Numeric
    Local cNumAux   As Character
    Local cFilAux   As Character
    Local cChaveAux As Character	

    // Variável PRIVATE fundamental para o filtro Multi-Borderô
    Private aBords   As Array 
    Private INCLUI   As Logical
    Private cArqSaida As Character

	// Variaveis de controle da FA420
    Private lMsErroAuto := .F.
    Private nQtdTitLote := 0
    Private nQtdLinLote := 0
    Private nSomaVlLote := 0
    Private nSomaAbLot  := 0
    Private nQtdTotTit  := 0
    Private nQtdLnLote  := 0
    
    lRet       := .F.
    lOk        := .F.
    aAreaSEE   := SEE->(GetArea())
    aAreaSEA   := SEA->(GetArea())
    
	// -----------------------------------------------------------------
    // Varredura para limpar flag de Transferência de TODO O LOTE
    // -----------------------------------------------------------------
    DbSelectArea("SEA")
    SEA->(DbSetOrder(2)) // EA_FILIAL + EA_NUMBOR + EA_CART

    For nX := 1 To Len(aLote)
        
        cNumAux := aLote[nX][1]
        cFilAux := aLote[nX][2]
        
        // Ajusta tamanho da filial conforme dicionário (mesma lógica usada abaixo)
        cFilAux := PADR(SUBSTR(cFilAux, 1, LEN(ALLTRIM(XFILIAL('SEA')))), TAMSX3("EA_FILIAL")[1])
        
        // Monta chave de busca: Filial + Numero + Carteira(P)
        cChaveAux := cFilAux + PADR(cNumAux, TamSX3("EA_NUMBOR")[1]) + "P"
        
        If SEA->(DbSeek(cChaveAux))
            // Se estiver marcado como transferido, limpa para permitir regeração
			While Alltrim(cChaveAux) == ALLTRIM(SEA->(EA_FILIAL + EA_NUMBOR + EA_CART))
				// Se estiver marcado como transferido, limpa para permitir regeração
				Reclock("SEA", .F.)
                SEA->EA_TRANSF  := ""
				SEA->(MsUnlock())
				SEA->(DbSkip())
	        Enddo
        EndIf
        
    Next nX

	// -----------------------------------------------------------------
    // Ordena o Lote por Número de Borderô (Crescente)
    // Isso garante que a posição 1 seja o Menor e a última seja o Maior
    // -----------------------------------------------------------------
    ASort(aLote, , , {|x, y| x[1] < y[1]})

    // Atribui o lote recebido à variável Private que será lida pelo filtro
    aBords     := aLote 

    // Define os limites do processamento (Para MV_PAR01 e MV_PAR02 se precisar)
    cBorINI   := aLote[1][1]              // Menor Borderô
    cBorFIM   := aLote[Len(aLote)][1]     // Maior Borderô

    // Dados de referência para cabeçalho (Baseados no primeiro/menor)
    cNumBor1  := aLote[1][1]
    cFilBord1 := aLote[1][2]

    // Ajuste de Tamanho de Filial (Conforme sua logica original)
    // Assumindo que todos do lote são da mesma filial (garantido pela CnabGeral)
    cFilBord1  := PADR(SUBSTR(cFilBord1,1,LEN(ALLTRIM(XFILIAL('SEA')))),TAMSX3("EA_FILIAL")[1])
    cFilSEE    := PADR(SUBSTR(cFilBord1,1,LEN(ALLTRIM(XFILIAL('SEE')))),TAMSX3("EE_FILIAL")[1])
    nTamNumBor := TamSX3("EA_NUMBOR")[1]
    
    INCLUI     := .F.
    cSubConta  := Substr(SuperGetMv("COA_CNBSUB",.T.,"001"),1,3)

    // -----------------------------------------------------------------
    // Busca dados bancários na SEA (Usando o primeiro borderô como referência)
    // -----------------------------------------------------------------
    DbSelectArea("SEA")
    SEA->(DbSetOrder(2))

    cChaveBusca := cFilBord1 + PADR(cNumBor1, nTamNumBor) + "P"

    If SEA->(DbSeek(cChaveBusca))
        cPort590  := SEA->EA_PORTADO
        cAgen590  := SEA->EA_AGEDEP
        cConta590 := SEA->EA_NUMCON
        lOk := .T.
    EndIf

    If !lOk
        RestArea(aAreaSEA)
        RestArea(aAreaSEE)
        Return .F.
    EndIf

    cFilial4D := Substr(cFilBord1, 1, 4)

    // -----------------------------------------------------------------
    // Busca Configuração do Banco (SEE)
    // -----------------------------------------------------------------
    cChaveSEE := cFilSEE + ;
        PADR(Alltrim(cPort590), TamSX3("EE_CODIGO")[1]) + ;
        PADR(Alltrim(cAgen590), TamSX3("EE_AGENCIA")[1]) + ;
        PADR(Alltrim(cConta590), TamSX3("EE_CONTA")[1]) + cSubConta

    DbSelectArea("SEE")
    SEE->(DbSetOrder(1))
    If SEE->(DbSeek(cChaveSEE))
        cLayout   := Alltrim(SEE->EE_CFGPAG)
        cDirRem   := Alltrim(SEE->EE_XDIRREM)
        cSubConta := Alltrim(SEE->EE_SUBCTA)
        cExtensao := Alltrim(SEE->EE_EXTEN)
        If Empty(cExtensao)
            cExtensao := "rem"
        EndIf
    Else
        RestArea(aAreaSEA)
        RestArea(aAreaSEE)
        Return .F.
    EndIf

    If Empty(cLayout)
        RestArea(aAreaSEA)
        RestArea(aAreaSEE)
        Return .F.
    EndIf

    // -----------------------------------------------------------------
    // Monta Nome do Arquivo
    // -----------------------------------------------------------------
    cArqSaida := "AP"
    cArqSaida += cFilial4D
    cArqSaida += Alltrim(cPort590)
    cArqSaida += SubStr(DtoS(dDatabase), 7, 2) + SubStr(DtoS(dDatabase), 5, 2) + SubStr(DtoS(dDatabase), 3, 2)
    cArqSaida += StrTran(Time(),":","") 
    cArqSaida += "."
    cArqSaida += cExtensao

	c_XARCNAB := cArqSaida

	cDirRem += iif(RIGHT(cDirRem,1)=="\","","\")

    // -----------------------------------------------------------------
    // Prepara Parametros (MV_PAR)
    // -----------------------------------------------------------------
    Pergunte("AFI240", .F.)

    mv_par01 := cBorINI
    mv_par02 := cBorFIM
    mv_par03 := cLayout
    mv_par04 := cArqSaida
    mv_par05 := cPort590
    mv_par06 := cAgen590
    mv_par07 := cConta590
    mv_par08 := cSubConta
    mv_par09 := 2           // 2=Seleciona Borderos? (Importante verificar o help da pergunta)
    mv_par11 := cFilBord1
    mv_par12 := cFilBord1
    mv_par14 := 0
    mv_par15 := "1"

    If !Empty(cDirRem)
        PutMV("MV_LOCENV", cDirRem)
    Else
        // Logica padrao
    EndIf
    
    // -----------------------------------------------------------------
    // Execução da Geração
    // -----------------------------------------------------------------
    // A Fa420Gera deve estar preparada para ler aBords e filtrar SE2
    Fa420Gera("SE2")

    If !lMsErroAuto
        lRet := .T.

		DbSelectArea("SEA")
		SEA->(DbSetOrder(2)) // EA_FILIAL + EA_NUMBOR + EA_CART

		For nX := 1 To Len(aLote)
			
			cNumAux := aLote[nX][1]
			cFilAux := aLote[nX][2]
			
			// Ajusta tamanho da filial conforme dicionário (mesma lógica usada abaixo)
			cFilAux := PADR(SUBSTR(cFilAux, 1, LEN(ALLTRIM(XFILIAL('SEA')))), TAMSX3("EA_FILIAL")[1])
			
			// Monta chave de busca: Filial + Numero + Carteira(P)
			cChaveAux := cFilAux + PADR(cNumAux, TamSX3("EA_NUMBOR")[1]) + "P"
			

			If SEA->(DbSeek(cChaveAux))
				While Alltrim(cChaveAux) == ALLTRIM(SEA->(EA_FILIAL + EA_NUMBOR + EA_CART))
					// Se estiver marcado como transferido, limpa para permitir regeração
					Reclock("SEA", .F.)
					SEA->EA_XDTCNAB	:= Dtoc(dDataBase) + " | " + time()
					SEA->EA_XARCNAB := c_XARCNAB		 
					SEA->(MsUnlock())
					SEA->(DbSkip())
				Enddo
			EndIf
			
		Next nX

    Else
        lRet := .F.
    EndIf

    PutMV("MV_LOCENV", " ")
    RestArea(aAreaSEA)
    RestArea(aAreaSEE)

Return lRet


//-------------------------------------------------------------------
/*/{Protheus.doc} CnabGeral
Controladora de CNAB Multi-Filial.
Agrupa borderôs por Filial Real e processa em lote para gerar ARQUIVO ÚNICO por filial.

@author     Wanderley M Silva
@since      17/12/2025
@version    1.3 (Geração Arquivo Único por Filial)
/*/
//-------------------------------------------------------------------
User Function CnabGeral(aBordGlobal)

    Local cFilinit    := cFilAnt
    Local cFilAtual   := cFilAnt
    Local cFilReal    := ""
    Local cBordero    := ""
    Local cFilShared  := ""
    Local nI          := 0
    Local aProcessar  := {}
    Local aLoteFilial := {}
    
    Local nTamFilSEA  := TamSX3("EA_FILIAL")[1]
    Local nTamNumSEA  := TamSX3("EA_NUMBOR")[1]

	

    If ValType(aBordGlobal) != "A" .Or. Len(aBordGlobal) == 0
        FWAlertError("Array de borderos vazio.", "Atenção")
        Return(.F.)
    EndIf

    ProcRegua(Len(aBordGlobal))
    IncProc("Identificando Filiais...")

    // 1. Identificação da Filial Real (EA_FILORIG)
    For nI := 1 To Len(aBordGlobal)
        cBordero   := aBordGlobal[nI, 1]
        cFilShared := aBordGlobal[nI, 2]
        
		// Busca a Filial de Origem Completa (10 dígitos)
		cFilReal := Posicione("SEA", 2, PadR(cFilShared, nTamFilSEA) + PadR(cBordero, nTamNumSEA) + "P", "EA_FILORIG")
		
		If Empty(cFilReal)
			cFilReal := cFilShared
		EndIf

		// Cria a chave de agrupamento (Apenas os 4 primeiros dígitos)
		cFilGroup := SubStr(cFilReal, 1, 4)

		// ADICIONAMOS A 4ª POSIÇÃO: cFilReal
		// Posição 1: Borderô
		// Posição 2: Filial Compartilhada (SEA)
		// Posição 3: Chave de Agrupamento (4 dígitos - ex: "2010")
		// Posição 4: Filial para Login (10 dígitos - ex: "2010022001")
		AAdd(aProcessar, { cBordero, cFilShared, cFilGroup, cFilReal })
    Next

    // 2. Agrupamento por Filial 
    ASort(aProcessar, , , {|x, y| x[3] < y[3]})

    // 3. Processamento dos Lotes
    nI := 1
    While nI <= Len(aProcessar)
        
        cKeyGroup   := aProcessar[nI][3] // Chave "2010"
		cFilParaLogin := aProcessar[nI][4]	// FilOrig	

        aLoteFilial := {}
        
        // Juntas todos os borderôs desta filial num único Array
        // Isso garante que o FINA420 gere UM ÚNICO ARQUIVO com todos eles
        While nI <= Len(aProcessar) .And. aProcessar[nI][3] == cKeyGroup
            AAdd(aLoteFilial, { aProcessar[nI][1], aProcessar[nI][2] })
            nI++
        EndDo

        // Troca de Ambiente Direta
        If cFilParaLogin != cFilAtual
            cFilAnt   := cFilParaLogin
            cFilAtual := cFilParaLogin
        EndIf

        IncProc("Gerando Arquivo Único: Grupo " + cKeyGroup + " (" + AllTrim(Str(Len(aLoteFilial))) + " borderos)...")

        Begin Sequence
            // Chama a Wrapper passando o LOTE COMPLETO
            U_CAOCNABP( aLoteFilial ) 
        Recover
            FWAlertError("Erro na geracao CNAB Filial: " + cFilAtual, "Erro")
        End Sequence

    EndDo

    // Restaura
    If cFilAnt != cFilinit
        cFilAnt := cFilinit
    EndIf
    
    //FWAlertSuccess("Processamento finalizado.", "Sucesso")
    
Return(.T.)
