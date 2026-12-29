#Include "Totvs.ch"
#include "topconn.ch"
#INCLUDE "TBICONN.CH"

/*/{Protheus.doc} FA040INC
    A finalidade do ponto de entrada FA040INC é permitir validações de usuário 
	na inclusão do Contas a Receber (FINA040), localizado no TudoOK da rotina.
@type function
@version  2.0
@author Wanderley Silva
@since 20/03/2025
@return _lRet, retorno logico
@history 26/11/2026; Joni; Chamado 001015 (EIC09-ID01219): sai a validacao da carga em lote antiga; a Garantia em lote passa a ser pela F0121916.
@history 27/11/2026; Joni; Chamado 001020: titulo incluido pela LSMW (U_fProcCrg) passa pelo WF de aprovacao como a inclusao manual (FINA740), conforme ZE8_GERAWF.
@history 30/11/2026; Renato B ; Chamado 001020: inclui tambem a carga PA100002 (U_PA10002B) na regra do WF.
/*/

User Function FA040INC()
	Local _aAreaAt  := GetArea()
	Local _lRet     :=.T.
	Local lExecAuto := isBlind()
	Local cFunBkp   := FunName()
	Local cMsg      := ""
	Local nValor    := 0
	Local lAPROV    := U_CheckWF()
	Local cMvTpSAP  := SuperGetMV("MV_REPTPSA", .F., "NC")
	Local cXBLOCKP  := SuperGetMv("COA_WFBLCK",,"")
	Local cRotinas  := Upper(SuperGetMv("COA_WFROTR",,""))
	// Chamado 001020: inclusao pela LSMW (P0100002 -> U_fProcCrg -> MsExecAuto FINA040 em thread propria).
	// Nessa thread o FunName() e "RPC" (antes do chamado 000963 era "U_P0100002"), que nao esta na lista
	// FINA040/FINA740/COA_WFROTR; sem isto o titulo da LSMW nascia sem o WF de aprovacao.
	// Chamado 001020 (Renato B, 30/11/2026): a carga PA100002 (U_fProcCarga -> StartJob U_PA10002B -> MsExecAuto FINA040)
	// tambem inclui titulos a receber e tem o mesmo FunName "RPC"; entra na mesma regra.
	Local lLsmw     := FwIsInCallStack("U_FPROCCRG") .Or. FwIsInCallStack("U_PA10002B")	//Chamado 001020

	if(M->E1_MOEDA==1)
		nValor := M->E1_VALOR
	Else
		nValor := M->E1_VALOR * M->E1_TXMOEDA
	Endif

	If Isincallstack('EICPO400') .or. Isincallstack('EECAF500')
		M->E1_XTPSAP := cMvTpSAP
	Endif

	//Chamado 000873 - Depto/Finalidade obrigatorios tambem na carga CSV (PA100002 -> ExecAuto FINA040)
	IF (!lExecAuto .and. (FunName() $ "FINA040/FINA740")) .or. FwIsInCallStack("U_PA10002B")
		_lRet := !EMPTY(M->E1_XDEPTO) .AND. !EMPTY(M->E1_XFINAL)
            
        If !_lRet
            Help(" ",,"FA040INC",,"Os campos DEPARTAMENTO e/ou FINALIDADE não foram preenchidos",1,0,,,,,, {"Estes campos são obrigatórios."})
            RestArea(_aAreaAt)
            Return(_lRet)
        EndIf
    EndIF

	// AJUSTE PARA PERMITIR QUE SEJA GERADO TITULOS COM ZE8_GERAWF = 'N'
	If lAPROV
		lAprov := ( Posicione("ZE8",1,xfilial("ZE8")+M->E1_XTPSAP,"ZE8_GERAWF") == 'S')
	EndIf

	if (cFunBkp $ "FINA040 | FINA740 |"+cRotinas) .Or. lLsmw //.and. (Alltrim(M->E1_ORIGEM) $ "FINA040 | FINA740 |"+cRotinas)

		// Chamado 001020: no MsExecAuto da LSMW o TudoOk passa duas vezes; a alcada ja gerada nesta inclusao nao se repete
		If lAPROV .AND. M->E1_DESDOBR <> 'S' .And. !(lLsmw .And. M->E1_XSTAPRO == "P")


			cMsg := U_F040Aprov(xFilial("SE1"),M->E1_PREFIXO,M->E1_NUM,M->E1_PARCELA,M->E1_TIPO,M->E1_CLIENTE,M->E1_LOJA,nValor,M->E1_XTPSAP,"SE1",M->E1_MOEDA,M->E1_TXMOEDA)

			If !Empty(cMsg)
				M->E1_XSTAPRO := "P"
				M->E1_XHISTAL := cMsg
				M->E1_XBLQREC := cXBLOCKP
			Else
				Help(" ",,"FA040INC",,"Inclusão Interrompida, não foi encontrada alçada para esse tipo de título.",1,0,,,,,, {"Busque a gerência financeira para o cadastro de alçada."})
				_lRet := .F.
				lMsErroAuto := .T.
			Endif

		Endif
	Endif

	//Define o TP SAP para rotinas contidas no parametro COA_RTPSAP - Chamado 000291/000541
	If ExistBlock("U_F0129101") .AND. _lRet
		U_F0129101(cFunBkp)
	Endif

	//Função para gravar o historico no título - E1_HIST|E2_HIST
	If IsBlind()
		U_EVSHISTOR(Funname())
	Else
		RptStatus({|| U_EVSHISTOR(Funname())}, "Aguarde...", "Gerando historico padrão...")
	EndIf

	RestArea(_aAreaAt)

