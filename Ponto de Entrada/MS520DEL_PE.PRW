#INCLUDE "Totvs.ch"
#Include "TOPCONN.CH"
#Include "TbiConn.ch"


/*/{Protheus.doc} MS520DEL
Ponto de entrada na Exclusão da Saida
@type function
@version 12.1.25
@author Victor Renato B
@since 09/11/2026 
@return variant, Lógico
AddLog
@param Tabela a ser registrada
@param registro da tabela
@param Tipo do Documento
@param Documento
@param Serie
@param Cliente/Fornecedor
@param Loja Cliente/Fornecedor
@param Nome
@param valor
@param Parcela
@param Tipo
@param Acao[ Incluir/Alterar/Excluir]
@param CGC
@history 24/11/2026; Joni; Chamado 001000 - cancela a MEMO (PVM) do pedido de veiculo na exclusao da NF, mesma regra do DealerNet (fCancPVM).
@history 25/11/2026; Wanderley M Silva; Chamado 001000 - versao unificada: exclusao em fExcPVM com E1_ORIGEM = FINA040 (PVM nasce MATA460), MV_PAR do MATA521 preservados e retirada do bordero sem Z20/Z20 1.
@history 22/12/2026; Wanderley M Silva; Chamado 001078 - MEMO com remessa: o cancelamento marcado aciona o envio imediato da CAOA68 (U_C68CANIM).
/*/
User Function MS520DEL() As Logical

	Local aArea		:= FWGetArea()
	Local aAreaDB	:= SDB->(FWGetArea())
	Local cQuery	:= ""
	Local nStatus 	:= 0
	Local _cGrpMot  := AllTrim(SuperGetMV("CMP_GRPMOT",,"2010022001"))
	Local _cGrpPec  := AllTrim(SuperGetMV("CMP_GRPPEC",,"2010033001"))
	Local _lAchou 	:= IsInCallStack("OFIOM220")

	If _lAchou
		//Grava log de exclusao - nota
		GrvLogSF2()
		//Grava Log de exclusão - título
		GrvLogTit()
	Endif

	If ( AllTrim(FWCodFil()) $ _cGrpMot ) //ANAPOLIS  GAP474	
		If Findfunction("U_CMVSAP14")
			U_CMVSAP14("0")
		EndIf

        SDB->(DbSetOrder(1))
        If SDB->(DbSeek(xFilial("SDB")+SD2->D2_COD+SD2->D2_LOCAL+SD2->D2_NUMSEQ))
            VV1->(DbSetOrder(2))
            If VV1->(DbSeek(xFilial("VV1")+SDB->DB_NUMSERI))
                VV1->(RecLock("VV1",.F.))
                VV1->VV1_SITVEI := "0"
                VV1->VV1_ULTMOV := "E"
                VV1->(MsUnLock())

				SC6->(DbSetOrder(1))
				If SC6->(DbSeek(xFilial("SC6")+SD2->D2_PEDIDO+SD2->D2_ITEMPV)) .And. !Empty(Alltrim(SC6->C6_PEDCLI))
					//Chamado 001000 - cancela a MEMO (PVM) do pedido de veiculo, mesma regra do DealerNet (xPrcZ07)
					//Tem que rodar antes do UPDATE da VRK abaixo (o item ainda esta ligado ao pedido)
					fCancPVM(SC6->C6_PEDCLI, SDB->DB_NUMSERI)

					cQuery := "  UPDATE " + RetSqlName("VRK") + " VRK "
					cQuery += " 	SET VRK.VRK_ITETRA = ' ', "
					cQuery += "			VRK.VRK_NUMTRA = ' ' "
                    cQuery += " WHERE   VRK.VRK_CHASSI = '" + SDB->DB_NUMSERI + "' "
                    cQuery += "     AND VRK.VRK_ITETRA <> ' ' "
                    cQuery += "     AND VRK.VRK_PEDIDO = (SELECT VRJ.VRJ_PEDIDO "
                    cQuery += "                             FROM " + RetSqlName("VRJ") + " VRJ "
                    cQuery += "                             WHERE  VRJ.VRJ_PEDCOM = '" + SC6->C6_PEDCLI + "')"
                    nStatus := TCSqlExec(cQuery)
 					If (nStatus < 0)
                        MsgStop("TCSQLError() " + TCSQLError(), "Erro atualizacao VRK")                                    
                    EndIf

					if U_fPedZero(SC6->C6_PEDCLI)
						cQuery := ""
						cQuery += " UPDATE "+RetSqlName("VRJ")
						cQuery += " SET VRJ_STATUS = 'A' ,"
						cQuery += "     VRJ_XINTEG = ' ' "
						cQuery += " WHERE  VRJ_FILIAL = '" + xFilial("VRJ") + "'" 
						cQuery += "    AND VRJ_PEDCOM = '" + SC6->C6_PEDCLI + "'"
						cQuery += "    AND D_E_L_E_T_ = ' '"
						nStatus := TCSqlExec(cQuery)

						If (nStatus < 0)
							MsgStop("TCSQLError() " + TCSQLError(), "Erro atualizacao VRJ")                                    
						EndIf
					EndIf
				EndIf
            EndIf
        EndIf
	
	ElseIf ( AllTrim(FWCodFil()) $ _cGrpPec ) //FRANCO DA ROCHA GAP474

		If Findfunction("U_ZSAPF014")
			U_ZSAPF014("0")
		EndIf
	EndIf

	FWRestArea(aArea)
	FWRestArea(aAreaDB)


