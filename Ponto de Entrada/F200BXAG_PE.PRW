#Include "Protheus.ch"

/*/{Protheus.doc} F200BXAG
    PE na Gravacao complementar dos dados da baixa aglutinada
    @type  Function
    @author user
    Edson Bella
    @since 03/02/2026
    @version version
    @param param_name, param_type, param_descr
    @return return_var, return_type, return_description
    @example
    (examples)
    @see (links_or_references)
/*/
User Function F200BXAG()

Local cAliasTrb := GetNextAlias()
Local cQuery    := ""

//Alteração o Historico
If Left(SE5->E5_HISTOR,16)=="Baixa Ret. CNAB." .And. SE5->E5_TIPODOC=="VL"

    cQuery:= "SELECT E1_XCONVEN"
    cQuery+= " FROM "+ RetSqlName("SE5") +" SE5"
    cQuery+= " INNER JOIN "+ RetSqlName("SE1") +" SE1"
    cQuery+= " ON E1_FILIAL='"+ xFilial("SE1")+"' AND E1_NUM=SE5.E5_NUMERO AND E1_PREFIXO=SE5.E5_PREFIXO AND E1_CLIENTE=SE5.E5_CLIFOR"
    cQuery+= " AND E1_LOJA=SE5.E5_LOJA AND E1_PARCELA=SE5.E5_PARCELA AND E5_TIPODOC='BA' AND SE1.D_E_L_E_T_=' '"
    cQuery+= " WHERE E5_FILIAL='"+ xFilial("SE5") + "' AND SUBSTR(E5_MSUIDT,1,10)='"+SUBSTR(SE5->E5_MSUIDT,1,10)+"' AND SUBSTR(E5_MSUIDT,18,15)='"+SUBSTR(SE5->E5_MSUIDT,18,15)+"' AND SE5.D_E_L_E_T_=' '"

    dbUseArea(.T.,"TOPCONN",TcGenQry(,,cQuery),cAliasTrb,.T.,.T.)

    (cAliasTrb)->(DbGoTop())

    SE5->(Reclock("SE5"))
    SE5->E5_HISTOR:= "RETORNO DE COBRANÇA CARTEIRA - "+(cAliasTrb)->E1_XCONVEN
    SE5->(MsUnLock())

    (cAliasTrb)->(DbCloseArea())

EndIf

Return