Return(_lRet)

//------------------------------------------------------------------
/*/{Protheus.doc} F040Aprov
    Função para gerar Alçada de Aprovação  de acordo para o titulos
@author     Roberto Marques
@since 		21/08/2024
@version 	1.0
@type 		User function
@history    27/03/2025" + "<br>" Wanderley Silva" + "<br>" Ajustes e correções de erros
/*/
//-------------------------------------------------------------------
User Function  F040Aprov(cFILIAL,cPREFIXO,cTitulo,cPARCELA,cTIPO,cFORNCLI,cLOJA,nValor,cTPSAP,cOrigem,nMoeda,nTXMoeda)
	Local mSQL      := ""
	Local cAliasTrb := GetNextAlias()
	Local cNivel1   := ""
	Local cAlltim	:= ""
	Local cMsg      := ""
	Local cUserApro := ""
	Local cMsgRet   := ""

	mSQL := "SELECT DHL_COD, DHL_DESCRI, DHL_COD, ZE5_CC, ZE5_USER, ZE5_NIVEL "
	mSQL += "  FROM " + RetSqlName("DHL") + " DHL "
	mSQL += " INNER JOIN " + RetSqlName("ZE5") + " ZE5 "
	mSQL += "         ON ZE5_FILIAL = '" + xFilial("ZE5") + "' "
	mSQL += "        AND ZE5_PERFIL = DHL_COD  "
	mSQL += "        AND ZE5.D_E_L_E_T_ = ' ' "
	mSQL += " WHERE " + STR(nValor, 17, 2) + " BETWEEN DHL_LIMMIN AND DHL_LIMMAX "
	mSQL += "   AND DHL_COD = ZE5_PERFIL "
	mSQL += "   AND DHL.D_E_L_E_T_ = ' ' "
	mSQL += "   AND DHL_FILIAL = '" + xFilial("DHL") + "' "
	mSQL += "   AND ZE5_CARTEI = 'R' "
	mSQL += "   AND INSTR(ZE5_TPSAP,'" + Alltrim(cTPSAP) + "') > 0 "
	mSQL += " ORDER BY ZE5_NIVEL "

	mSQL := ChangeQuery(mSQL)
	dbUseArea(.T.,"TOPCONN",TcGenQry(,,mSQL),cAliasTrb,.T.,.F.)
	DbSelectArea(cAliasTrb)
	(cAliasTrb)->(dbGoTop())

	cMsgRet   := ""
	While !(cAliasTrb)->(EOF())

		cSubst:= U_GetSubst((cAliasTrb)->ZE5_USER)

		cAlltim := AllTrim(TransForm(nTXMoeda,PesqPict("SE2","E2_TXMOEDA")))
		cMsg := " INCLUSÃO TITULO MANUAL - Data: " + DTOC(dDATABASE)
		cMsg += " - Hora:" + TIME() + Chr(13) + Chr(10)
		cMsg += " Usuario: "+__cUserID + " - "+UsrRetName(__cUserID)
		cMsg +=	"  - Aprovador: " + (cAliasTrb)->ZE5_USER + " - " + UsrRetName((cAliasTrb)->ZE5_USER)
		If !Empty(cSubst)
			cMsg += " Substituto: "+cSubst + " - "+UsrRetName(cSubst)
		EndIf
		cMsg +=  Chr(13) + Chr(10) + " Valor: "+AllTrim(TransForm(nValor,PesqPict("SE1","E1_VALOR")))
		cMsg +=	"  - Moeda:" + Str(nMoeda)
		cMsg += " Moeda:" + Str(nMoeda) + " - Taxa Moeda: " + cAlltim + CRLF
		cMsg += " Status: AGUARDANDO APROVAÇÃO "  + Chr(13) + Chr(10)
		cMsg += " ------------------------------------------------------------ "  + Chr(13) + Chr(10)

		Z12->(RecLock("Z12",.T.))

    	Z12->Z12_FILIAL  := xFilial("Z12")
		Z12->Z12_NUM     := GETSXENUM("Z12","Z12_NUM")
		Z12->Z12_ORIGEM  := cOrigem
		Z12->Z12_PREFIX  := cPrefixo
		Z12->Z12_TITULO  := cTitulo
		Z12->Z12_PARCEL  := cPARCELA
		Z12->Z12_TIPO    := cTipo
		Z12->Z12_CLIFOR  := cFORNCLI
		Z12->Z12_LOJA    := cLOJA
		Z12->Z12_DATA    := dDataBase
		Z12->Z12_STATUS  := "P"
		Z12->Z12_NIVEL   := (cAliasTrb)->ZE5_NIVEL
		Z12->Z12_APROVA  := (cAliasTrb)->ZE5_USER
		Z12->Z12_APRNOM  := UsrRetName((cAliasTrb)->ZE5_USER)
		Z12->Z12_FILORI  := cFILIAL
		Z12->Z12_OBS     := cMsg

		Z12->(MsUnLock())
		ConfirmSX8()

		If Empty(cNivel1)
			cNivel1 := (cAliasTrb)->ZE5_NIVEL
			cUserApro := (cAliasTrb)->ZE5_USER
			U_F040Mail((cAliasTrb)->ZE5_USER,1)
		EndIf

		cMsgRet  += cMsg

		(cAliasTrb)->(DbSkip())
	EndDo
	(cAliasTrb)->(dbCloseArea())

	M->E1_XANIVEL := cNivel1
	M->E1_XUAPROV := cUserApro

Return (cMsgRet)