Return Nil

/*/{Protheus.doc} GrvLogSF2
Grava log de exclusão na tabela ZH1 - SF2.

@author Renato Bandeira
@since 	10/11/2026
/*/
Static Function GrvLogSF2()

	Local aResult	As Array
	Local oLog		As Object

	If SF2->F2_TIPO <> "N"
		aResult := GetAdvFVal("SA2", {"A2_NOME", "A2_CGC"}, FwXFilial("SA2") + SF2->F2_CLIENTE + SF2->F2_LOJA, 1, {"", ""})
	Else
		aResult := GetAdvFVal("SA1", {"A1_NOME", "A1_CGC"}, FwXFilial("SA1") + SF2->F2_CLIENTE + SF2->F2_LOJA, 1, {"", ""})
	EndIf

	oLog := EVS_LOG_GENERICO():New()
	oLog:AddLog("SF2", SF2->(RecNo()), "DOCUMENTO SAIDA", SF2->F2_DOC, SF2->F2_SERIE, SF2->F2_CLIENTE, SF2->F2_LOJA,;
		aResult[1], SF2->F2_VALBRUT,,, "EXCLUSAO", "Nota fiscal saída excluida", aResult[2])

	FWFreeObj(oLog)

Return Nil

/*/{Protheus.doc} GrvLogTit
Grava log de exclusão na tabela ZH1 - SE1/SE2.

@type	static function
@author Renato Bandeira
@since 	10/11/2026
@history 09/11/2026; Victor Renato B ; Log de exclusao do SE2 passa a usar query nos titulos excluidos, mesma logica do SE1 (Chamado 000918)
/*/
Static Function GrvLogTit()

	Local cChaveTit	As Character
	Local cQuery	:=	""
	Local aParSql	:= {}
	Local cTbTmp	:=	GetNextAlias() as character
	Local oLog		As Object
	
	If ! Empty(SF2->F2_DUPL)	//Sem títulos nao precisa gerar log

		oLog := EVS_LOG_GENERICO():New()

		If SF2->F2_TIPO <> "N"
			//Chamado 000918 - Mesma logica do SE1: query nos titulos excluidos (D_E_L_E_T_ = '*'), pois o DbSeek nao enxerga registros deletados
			cQuery += "SELECT SE2.R_E_C_N_O_ RECNOSE2, SE2.E2_FILIAL, SE2.E2_NUM, SE2.E2_PREFIXO, " + CRLF	//Chamado 000918
			cQuery += "SE2.E2_FORNECE, SE2.E2_LOJA, SE2.E2_NOMFOR, SE2.E2_VALOR, SE2.E2_PARCELA, SE2.E2_TIPO, A2_CGC " + CRLF	//Chamado 000918
			cQuery += "FROM "+RetSqlName("SE2") + " SE2 " + CRLF	
			cQuery += "INNER JOIN "+RetSqlName("SA2") + " SA2 " + CRLF	
			cQuery += "	ON A2_FILIAL = ? " + CRLF	
			aAdd( aParSql, XFILIAL("SA2"))	
			cQuery += "	AND A2_COD = SE2.E2_FORNECE " + CRLF	
			cQuery += "	AND A2_LOJA = SE2.E2_LOJA " + CRLF	
			cQuery += "	AND SA2.D_E_L_E_T_ = ? " + CRLF	
			aAdd( aParSql, ' ')	

			cQuery += "WHERE SE2.E2_FILIAL = ? " + CRLF	
			aAdd( aParSql, XFilial("SE2"))	
			cQuery += "AND SE2.E2_PREFIXO = ? " + CRLF	
			aAdd( aParSql, SF2->F2_SERIE)	
			cQuery += "AND SE2.E2_NUM = ? " + CRLF	
			aAdd( aParSql, SF2->F2_DUPL)	
			cQuery += "AND SE2.E2_FORNECE = ? " + CRLF	
			aAdd( aParSql, SF2->F2_CLIENTE)	
			cQuery += "AND SE2.E2_LOJA = ? " + CRLF	
			aAdd( aParSql, SF2->F2_LOJA)	

			cQuery += "AND SE2.D_E_L_E_T_ = ? " + CRLF	//Chamado 000918
			aAdd( aParSql, '*')	// SELECIONA TITULOS EXCLUIDOS ANTERIORMENTE NO MATA512=>MaDelNfs //Chamado 000918

			Abre_a_Query( cQuery, @cTbTmp, aParSql, "")	//Chamado 000918
			(cTbTmp)->(DBGoTop())	//Chamado 000918
			cChaveTit := XFilial("SE2") + SF2->F2_CLIENTE + SF2->F2_LOJA + SF2->F2_SERIE + SF2->F2_DUPL	//Chamado 000918
			While (cTbTmp)->(!(EoF())) .And. cChaveTit == ;
					(cTbTmp)->E2_FILIAL + (cTbTmp)->E2_FORNECE + (cTbTmp)->E2_LOJA + (cTbTmp)->E2_PREFIXO + (cTbTmp)->E2_NUM	//Chamado 000918

				oLog:AddLog("SE2", (cTbTmp)->RECNOSE2, "CONTAS A PAGAR", (cTbTmp)->E2_NUM, (cTbTmp)->E2_PREFIXO, (cTbTmp)->E2_FORNECE, (cTbTmp)->E2_LOJA,;
					(cTbTmp)->E2_NOMFOR, (cTbTmp)->E2_VALOR, (cTbTmp)->E2_PARCELA, (cTbTmp)->E2_TIPO, "EXCLUSAO", "Nota titulo a pagar", (cTbTmp)->A2_CGC)	//Chamado 000918
				(cTbTmp)->(DbSkip())
			End
			(cTbTmp)->(DBCloseArea())	//Chamado 000918

		Else
			cQuery += "SELECT SE1.R_E_C_N_O_ RECNOSE1, SE1.E1_FILIAL, SE1.E1_NUM, SE1.E1_PREFIXO, " + CRLF
			cQuery += "SE1.E1_CLIENTE, SE1.E1_LOJA, SE1.E1_NOMCLI, SE1.E1_VALOR, SE1.E1_PARCELA, SE1.E1_TIPO, A1_CGC " + CRLF
			cQuery += "FROM "+RetSqlName("SE1") + " SE1 " + CRLF
			cQuery += "INNER JOIN "+RetSqlName("SA1") + " SA1 " + CRLF
			cQuery += "	ON A1_FILIAL = ? " + CRLF
			aAdd( aParSql, XFILIAL("SA1"))
			cQuery += "	AND A1_COD = SE1.E1_CLIENTE " + CRLF
			cQuery += "	AND A1_LOJA = SE1.E1_LOJA " + CRLF
			cQuery += "	AND SA1.D_E_L_E_T_ = ? " + CRLF
			aAdd( aParSql, ' ')

			cQuery += "WHERE SE1.E1_FILIAL = ? " + CRLF
			aAdd( aParSql, XFilial("SE1"))
			cQuery += "AND SE1.E1_PREFIXO = ? " + CRLF
			aAdd( aParSql, SF2->F2_SERIE)
			cQuery += "AND SE1.E1_NUM = ? " + CRLF
			aAdd( aParSql, SF2->F2_DUPL)
			cQuery += "AND SE1.E1_CLIENTE = ? " + CRLF
			aAdd( aParSql, SF2->F2_CLIENTE)
			cQuery += "AND SE1.E1_LOJA = ? " + CRLF
			aAdd( aParSql, SF2->F2_LOJA)

			cQuery += "AND SE1.D_E_L_E_T_ = ? " + CRLF
			aAdd( aParSql, '*')	// SELECIONA TITULOS EXCLUIDOS ANTERIORMENTE NO MATA512=>MaDelNfs

			Abre_a_Query( cQuery, @cTbTmp, aParSql, "")
			(cTbTmp)->(DBGoTop())
			cChaveTit := XFilial("SE1") + SF2->F2_CLIENTE + SF2->F2_LOJA + SF2->F2_SERIE + SF2->F2_DUPL
			While (cTbTmp)->(!(EoF())) .And. cChaveTit == ;
					(cTbTmp)->E1_FILIAL + (cTbTmp)->E1_CLIENTE + (cTbTmp)->E1_LOJA + (cTbTmp)->E1_PREFIXO + (cTbTmp)->E1_NUM

				oLog:AddLog("SE1", (cTbTmp)->RECNOSE1, "CONTAS A RECEBER", (cTbTmp)->E1_NUM, (cTbTmp)->E1_PREFIXO, (cTbTmp)->E1_CLIENTE, (cTbTmp)->E1_LOJA,;
					(cTbTmp)->E1_NOMCLI, (cTbTmp)->E1_VALOR, (cTbTmp)->E1_PARCELA, (cTbTmp)->E1_TIPO, "EXCLUSAO", "Nota titulo a receber", (cTbTmp)->A1_CGC)
				(cTbTmp)->(DbSkip())
			End
			(cTbTmp)->(DBCloseArea())

		EndIf

		FWFreeObj(oLog)
	EndIf

