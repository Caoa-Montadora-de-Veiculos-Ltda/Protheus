#INCLUDE "Protheus.ch"
#Include "TOPCONN.CH"
#Include "TbiConn.ch"


//-----------------------------------------------------------------------------
/*/{Protheus.doc} FA040DEL
Ponto de Entrada na exclusão de Títulos a Receber (FINA040) para impedir
que usuários não autorizados excluam títulos com status "Aprovado".
A autorização é validada pelo grupo do usuário contra o parâmetro MV_COAWFMS.
@type User Function
@author Victor Ramon DV2
@since 22/11/2024
@version 1.0
@history 18/08/2025; Wanderley M Silva; Criação da trava de exclusão.
@return lRetorno, Logical, Retorna .T. para permitir a exclusão ou .F. para bloquear.
@history 26/11/2026; Joni; Chamado 001015 (EIC09-ID01219): sai o rastro P55 da carga em lote antiga (a F0121910 grava o seu).
@history 02/12/2026; Wanderley M Silva; Chamado 001021 - na exclusao a Z20 nao volta mais para 7/12: com remessa gerada mantem status e instrucao; sem remessa encerra (6).
@history 03/12/2026; Wanderley M Silva; Chamado 001021 - exclusao pelo Schedule de decurso de prazo (U_F0121307) grava historico proprio no log (consulta da FEBA).
/*/
//-----------------------------------------------------------------------------

User Function FA040DEL()

	Local lRET      := .T.
	Local cNF       := SE1->E1_NUM                 // PEGA A O NUMERO TITULO QUE ESTA SENDO EXCLUIDO
	Local cSer      := SE1->E1_PREFIXO             // PEGA SERIE
	Local cCodCli   := SE1->E1_CLIENTE             // PEGA CLIENTE
	Local cLoja     := SE1->E1_LOJA                // PEGA LOJA
	Local cParcela  := SE1->E1_PARCELA
	Local cTipo     := SE1->E1_TIPO
	Local cNome     := SE1->E1_NOMCLI
	Local nValor    := SE1->E1_VALOR
	Local cGrpMaster:= ""
	Local cCodUsr   := RetCodUsr()
	Local cNomUsr   := UsrRetName(cCodUsr)
	Local aGrpUser  := {}
	Local lPodeExc  := .F. // Inicia presumindo que não tem permissão
	Local ni        := 0
	Local aAreaSE2	:= SE2->(FWGetArea())
	Local cHistLog  := "Nota titulo a receber"

	Private lMsErroAuto := .F.

	// Garante que estamos no contexto da tabela SE1
	If Alias() == "SE1"	
		// 1. Valida se o título está com o status "Aprovado"
		If SE1->E1_XSTAPRO == "A"
			
			// 2. Busca o parâmetro com os grupos mestres
			cGrpMaster  := SuperGetMV("COA_WFMSTR",, "")
			
			// 3. Busca TODOS os grupos aos quais o usuário logado pertence
			aGrpUser := UsrRetGrp(cNomUsr, cCodUsr)
			
			// 4. Verifica se PELO MENOS UM dos grupos do usuário está na lista de permissão
			For ni := 1 To Len(aGrpUser)
				If AllTrim(aGrpUser[ni]) $ cGrpMaster
					lPodeExc := .T.
					Exit // Encontrou um grupo válido, pode parar de procurar
				Endif
			Next ni
			
			// 5. Se, após verificar todos os grupos, não encontrou permissão, bloqueia.
			If !lPodeExc
				FWAlertWarning("Usuário não pertence a um grupo com permissão para excluir títulos já aprovados.", "Exclusão Bloqueada")
				lRet := .F.
			EndIf
		EndIf
	EndIf


	If lRet
		// Atualiza o controle na Z20 e SE1 referente ao cancelamento/exclusão
		//Chamado 000926
		fAtuCancZ20(SE1->E1_FILIAL, SE1->E1_PREFIXO, SE1->E1_NUM, SE1->E1_PARCELA, SE1->E1_TIPO)

		cCGC  := Posicione("SA1",1,xFilial("SA1")+cCodCli+cLoja,"A1_CGC")

		oLog     := EVS_LOG_GENERICO():New()
		// Chamado 001021 - exclusao por decurso de prazo (U_F0121307): historico com o prazo aplicado, lido pela consulta da FEBA
		If FwIsInCallStack("U_F0121307")
			cHistLog := "Decurso de prazo (" + cValToChar(IIf(Type("nFebaPrz") == "N", nFebaPrz, 0)) + " dias) - U_F0121307" + IIf(IsBlind(), " - auto.job", "")
		EndIf
		oLog:AddLog("SE1", SE1->(RECNO()), "CONTAS A RECEBER", cNF,cSer,cCodCli,cLoja,cNome,nValor,cParcela,cTipo,"EXCLUSAO", cHistLog,cCGC)
		FREEOBJ( oLog )

		//Deleta também o titulo a pagar gerado por permuta, mesma tratativa para quando cancela a baixa
		lRet := DelAp(SE1->(E1_PREFIXO+E1_NUM+E1_PARCELA+E1_TIPO))
		If lRet
			MsgInfo("Título a pagar gerado pelo contas a receber, também foi excluido!")
		Else	
			lRet := .T.
		EndIf
	EndIf

	FWRestArea(aAreaSE2)

