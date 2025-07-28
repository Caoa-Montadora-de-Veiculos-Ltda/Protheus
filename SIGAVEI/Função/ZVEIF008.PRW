#Include 'Protheus.ch'
#Include 'Topconn.ch'
#Include "TOTVS.CH"

 /*/{Protheus.doc} nomeFunction
(long_description)
@type  Function
@author user
@since 09/04/2025
@version version
@param param_name, param_type, param_descr
@return return_var, return_type, return_description
@example
(examples)
@see (links_or_references)
    /*/
User Function ZVEIF008()
	
	Local cAliasTRB	:= GetNextAlias()
	Local cData     := DtoS(Date()-30)

	cQuery := CRLF + " Select R_E_C_N_O_ AS RECNO, SZ1.* "
    cQuery += CRLF + " FROM " + RetSqlName("SZ1") + " SZ1 "
    cQuery += CRLF + " WHERE Z1_DTEXEC >=  '" + cData + "'  "
    cQuery += CRLF + "    AND Z1_STATUS = '1'                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                          "
    cQuery += CRLF + "    AND Z1_PEDAUT <> ' ' "
    cQuery += CRLF + "    AND Z1_PEDAUT NOT IN ( "
    cQuery += CRLF + "            SELECT VRJ_PEDCOM FROM " + RetSqlName("VRJ") + " VRJ "
    cQuery += CRLF + "            WHERE VRJ_PEDCOM <> ' ' "
    cQuery += CRLF + "            AND VRJ_DATDIG >= '" + cData + "' "
    cQuery += CRLF + "    ) "
    cQuery += CRLF + "ORDER BY Z1_PEDAUT "
	// Executa a consulta.
	DbUseArea( .T., "TOPCONN", TcGenQry(,,cQuery), cAliasTRB, .T., .T. )

	DbSelectArea(cAliasTRB)
    DbselectArea('SZ1')
    SZ1->(DbSetOrder(1))
	
    While (cAliasTRB)->(!Eof())
        Begin Transaction
            
            SZ1->(dbgoto((cAliasTRB)->RECNO))
            RecLock("SZ1", .F.)
            SZ1->Z1_STATUS := '0'
            SZ1->(MSUnlock())
        End Transaction
        (cAliasTRB)->(DbSkip())
	
    EndDo
    SZ1->(DbCloseArea())
	
    If Select((cAliasTRB)) <> 0
		((cAliasTRB))->(DbCloseArea())
		Ferase((cAliasTRB)+GetDBExtension())
	Endif 

Return()