Return Nil


/*/{Protheus.doc} Abre_a_Query
Abertura da query

@type	static function
@author Renato Bandeira
@since 	10/11/2026
@history 09/11/2026; Victor Renato B ; Log de exclusao do SE2 passa a usar query nos titulos excluidos, mesma logica do SE1 (Chamado 000918)
/*/
Static Function Abre_a_Query( cQuery, cAliasX, aParSql, _cMemo)
	Local nCtt
	Local __cRetQry as character
	Local oExec as object

	cQuery  := ChangeQuery(cQuery)
	oExec := FWExecStatement():New(cQuery)
	For nCtt :=1 to Len( aParSql)
		If ValType(aParSql[nCtt]) == "A"
			oExec:SetIn( nCtt,aParSql[nCtt])
		ElseIf ValType(aParSql[nCtt]) == "C"
			oExec:SetString( nCtt,aParSql[nCtt])
		ElseIf ValType(aParSql[nCtt]) == "N"
			oExec:SetNumeric( nCtt,aParSql[nCtt])
		Endif
	Next
	__cRetQry := oExec:GetFixQuery()
	oExec:OpenAlias(@cAliasX,'300','120')
	oExec:Destroy()
	oExec := nil

	If ! Empty( _cMemo)
		MemoWrite( _cMemo, __cRetQry)
	Endif