Return lRET
/*/{Protheus.doc} DelAp
	Funcao para Deletar o titulo a pagar gerado pelo contas a receber
@author  Ronaldo Dantas
@since   18/09/2025
@param   cChaveSE1 ,caracter com a chave do titulo a receber
/*/
Static Function DelAp(cChaveSE1)

    Local aArea     As Array
    Local aArray    As Array
	Local cAlias	As Character
    Local cQuery 	As Character
    Local lRet 		As Logical

    Private lMsErroAuto := .F.

    aArea   := FwGetArea()

    cQuery  := "SELECT R_E_C_N_O_ E2_RECNO FROM " + RetSqlName("SE2") + " "
    cQuery  += "WHERE D_E_L_E_T_ = ' ' AND E2_XCR = '" + cChaveSE1 + "'"

	cAlias	:= MPSysOpenQuery(ChangeQuery(cQuery))

	If (lRet := (cAlias)->(!Eof()))

        SE2->(DbGoTo((cAlias)->E2_RECNO))

		aArray  :=  {   { "E2_PREFIXO"  , SE2->E2_PREFIXO   , NIL   },  ;
		                { "E2_NUM"      , SE2->E2_NUM       , NIL   }   }


        lMsErroAuto := .F.

        MsExecAuto({ |x,y,z| FINA050(x,y,z)}, aArray,, 5)

        If !(lRet := !lMsErroAuto)
            MostraErro()
        EndIf

	EndIf

    (cAlias)->(DbCloseArea())

    FwRestArea(aArea)
	

Return lRet

//-------------------------------------------------------------------------------
/*/{Protheus.doc} fAtuCancZ20
Atualiza o status na Z20 e a instrução na SE1 ao realizar o cancelamento/exclusão.
@type Static Function
@author Wanderley M Silva
@since 03/11/2026
@history 02/12/2026; Wanderley M Silva; Chamado 001021 - titulo excluido nao volta para o job (a query exige a SE1 ativa), entao status 7 deixava a Z20 rosa para sempre. Remessa gerada (status 3 em diante): mantem status e instrucao (02 do DealerNet e usada na regra D7 do FEBARECO); sem remessa (1/2): encerra (6).
/*/
//-------------------------------------------------------------------------------
Static Function fAtuCancZ20(cFilTit, cPref, cNum, cParc, cTipo )
	Local cAliasZ20 := GetNextAlias()
	Local cQuery    := ""
	Local aAreaZ20  := Z20->(FWGetArea())
	Local cStAnt    := ""

	// Garante a gravação imediata da instrução 02 (Cancelamento/Baixa) no título principal
	RecLock("SE1", .F.)
		SE1->E1_INSTR1 := "12"
	SE1->(MsUnlock())

	If Select("Z20") == 0
		ChkFile("Z20")
	EndIf

	cQuery := "SELECT R_E_C_N_O_ AS RECZ20 FROM " + RetSqlName("Z20") + " "
	cQuery += " WHERE D_E_L_E_T_ = ' ' "
	cQuery += "   AND Z20_FILIAL = '" + cFilTit + "' "
	cQuery += "   AND Z20_PREFIX = '" + cPref + "' "
	cQuery += "   AND Z20_TITULO = '" + cNum + "' "
	cQuery += "   AND Z20_PARCEL = '" + cParc + "' "
	cQuery += "   AND Z20_TIPO   = '" + cTipo + "' "

	cQuery := ChangeQuery(cQuery)
	MPSysOpenQuery(cQuery, cAliasZ20)

	While (cAliasZ20)->(!EoF())
		Z20->(DbGoTo((cAliasZ20)->RECZ20))
		If Z20->(!EoF())
			//Chamado 001021 - remessa gerada (3 em diante) mantem status e instrucao; sem remessa (1/2) encerra
			cStAnt := AllTrim(Z20->Z20_STATUS)
			RecLock("Z20", .F.)
				If Empty(cStAnt) .Or. cStAnt $ "1|2"
					Z20->Z20_STATUS := "6"
				EndIf
				Z20->Z20_LOG    := AllTrim(Z20->Z20_LOG) + CRLF + "Cancelado/Excluído via FINA040 em " + DtoC(Date()) + " " + Time() + ;
					" - status " + IIf(AllTrim(Z20->Z20_STATUS) == cStAnt, cStAnt + " mantido", cStAnt + " -> " + AllTrim(Z20->Z20_STATUS))
			Z20->(MsUnlock())
		EndIf
		(cAliasZ20)->(DbSkip())
	EndDo

	(cAliasZ20)->(DbCloseArea())
	FWRestArea(aAreaZ20)

Return Nil
