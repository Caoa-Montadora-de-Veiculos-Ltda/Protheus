#INCLUDE "PROTHEUS.CH"

/*
=====================================================================================
Programa.:              WMSQYSEP
Autor....:              CAOA - Fagner Ferraz Barreto
Data.....:              22/08/22
Descricao / Objetivo:   Realiza a passagem dos dados do endereço de produção utilizado
                        no processo de emprestimo backflush          
=====================================================================================
*/
User Function WMSQYSEP()
 
    Local cArmazem  := PARAMIXB[1]
    Local cEndereco := PARAMIXB[2]
    Local cProduto  := PARAMIXB[3]
    Local cPrdOri   := PARAMIXB[4]
    Local cLoteCtl  := PARAMIXB[5]
    Local cNumLote  := PARAMIXB[6]
    //Local lCnsPkgFut:= PARAMIXB[7]
    Local cQuery    := ""
    Local cAliasD14 := ""
    Local aTamSX3   := TamSx3("D14_QTDEST")
    Local cEndPagto := SuperGetMV( "CMV_PCP199",,"") 
    Local cEndEmpre := SuperGetMV( "CMV_PCP103",,"BACKFLUSH")     

    IF !(FWIsInCallStack("U_ZPCPPAGEMP") .OR. FWIsInCallStack("U_ZPCPJ002") .or. FWIsInCallStack("WMSA150") )
    //If !FWIsInCallStack("U_ZPCPJ002")  //--Executa somente se a chamada for do Backflush Caoa
        cAliasD14 := 0 //--Grava alias como numerico para forçar o desvio na rotina padrão
        Return cAliasD14
    EndIf 
   
    If FWIsInCallStack("zProcEmpr")  // Somente quando é EMPRESTIMO de BackFlush
        cEndereco := cEndEmpre
    EndIf

    If FWIsInCallStack("zPagEmpres")  // Somente quando é PAGAMENTO de BackFlush
        cEndereco := cEndPagto
    EndIf

    cAliasD14 := GetNextAlias()

    cQuery :=         " SELECT DC3_ORDEM, D14_ENDER, D14_ESTFIS, D14_LOTECT, D14_NUMLOT, D14_DTVALD, D14_NUMSER, D14_QTDSPR, D14_IDUNIT, D14_CODUNI, BE_STATUS,
    cQuery +=  CRLF + "       ((D14_QTDEST+D14_QTDEPR)-(D14_QTDEMP+D14_QTDBLQ )) D14_QTDLIB,"
    cQuery +=  CRLF + "       (D14_QTDEST-(D14_QTDEMP+D14_QTDBLQ+D14_QTDSPR))  D14_SALDO"
    cQuery +=  CRLF + "   FROM "+RetSqlName("D14")+" D14"

    cQuery +=  CRLF + " INNER JOIN "+RetSqlName("DC3")+" DC3"
    cQuery +=  CRLF + "    ON DC3.DC3_FILIAL = '"+xFilial("DC3")+"'"
    cQuery +=  CRLF + "   AND DC3.DC3_LOCAL  = D14.D14_LOCAL"
    cQuery +=  CRLF + "   AND DC3.DC3_CODPRO = D14.D14_PRODUT"
    cQuery +=  CRLF + "   AND DC3.DC3_TPESTR = D14.D14_ESTFIS"
    cQuery +=  CRLF + "   AND DC3.D_E_L_E_T_ = ' '"

    cQuery +=  CRLF + " INNER JOIN "+RetSqlName("DC8")+" DC8"
    cQuery +=  CRLF + "    ON DC8.DC8_FILIAL = '"+xFilial("DC8")+"'"
    cQuery +=  CRLF + "   AND DC8.DC8_CODEST = D14.D14_ESTFIS"
    cQuery +=  CRLF + "   AND DC8.DC8_TPESTR = '7'" //--Filtra apenas estruturas de produção
    cQuery +=  CRLF + "   AND DC8.D_E_L_E_T_ = ' '"

    cQuery +=  CRLF + " INNER JOIN "+RetSqlName("SBE")+" SBE"
    cQuery +=  CRLF + "    ON SBE.BE_FILIAL  = '"+xFilial("SBE")+"'"
    cQuery +=  CRLF + "   AND SBE.BE_LOCAL   = D14.D14_LOCAL"
    cQuery +=  CRLF + "   AND SBE.BE_LOCALIZ = D14.D14_ENDER"
    cQuery +=  CRLF + "   AND SBE.D_E_L_E_T_ = ' '"

    cQuery +=  CRLF + " WHERE D14.D14_FILIAL = '"+xFilial("D14")+"'"
    cQuery +=  CRLF + "   AND D14.D14_LOCAL  = '"+cArmazem+"'"
    cQuery +=  CRLF + "   AND D14.D14_PRODUT = '"+cProduto+"'"
    cQuery +=  CRLF + "   AND D14.D14_PRDORI = '"+cPrdOri+"'"

    // Se foi informado endereço, lote e/ou sublote na inclusão do pedido
    If !Empty(cEndereco)
        cQuery +=  CRLF + "   AND D14.D14_ENDER  = '"+cEndereco+"'"
    EndIf

    If !Empty(cLoteCtl)
        cQuery +=  CRLF + "   AND D14.D14_LOTECT = '"+cLoteCtl+"'"
    EndIf

    If !Empty(cNumLote)
        cQuery +=  CRLF + "   AND D14.D14_NUMLOT = '"+cNumLote+"'"
    EndIf
    cQuery +=  CRLF + "   AND D14.D14_ESTFIS = '000007' "
    cQuery +=  CRLF + "   AND (D14.D14_QTDEST-(D14.D14_QTDEMP+D14.D14_QTDBLQ)) > 0"
    cQuery +=  CRLF + "   AND D14.D_E_L_E_T_ = ' '"

    cQuery := ChangeQuery(cQuery)

    DbUseArea(.T.,'TOPCONN',TcGenQry(,,cQuery),cAliasD14,.F.,.T.)

    // Ajustando o tamanho dos campos da query
    TcSetField(cAliasD14,'D14_DTVALD','D')
    TcSetField(cAliasD14,'D14_QTDLIB','N',aTamSX3[1],aTamSX3[2])
    TcSetField(cAliasD14,'D14_QTDSPR','N',aTamSX3[1],aTamSX3[2])
    TcSetField(cAliasD14,'D14_QTDPEM','N',aTamSX3[1],aTamSX3[2])
    TcSetField(cAliasD14,'D14_SALDO' ,'N',aTamSX3[1],aTamSX3[2])
    Sleep(5)
Return cAliasD14

/*
"AUTO285970                    "
"AUTO286024                    "
"AUTO286055                    "
"AUTO286057                    "
"AUTO285970                    "
"AUTO285970                    "



*/