Return Nil

/*/{Protheus.doc} fCancPVM
Chamado 001000 (GAP 208/213, cenario 267) - Cancela a MEMO (E1_PREFIXO = PVM) do pedido
de veiculo quando a NF da venda originada pelo Protheus e excluida.

Mesma regra ja usada nas vendas do DealerNet (xCadZ07.prw, U_xPrcZ07, ZZT_MOTOPER = 2):
 - MEMO fora de bordero, ou em bordero ainda sem remessa CNAB (Z20 sem registro, 1 ou 2):
   exclui pela FINA040 (opcao 5). Em bordero sem remessa o F040BLQ (fValidaExcCAOA) retira
   o vinculo (U_C68CANCT) antes de excluir.
 - MEMO em bordero com remessa CNAB gerada (Z20_STATUS 3 em diante): grava E1_INSTR1 = '02'
   e Z20_STATUS = '7', como o xPrcZ07/fAltZ20. O job da CAOA68 (U_CAO68JB, fProcCancDealer)
   gera a instrucao 02 (pedido de baixa) na remessa, retira o titulo do bordero e o exclui
   da SE1 (C68DelDev), com o log de exclusao do FA040DEL.
O que nao der para cancelar (baixa, erro da rotina automatica) vai no aviso ao usuario e no
log do servidor. A exclusao da NF segue: este PE roda dentro da transacao do MaDelNfs e nao
deve desarmar a transacao.

@type  Static Function
@author Joni
@since  24/11/2026
@param  cPedCom, Character, pedido comercial do item (SC6->C6_PEDCLI = VRJ_PEDCOM)
@param  cChassi, Character, chassi do item da NF (SDB->DB_NUMSERI = VRK_CHASSI)
/*/
Static Function fCancPVM(cPedCom, cChassi)

	Local aArea     := FWGetArea()
	Local aAreaSE1  := SE1->(FWGetArea())
	Local cAliasPVM := GetNextAlias()
	Local cFilVRJ   := xFilial("VRJ")
	Local cFilVRK   := xFilial("VRK")
	Local cFilVRL   := xFilial("VRL")
	Local cFilSE1   := xFilial("SE1")
	Local cStatZ20  := ""
	Local cTit      := ""
	Local cAviso    := ""
	Local cErro     := ""

	//MEMO (PVM) do item (pedido + chassi) cuja NF esta sendo excluida
	BeginSql Alias cAliasPVM
		SELECT SE1.R_E_C_N_O_ AS RECSE1
		  FROM %Table:VRJ% VRJ
		 INNER JOIN %Table:VRK% VRK
		    ON VRK.VRK_FILIAL = %Exp:cFilVRK%
		   AND VRK.VRK_PEDIDO = VRJ.VRJ_PEDIDO
		   AND VRK.VRK_CHASSI = %Exp:cChassi%
		   AND VRK.%NotDel%
		 INNER JOIN %Table:VRL% VRL
		    ON VRL.VRL_FILIAL = %Exp:cFilVRL%
		   AND VRL.VRL_PEDIDO = VRK.VRK_PEDIDO
		   AND VRL.VRL_ITEPED = VRK.VRK_ITEPED
		   AND VRL.VRL_E1PREF = 'PVM'
		   AND VRL.VRL_CANCEL = '0'
		   AND VRL.%NotDel%
		 INNER JOIN %Table:SE1% SE1
		    ON SE1.E1_FILIAL  = %Exp:cFilSE1%
		   AND SE1.E1_PREFIXO = VRL.VRL_E1PREF
		   AND SE1.E1_NUM     = VRL.VRL_E1NUM
		   AND SE1.E1_PARCELA = VRL.VRL_E1PARC
		   AND SE1.E1_CLIENTE = VRL.VRL_E1CLIE
		   AND SE1.E1_LOJA    = VRL.VRL_E1LOJA
		   AND SE1.%NotDel%
		 WHERE VRJ.VRJ_FILIAL = %Exp:cFilVRJ%
		   AND VRJ.VRJ_PEDCOM = %Exp:cPedCom%
		   AND VRJ.%NotDel%
		 ORDER BY SE1.E1_PARCELA
	EndSql

	While (cAliasPVM)->(!Eof())
		SE1->(DbGoTo((cAliasPVM)->RECSE1))
		cTit := AllTrim(SE1->E1_PREFIXO) + "/" + AllTrim(SE1->E1_NUM) + "/" + AllTrim(SE1->E1_PARCELA)

		If !Empty(SE1->E1_BAIXA) .Or. SE1->E1_SALDO <> SE1->E1_VALOR
			//O MS520VLD ja recusa a exclusao da NF com MEMO baixada; fica so como protecao
			cAviso += cTit + ": possui baixa e não foi cancelada. Estornar a baixa e cancelar pelo Contas a Receber." + CRLF
		Else
			cStatZ20 := fZ20PVM(SE1->E1_FILIAL, SE1->E1_PREFIXO, SE1->E1_NUM, SE1->E1_PARCELA, SE1->E1_TIPO)

			If Empty(SE1->E1_NUMBOR) .Or. Empty(cStatZ20) .Or. cStatZ20 $ "1/2"
				//Sem remessa CNAB (ou ja fora do bordero): exclui direto, como o xPrcZ07 faz fora do bordero
				//Chamado 001000 (25/11/2026) - exclusao centralizada em fExcPVM (E1_ORIGEM, perguntas, bordero)
				cErro := ""
				If fExcPVM((cAliasPVM)->RECSE1, cStatZ20, @cErro)
					cAviso += cTit + ": excluída do Contas a Receber." + CRLF
				Else
					cAviso += cTit + ": não foi excluída - " + cErro + CRLF
				EndIf
			Else
				//Remessa CNAB ja gerada: mesma marca do DealerNet (xPrcZ07 + fAltZ20). O job da CAOA68
				//gera a instrucao 02, retira do bordero e exclui o titulo (fProcCancDealer > C68DelDev)
				If AllTrim(SE1->E1_INSTR1) <> "02"
					RecLock("SE1", .F.)
						SE1->E1_INSTR1 := "02"	//Habilita o titulo para a remessa de cancelamento
					SE1->(MsUnlock())
				EndIf
				U_C68UPZ20(SE1->E1_FILIAL, SE1->E1_PREFIXO, SE1->E1_NUM, SE1->E1_PARCELA, SE1->E1_TIPO, "02", "7")

				//Chamado 001078 - envia o cancelamento em segundo plano, sem esperar o Schedule da CAOA68
				If FindFunction("U_C68CANIM")
					U_C68CANIM(SE1->(Recno()))
				EndIf

				cAviso += cTit + ": no borderô " + AllTrim(SE1->E1_NUMBOR) + " com remessa CNAB. Cancelamento (instrução 02) " + ;
				          "aguardando o job da remessa, que envia o pedido de baixa, retira do borderô e exclui o título." + CRLF
			EndIf
		EndIf

		(cAliasPVM)->(DbSkip())
	EndDo

	(cAliasPVM)->(DbCloseArea())

	If !Empty(cAviso)
		cAviso := "MEMO (PVM) do pedido " + AllTrim(cPedCom) + ", chassi " + AllTrim(cChassi) + ":" + CRLF + cAviso
		FWLogMsg("INFO", , "MS520DEL", "MS520DEL", "", "001000", cAviso, 0, 0, {})
		If !IsBlind()
			FWAlertInfo(cAviso, "Cancelamento da MEMO")
		EndIf
	EndIf

	FWRestArea(aAreaSE1)
	FWRestArea(aArea)

