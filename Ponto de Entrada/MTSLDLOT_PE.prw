	
#Include 'Protheus.ch'

/*/{Protheus.doc} MTSLDLOT
    O Ponto de Entrada MTSLDLOT permite consultar os dados do produto com saldo por lote ou saldo por endereço.
    Ao avaliar se o produto possui saldo por lote (SB8), ou saldo por endereçamento
    
    @type  Ponto de Entrada
    @author Reinaldo Rabelo
    @since 15/04/2026
    
    @param  PARAMIXB ARRAY[8]
        
        Para Consulta por Lote
            PARAMIXB[1] Caracter    Codigo do Produto
            PARAMIXB[2] Caracter    Local
            PARAMIXB[3] Caracter    Lote de Controle -- B8_LOTECTL
            PARAMIXB[4] Caracter    Lote             -->B8_NUMLOTE
            PARAMIXB[5] <Vazio>
            PARAMIXB[6] <Vazio>
            PARAMIXB[7] Numerico    Saldo do Lote
            PARAMIXB[8] Logico      lConsulta - Indica se está em Consulta de Saldo(Não alterar esse parâmetro)
    
        Para Consulta Por Endereço
            PARAMIXB[1]	Caracter	Aliás da tabela (SBF)
            PARAMIXB[2]	Caracter	Código do Produto
            PARAMIXB[3]	Caracter	Lote
            PARAMIXB[4]	Caracter	Sub-lote
            PARAMIXB[5]	Caracter	Endereço
            PARAMIXB[6]	Caracter	Numero de série
            PARAMIXB[7]	Numérico	Empenho
            PARAMIXB[8]	Lógico	    .F. ("Não alterar esse parâmetro)	
    
    @return lRet -- Logico
        Se .T. o produto será utilizado. Caso o retorno seja .F. não vai utilizar o produto
    @see https://tdn.totvs.com/pages/releaseview.action?pageId=268803104
    O exemplo do Link pode conter erros

    /*/

 User Function MTSLDLOT()
Local cProduto := PARAMIXB[1]
Local cLote    := PARAMIXB[3]
Local lRet     := .T.

if FWIsInCallStack("U_ZPCPJ002") 

     lRet := ValSB8( cProduto ,cLote )
 
endif

Return lRet

/*/{Protheus.doc} ValSB8
    Valida o Saldo do Lote entra SB8 e D14
    @type  Static Function
    @author Reinaldo Rabelo
    @since 15/04/2026
    
    @param  Caracter    cB8Produto  -- Codigo do Produto
            Caracter    cB8Lote     -- Lote a Ser Valido
    @return Logico      .T. Lote Valido para consumo,.F. Lote não esta apto a uso
    
/*/

Static Function ValSB8(cB8Produto,cB8Lote)
Local cQuery     := ""
Local _cAliasSb8 := GetNextAlias()
Local _lRet      := .T.

Default cB8Produto := ""
Default cB8Lote    := ""

If !Empty(cB8Produto) .and. !Empty(cB8Lote)
    
    cQuery += " SELECT COUNT(B8_LOTECTL) as NUMLOTECTL "
    cQuery += " FROM ( "

    cQuery += "        SELECT SB8.B8_PRODUTO, SB8.B8_LOCAL, SB8.B8_LOTECTL, SB8.B8_DTVALID, "
    cQuery += "             SUM(((SB8.B8_SALDO) - (SB8.B8_EMPENHO) )) B8_SALDO,     "
    cQuery += "             SUM( (CASE  WHEN D14.D14_LOCAL = 'PRD' "
    cQuery += "                         THEN D14.D14_QTDEST-(D14.D14_QTDSPR+D14.D14_QTDEMP+D14.D14_QTDBLQ) "
    cQuery += "                         ELSE 0 END))  D14_PAGBF,  "
    cQuery += "             SUM( D14.D14_QTDEST-(D14.D14_QTDSPR+D14.D14_QTDEMP+D14.D14_QTDBLQ)) D14_QTDEST   "

    cQuery += "        FROM " + RetSqlName("SB8") + " SB8 "

    cQuery += "        LEFT JOIN " + RetSqlName("D14") + " D14 "
    cQuery += "          ON D14.D14_FILIAL  = '" + FwxFilial("D14") + "' "
    cQuery += "         AND D14.D14_PRODUT  = SB8.B8_PRODUTO "
    cQuery += "         AND D14.D14_LOCAL   = SB8.B8_LOCAL "
    cQuery += "         AND D14.D14_LOTECT  = SB8.B8_LOTECTL "
    cQuery += "         AND D14.D_E_L_E_T_  = ' ' "

    cQuery += "       WHERE SB8.B8_FILIAL   =  '" + FwxFilial("SB8") + "' "
    cQuery += "         AND SB8.B8_PRODUTO  =  '" + cB8Produto + "' "
    cQuery += "         AND SB8.B8_LOCAL    =  'PRD'   "
    cQuery += "         AND SB8.B8_LOTECTL  =  '" + cB8Lote + "' "
    cQuery += "         AND SB8.B8_DTVALID  >= '" + DToS(dDatabase) + "' " // Verifica se o Lote não esta Vencido
    cQuery += "         AND SB8.D_E_L_E_T_  =  ' '  "
    cQuery += "       GROUP BY SB8.B8_LOTECTL, SB8.B8_DTVALID, SB8.B8_PRODUTO, SB8.B8_LOCAL ) "
    cQuery += "WHERE D14_PAGBF > 0 "
    cQuery += "ORDER BY B8_DTVALID ASC, B8_LOTECTL "

    DbUseArea( .T., "TOPCONN", TcGenQry(,,cQuery), _cAliasSB8, .T., .T. )
    DbSelectArea(_cAliasSB8)
    
    IF (_cAliasSB8)->NUMLOTECTL > 0 
        _lRet := .T.
    Else
        _lRet := .F.
    EndIf

    If Select( _cAliasSB8 ) <> 0
        (_cAliasSB8)->(DbCloseArea())
	    Ferase(_cAliasSB8+GetDBExtension())
    Endif 
Else
    lRet := .F.
EndIf

Return _lRet
