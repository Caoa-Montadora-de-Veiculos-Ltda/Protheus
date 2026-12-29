#Include "TOTVS.ch"

/*/{Protheus.doc} F040ALT
Ponto de entrada para gravação de dados adicionais no contas a receber no momento da alteração (após o tudo ok).

@type       User Function
@author     Rafael Riego
@since      31/07/2025
@project    Fortbras
@history    Wandewrley  M Silva; 21/10/2026; chamado 000886
@history    26/11/2026; Joni; Chamado 001015 (EIC09-ID01219): sai o rastro P55 da carga em lote antiga (a F0121910 grava o seu).
@see     CAOA68.prw
/*/
User Function F040ALT()

    Local aArea     As Array
    Local lTemBord  As Logical //chamado 000886

    aArea       := GetArea()
    lTemBord    := .F.

    //Gravação de dados adicionais na Inclusão do Contas a Receber 
    If Findfunction("U_F0120301")
        U_F0120301()
    EndIf

	// SE2->E2_XPLACA ainda nao foi gravado: e a placa original do titulo.
	// Remove o controle Z02 vinculado ao recno do SE2 para o job POPUZ02 reprocessar.
	If !Empty(SE1->E1_XPLACA)
		z02FindDel(SE1->(RecNo()), SE1->E1_FILORIG)
	EndIf

    // Chamado 000926: nao sobrescreve cancelamento pendente/enviado
    // (02 = Dealer, 12 = manual via F040BLQ)
    If !Empty(SE1->E1_NUMBOR) .And. !(AllTrim(SE1->E1_INSTR1) $ "02|12")
        lTemBord := .T.
    EndIf	

    If lTemBord
        RecLock("SE1", .F.)
            SE1->E1_INSTR1 := '06' // 06 = Prorrogação de Vencimento
        SE1->(MsUnlock())
		U_C68UPZ20(SE1->E1_FILIAL, SE1->E1_PREFIXO, SE1->E1_NUM, SE1->E1_PARCELA, SE1->E1_TIPO, "06", "7")
        // Atualiza a tabela Z20 para status 7 (Aguardando Prorrogação)
    EndIf

Return Nil

//---------------------------------------------------------------------
/*/{Protheus.doc} z02FindDel
Localiza o registro na tabela Z02 e exclui o registro.
@author     Pedro Oliveira
@since      11/08/2026
@version    1.0 
/*/
//---------------------------------------------------------------------
Static Function z02FindDel(nRecSE1,cFilSE1)
	Local aArea := GetArea()
	Local cQuery := ""
	Local cAliasQry := ""
	cQuery := " SELECT R_E_C_N_O_ AS RECZ02 "
	cQuery += " FROM " + RetSqlName("Z02") + " "
	cQuery += " WHERE Z02_FILIAL = '" + xFilial("Z02") + "' "
	cQuery += " AND Z02_E1FORI = '" + cFilSE1 + "' "	
	cQuery += " AND Z02_RECSE1 = " + Str(nRecSE1)
	cAliasQry := MPSysOpenQuery(ChangeQuery(cQuery))
	While (cAliasQry)->(!Eof())
		Z02->(DbGoTo((cAliasQry)->RECZ02))
		RecLock("Z02", .F.)
			Z02->(DbDelete())
		Z02->(MsUnlock())
		(cAliasQry)->(DbSkip())		
	EndDo
	(cAliasQry)->(DbCloseArea())
	RestArea(aArea)
Return