Return Nil

/*/{Protheus.doc} fZ20PVM
Chamado 001000 - Status do controle bancario (Z20, CAOA68) do titulo.
Vazio quando o titulo nao tem registro na Z20.
@type  Static Function
@author Joni
@since  24/11/2026
/*/
Static Function fZ20PVM(cFilTit, cPref, cNum, cParc, cTipo)

	Local cAliasZ20 := GetNextAlias()
	Local cStatus   := ""

	BeginSql Alias cAliasZ20
		SELECT Z20.Z20_STATUS AS STATUS
		  FROM %Table:Z20% Z20
		 WHERE Z20.Z20_FILIAL = %Exp:cFilTit%
		   AND Z20.Z20_PREFIX = %Exp:cPref%
		   AND Z20.Z20_TITULO = %Exp:cNum%
		   AND Z20.Z20_PARCEL = %Exp:cParc%
		   AND Z20.Z20_TIPO   = %Exp:cTipo%
		   AND Z20.%NotDel%
	EndSql

	If (cAliasZ20)->(!Eof())
		cStatus := AllTrim((cAliasZ20)->STATUS)
	EndIf

	(cAliasZ20)->(DbCloseArea())

Return cStatus

/*/{Protheus.doc} fExcPVM
Chamado 001000 - Exclui o titulo MEMO via FINA040 (opcao 5), como o
U_xPrcZ07 (xCadZ07.prw) faz com o titulo DealerNet fora de bordero:
perguntas FIN040 sem contabilizar (MV_PAR01..03 = 2) e E1_LA limpo antes do
ExecAuto; E1_ORIGEM = "FINA040" (mesma tecnica do FValidPVM - F040BLQ_PE.PRW).
Titulo em bordero sem CNAB: Z20 2 e retirado pelo F040BLQ (fValidaExcCAOA);
sem Z20 ou Z20 1 e retirado aqui (U_C68CANCT) antes da exclusao.

@type   Static Function
@author Wanderley M Silva
@since  24/11/2026
@param  nRecSE1, Numeric, RECNO do titulo PVM
@param  cStatus, Character, Z20_STATUS do titulo
@param  cErro, Character, (referencia) motivo da falha
@return Logical, .T. se excluiu
/*/
Static Function fExcPVM(nRecSE1, cStatus, cErro)

	Local lRet     := .T.
	Local aTit     := {}
	Local aLog     := {}
	Local aParAnt  := {}
	Local aVarTmp  := {}
	Local cLAAnt   := ""
	Local cOrigAnt := ""
	Local nI       := 0

	Private lMsErroAuto    := .F.
	Private lMsHelpAuto    := .T.
	Private lAutoErrNoFile := .T.

	SE1->(DbGoTo(nRecSE1))

	//Sem controle bancario (ou pendente) mas em bordero: retira antes (mesmo recurso do C68DelDev)
	If !Empty(SE1->E1_NUMBOR) .And. Val(cStatus) < 2
		If !U_C68CANCT(SE1->E1_PREFIXO, SE1->E1_NUM, SE1->E1_PARCELA, SE1->E1_TIPO, .F.)
			cErro := "falha ao retirar o título do borderô " + AllTrim(SE1->E1_NUMBOR)
			Return .F.
		EndIf
		SE1->(DbGoTo(nRecSE1))
	EndIf

	//Guarda as perguntas da rotina chamadora (MATA521): o Pergunte("FIN040") sobrescreve os MV_PAR
	For nI := 1 To 60
		If Type("MV_PAR" + StrZero(nI, 2)) == "U"
			Exit
		EndIf
		AAdd(aParAnt, &("MV_PAR" + StrZero(nI, 2)))
	Next nI

	//Perguntas FIN040 sem contabilizacao, como no U_xPrcZ07 (xCadZ07.prw)
	Pergunte("FIN040", .F.)
	aVarTmp := {MV_PAR01, MV_PAR02, MV_PAR03}
	SetMVValue("FIN040", "MV_PAR01", 2)	//Mostra Lanc Contab  ? 1=Sim;2=Nao
	SetMVValue("FIN040", "MV_PAR02", 2)	//Contab.Tit.Provisor ? 1=Sim;2=Nao
	SetMVValue("FIN040", "MV_PAR03", 2)	//Contabiliza on Line ? 1=Sim;2=Nao

	cLAAnt   := SE1->E1_LA
	cOrigAnt := SE1->E1_ORIGEM

	RecLock("SE1", .F.)
		SE1->E1_LA     := " "
		SE1->E1_ORIGEM := "FINA040"	//PVM nasce com MATA460 - mesma tecnica do FValidPVM
	SE1->(MsUnlock())

	AAdd(aTit, {"E1_PREFIXO", SE1->E1_PREFIXO, Nil})
	AAdd(aTit, {"E1_NUM"    , SE1->E1_NUM    , Nil})
	AAdd(aTit, {"E1_PARCELA", SE1->E1_PARCELA, Nil})
	AAdd(aTit, {"E1_TIPO"   , SE1->E1_TIPO   , Nil})
	AAdd(aTit, {"E1_NATUREZ", SE1->E1_NATUREZ, Nil})
	AAdd(aTit, {"E1_CLIENTE", SE1->E1_CLIENTE, Nil})
	AAdd(aTit, {"E1_LOJA"   , SE1->E1_LOJA   , Nil})

	lMsErroAuto := .F.
	MsExecAuto({|x, y| FINA040(x, y)}, aTit, 5)

	If lMsErroAuto
		lRet := .F.
		aLog := GetAutoGRLog()
		For nI := 1 To Len(aLog)
			cErro += AllTrim(aLog[nI]) + " "
		Next nI
		If Empty(cErro)
			cErro := "falha na exclusão (FINA040)"
		EndIf

		//Titulo continua em aberto: devolve os campos alterados acima
		SE1->(DbGoTo(nRecSE1))
		If SE1->(!EoF()) .And. SE1->(!Deleted())
			RecLock("SE1", .F.)
				SE1->E1_LA     := cLAAnt
				SE1->E1_ORIGEM := cOrigAnt
			SE1->(MsUnlock())
		EndIf
	EndIf

	//Restaura as perguntas FIN040 do usuario
	For nI := 1 To Len(aVarTmp)
		SetMVValue("FIN040", "MV_PAR" + StrZero(nI, 2), aVarTmp[nI])
	Next nI

	//Restaura as perguntas da rotina chamadora
	For nI := 1 To Len(aParAnt)
		&("MV_PAR" + StrZero(nI, 2)) := aParAnt[nI]
	Next nI

Return lRet
