#Include "Protheus.ch"
#Include "Topconn.ch"
#Include "Totvs.ch"

/*
=====================================================================================
Programa.:              ZFISR019
Autor....:              CAOA - Sandro Ferreira
Data.....:              13/08/2024
Descricao / Objetivo:   Relatório de Cabeçalho NF de Saída
Doc. Origem:            
Solicitante:            Micaellen Pereira Leal.
Uso......:              
Obs......:
=====================================================================================
*/

User Function ZFISR019()
    
	Local	aArea 		:= FwGetArea()
	Local	aPergs		:= {}
	Local	dDtEmiss	:= Ctod(Space(8)) 
    Local	cNumNF		:= Space(TamSX3('F3_NFISCAL')[1]) 
    Local	cSerieNF	:= Space(TamSX3('F3_SERIE')[1])
	Local 	cCli        := Space(TamSX3('A1_COD')[1])
//  Local 	cPedido		:= Space(TamSX3('C6_NUM')[1])
	
    Private cTabela     := GetNextAlias()
    Private cAliasTMP   := GetNextAlias()

    aAdd(aPergs, {1,"Emissao De"      ,dDtEmiss	,/*Pict*/ ,/*Valid*/	       ,/*F3*/   ,/*When*/ ,50 ,.F.}) //MV_PAR01
	aAdd(aPergs, {1,"Emissao Ate"     ,dDtEmiss	,/*Pict*/ ,MV_PAR02 > MV_PAR01 ,/*F3*/   ,/*When*/ ,50 ,.F.}) //MV_PAR02
	aAdd(aPergs, {1,"Nota Fiscal De"  ,cNumNF	,/*Pict*/ ,/*Valid*/	       ,"SF2"	 ,/*When*/ ,50 ,.F.}) //MV_PAR03
	aAdd(aPergs, {1,"Nota Fiscal Ate" ,cNumNF	,/*Pict*/ ,/*Valid*/	       ,"SF2"	 ,/*When*/ ,50 ,.F.}) //MV_PAR04
    aAdd(aPergs, {1,"Serie"			  ,cSerieNF	,/*Pict*/ ,/*Valid*/	       ,"_SF1SE" ,/*When*/ ,50 ,.F.}) //MV_PAR05
    aAdd(aPergs, {1,"Cliente De"	  ,cCli	    ,/*Pict*/ ,/*Valid*/	       ,"SA1"	 ,/*When*/ ,50 ,.F.}) //MV_PAR06
	aAdd(aPergs, {1,"Cliente Ate"	  ,cCli	    ,/*Pict*/ ,/*Valid*/	       ,"SA1"	 ,/*When*/ ,50 ,.F.}) //MV_PAR07
//  aAdd(aPergs, {1,"Pedido De"		  ,cPedido	,/*Pict*/ ,/*Valid*/	       ,"SC6"	 ,/*When*/ ,50 ,.F.}) //MV_PAR08
//  aAdd(aPergs, {1,"Pedido Ate"	  ,cPedido	,/*Pict*/ ,/*Valid*/	       ,"SC6"	 ,/*When*/ ,50 ,.F.}) //MV_PAR09

	If ParamBox(aPergs, "Informe os parâmetros para Nota Fiscal de saída", , , , , , , , , .T., .T.)
		 Processa({|| fGeraExce()})
	EndIf

	FWRestArea(aArea)
Return



/*/{Protheus.doc} fGeraExce
Criacao do arquivo Excel na funcao ZFISR019
@author sandro Ferreira
@since 13/08/2024
@version 1.0
@type function
/*/
 
Static Function fGeraExce()
    Local cQryDad  := ""
    Local oFWMsExcel
    Local oExcel
    Local cArquivo   := GetTempPath() + "ZFISR019.xml"
    Local cWorkSheet := "Notas Fiscais de Saida"
    Local cWorkSh    := "Notas Fiscais de Saida Canceladas"
    Local cTitulo    := "Notas Fiscais de Saida"
    Local cTitul     := "Notas Fiscais de Saida Canceladas"
    Local cCGC  	 := ''  
    Local cCodigo	 := ''    
    Local cLoja 	 := ''
    Local cCliFor	 := ''
    Local cInsc 	 := ''    
 
    Local nAtual := 0
    Local nTotal := 0
    Private QRY_DAD   := GetNextAlias()

    If Select(QRY_DAD) > 0
		(QRY_DAD)->(DbCloseArea())
	EndIf
     
    //Montando consulta de dados

    cQryDad := " "                                                              + CRLF
    cQryDad += " WITH SF3VALORES AS ( "                                         + CRLF    
    cQryDad += " SELECT "                                                       + CRLF
    cQryDad += "     SF3.F3_NFISCAL		AS NOTA_FISCAL "                        + CRLF   
    cQryDad += "       	 , SF3.F3_SERIE			AS SERIE  "                     + CRLF
    cQryDad += "      	 , SF3.F3_CLIEFOR		AS CODIGO"                      + CRLF
    cQryDad += "      	 , SF3.F3_LOJA			AS LOJA"                        + CRLF
    cQryDad += "     	 , SF3.F3_TIPO       	AS TIPO"                        + CRLF
    cQryDad += " 		 , SUM(SF3.F3_VALCONT)  AS VALOR_CONTABIL"              + CRLF
    cQryDad += "         , SUM(SF3.F3_BASEICM)  AS BASE_ICMS"                   + CRLF
    cQryDad += "         , SUM(SF3.F3_VALICM)   AS VAL_ICMS"                    + CRLF
    cQryDad += "         , SUM(SF3.F3_ISENICM)  AS ICMS_ISENTO"                 + CRLF
    cQryDad += "         , SUM(SF3.F3_OUTRICM)  AS ICMS_OUTROS"                 + CRLF
    cQryDad += "         , SUM(SF3.F3_ICMSDIF)  AS ICMS_DIFAL"                  + CRLF
    cQryDad += "         , SUM(SF3.F3_BASERET)  AS BASE_SUBST"                  + CRLF
    cQryDad += "         , SUM(SF3.F3_ICMSRET)  AS VALOR_SUBST"                 + CRLF
    cQryDad += "         , SUM(SF3.F3_BASEIPI)  AS BASE_IPI"                    + CRLF
    cQryDad += "     , CASE  WHEN SUM(SF3.F3_VALIPI) < 3"                       + CRLF
    cQryDad += "               THEN 0"                                          + CRLF 
    cQryDad += "            ELSE SUM(SF3.F3_VALIPI)"                            + CRLF 
    cQryDad += "      END VAL_IP"                                               + CRLF 
    cQryDad += "     , SUM(SF3.F3_ISENIPI)  AS IPI_ISENTO"                      + CRLF 
    cQryDad += "     , SUM(SF3.F3_OUTRIPI)  AS IPI_OUTROS"                      + CRLF 
    cQryDad += "     , SUM(SF3.F3_DESPESA)  AS OUTRAS_DESPESAS"                 + CRLF 
    cQryDad += "     , SUM(SF3.F3_VALOBSE)  AS DESCONTO"                        + CRLF 
    cQryDad += "     , SUM(SF3.F3_BASIMP6)  AS BASE_PIS"                        + CRLF 
    cQryDad += "     , SUM(SF3.F3_VALIMP6)  AS VALOR_IPI"                       + CRLF 
    cQryDad += "     , SUM(SF3.F3_BASIMP5)  AS BASE_COF"                        + CRLF 
    cQryDad += "     , CASE  WHEN SUM(SF3.F3_VALIMP5) < 3"                      + CRLF  
    cQryDad += "                         THEN 0"                                + CRLF 
    cQryDad += "                         ELSE SUM(SF3.F3_VALIMP5)"              + CRLF  
    cQryDad += "                     END VALOR_COF"                             + CRLF  
    cQryDad += "             , SUM(SF3.F3_BASEPS3)  AS PIS_ST_ZFM"              + CRLF 
    cQryDad += "             , SUM(SF3.F3_VALPS3)   AS VAL_PISSTZFM"            + CRLF 
    cQryDad += "             , SUM(SF3.F3_BASECF3)  AS COF_ST_ZFM"              + CRLF 
    cQryDad += "             , SUM(SF3.F3_VALCF3)   AS VAL_COFST_ZFM"           + CRLF 
    cQryDad += "             , MAX(SF3.F3_DTCANC)   AS DTCANC"                  + CRLF 
    cQryDad += "             , MIN(SF3.R_E_C_N_O_)  AS NREGSF3"                 + CRLF 
    cQryDad += "             , MIN(SF2.R_E_C_N_O_)  AS NREGSF2"                 + CRLF 
    cQryDad += "  	FROM " + RetSQLName('SF3') + " SF3"                         + CRLF 
    cQryDad += "      INNER JOIN " + RetSQLName('SF2') + " SF2 "                + CRLF 
    cQryDad += "  	    ON SF2.F2_FILIAL   = '" + FWxFilial('SF2') + "' "       + CRLF 
    cQryDad += "  	    AND SF2.F2_DOC     = SF3.F3_NFISCAL"                    + CRLF 
    cQryDad += "  	    AND SF2.F2_SERIE   = SF3.F3_SERIE"                      + CRLF  
    cQryDad += "  		AND SF2.F2_CLIENTE = SF3.F3_CLIEFOR"                    + CRLF  
    cQryDad += "  		AND SF2.F2_LOJA    = SF3.F3_LOJA "                      + CRLF 
    cQryDad += "  		AND SF2.F2_EMISSAO BETWEEN  '" + DtoS(MV_PAR01) + "' AND '" + DtoS(MV_PAR02) + "'"       + CRLF 
    cQryDad += "      WHERE SF3.D_E_L_E_T_ 		= ' ' "                         + CRLF 
    cQryDad += "  		AND SF3.F3_FILIAL       = '" + FWxFilial('SF3') + "' "  + CRLF 
    cQryDad += "          AND SF3.F3_CLIEFOR   BETWEEN  '" + MV_PAR06 + "' AND '" + MV_PAR07 + "'"               + CRLF
    cQryDad += "          AND SF3.F3_NFISCAL   BETWEEN  '" + MV_PAR03 + "' AND '" + MV_PAR04 + "'"               + CRLF 
    cQryDad += "  		AND ("                                                  + CRLF  
    cQryDad += "  		        SF3.F3_EMISSAO  BETWEEN '" + DtoS(MV_PAR01) + "' AND '" + DtoS(MV_PAR02) + "'"   + CRLF   
    cQryDad += "  		    OR  SF3.F3_DTCANC   BETWEEN '" + DtoS(MV_PAR01) + "' AND '" + DtoS(MV_PAR02) + "'"   + CRLF 
    cQryDad += "  		    ) "                                                 + CRLF 
    cQryDad += "       GROUP BY SF3.F3_NFISCAL, SF3.F3_SERIE, SF3.F3_CLIEFOR, SF3.F3_LOJA, SF3.F3_TIPO"          + CRLF 
    cQryDad += "      	ORDER BY DTCANC"                                        + CRLF 
    cQryDad += "     						) "                                 + CRLF     
    cQryDad += "      	SELECT SF3VALORES.*"                                    + CRLF  
    cQryDad += "      	       ,SA1.R_E_C_N_O_ NREGSA1"                         + CRLF 
    cQryDad += "  	    FROM SF3VALORES"                                        + CRLF  
    cQryDad += "  	    LEFT JOIN " + RetSQLName('SA1') + " SA1"                + CRLF  
    cQryDad += "  	        ON 	SA1.A1_FILIAL  = '" + FWxFilial('SA1') + "'"    + CRLF  
    cQryDad += "  	        AND SA1.A1_COD     = SF3VALORES.CODIGO "            + CRLF 
    cQryDad += "  	        AND SA1.A1_LOJA    = SF3VALORES.LOJA"               + CRLF  
    cQryDad += "  	        AND SA1.D_E_L_E_T_ = ' ' "                          + CRLF 

    //Executando consulta e setando o total da regua
     DbUseArea( .T., "TOPCONN", TcGenQry(,,cQryDad), QRY_DAD, .T., .T. )
    DbSelectArea(QRY_DAD)
     
    //Cria a planilha do excel
   // If MV_PAR08 == 1
        oFWMsExcel := FWMSExcel():New()
    //ElseIf MV_PAR06 == 2
    //    oFWMsExcel := FWMSExcelXLSX():New()
    //EndIf
     
    //Criando a aba da planilha
    oFWMsExcel:AddworkSheet(cWorkSheet)
     
    //Criando a Tabela e as colunas
    oFWMsExcel:AddTable(cWorkSheet, cTitulo)
	oFWMsExcel:AddColumn(cWorkSheet, cTitulo, "CNPJ", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSheet, cTitulo, "INS_EST", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSheet, cTitulo, "CODIGO", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSheet, cTitulo, "LOJA", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSheet, cTitulo, "CLIENTE", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSheet, cTitulo, "ESTADO", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSheet, cTitulo, "NOTA_FISCAL", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSheet, cTitulo, "SERIE", 1, 1, .F.)
    oFWMSExcel:AddColumn(cWorkSheet, cTitulo, "TIPO", 1, 1, .F.)
    oFWMSExcel:AddColumn(cWorksheet, cTitulo, "FORMULARIO", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSheet, cTitulo, "ESPECIE", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSheet, cTitulo, "CFOP", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSheet, cTitulo, "DT_ENTRADA", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSheet, cTitulo, "DATA LANCAMENTO", 1, 1, .F.)
    oFWMSExcel:AddColumn(cWorkSheet, cTitulo, "VALOR_ITENS", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSheet, cTitulo, "VALOR_CONTABIL", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSheet, cTitulo, "BASE_ICMS", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSheet, cTitulo, "VAL_ICMS", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSheet, cTitulo, "ICMS_ISENTO", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSheet, cTitulo, "ICMS_OUTROS", 1, 1, .F.)
    oFWMsExcel:AddColumn(cWorkSheet, cTitulo, "ICMS_DIFAL", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSheet, cTitulo, "BASE_SUBST ", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSheet, cTitulo, " VALOR_SUBST", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSheet, cTitulo, "BASE_IPI ", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSheet, cTitulo, "VAL_IPI ", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSheet, cTitulo, "IPI_ISENTO ", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSheet, cTitulo, "IPI_OUTROS ", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSheet, cTitulo, " OUTRAS_DESPESAS", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSheet, cTitulo, " DESCONTO", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSheet, cTitulo, "BASE_PIS ", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSheet, cTitulo, "VALOR_PIS ", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSheet, cTitulo, "BASE_COF ", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSheet, cTitulo, "VALOR_COF ", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSheet, cTitulo, "CHAVE ", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSheet, cTitulo, "PIS_ST_ZFM ", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSheet, cTitulo, "VAL_PISSTZFM ", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSheet, cTitulo, " COF_ST_ZFM", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSheet, cTitulo, "VAL_COFST_ZFM ", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSheet, cTitulo, " OBSERVACAO", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSheet, cTitulo, "USERINC ", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSheet, cTitulo, "USERALT ", 1, 1, .F.) 
     
    //Definindo o tamanho da regua
    Count To nTotal
    ProcRegua(nTotal)
    (QRY_DAD)->(DbGoTop())
     
    //Percorrendo os dados da query
    While !(QRY_DAD)->(EoF())
         
        //Incrementando a regua
   
        IncProc("Adicionando registro " + cValToChar(nAtual) + " de " + cValToChar(nTotal) + "...")
        IF Empty((QRY_DAD)->DTCANC) 
         nAtual++

        // TRATAMENTO PARA BUSCAR O LOG DO USUÁRIO.
        // F2_FILIAL + F2_DOC + F2_SERIE + F2_CLIENTE + F2_LOJA + F2_FORMUL + F2_TIPO
        cKey := (QRY_DAD)->FILIAL + (QRY_DAD)->NOTA_FISCAL + (QRY_DAD)->SERIE + (QRY_DAD)->CODIGO + (QRY_DAD)->LOJA + (QRY_DAD)->FORMULARIO + (QRY_DAD)->TIPO
        aLog := ConvUsr( cKey )
        cLogInc := aLog[1]
        cLogAlt := aLog[2]

        SA2->( DbSetOrder(1) ) // A2_FILIAL+A2_COD+A2_LOJA

        If (QRY_DAD)->TIPO $ "B|D" // Benefeciamento ou devolução
            If SA2->(DbSeek( xFilial("SA2") + (QRY_DAD)->CODIGO + (QRY_DAD)->LOJA ))
                cCliFor	:= SA2->A2_NOME
                cCGC	:= SA2->A2_CGC 
                cCodigo := SA2->A2_COD  
                cLoja   := SA2->A2_LOJA                                      
                cInsc   := SA2->A2_INSCR
            EndIf
        Else
                cCliFor	:= (QRY_DAD)->FORNECEDOR
                cCGC	:= (QRY_DAD)->CNPJ
                cCodigo := (QRY_DAD)->CODIGO  
                cLoja   := (QRY_DAD)->LOJA
                cInsc   := (QRY_DAD)->INS_EST                    
        EndIf 

        //Adicionando uma nova linha
       oFWMsExcel:AddRow(cWorkSheet, cTitulo, {;
                     cCGC     ,;
                     cInsc    ,;
                     cCodigo  ,;
                     cLoja    ,;
                     cCliFor  ,;
                     (QRY_DAD)->ESTADO  ,;
                     (QRY_DAD)->NOTA_FISCAL  ,;
                     (QRY_DAD)->SERIE  ,;
                     (QRY_DAD)->TIPO ,;
                     (QRY_DAD)->FORMULARIO   ,;
                     (QRY_DAD)->ESPECIE  ,;
                     (QRY_DAD)->CFOP  ,;
                     (QRY_DAD)->DT_ENTRADA  ,;
                     (QRY_DAD)->DT_LANC  ,;
                     (QRY_DAD)->VALOR_ITENS  ,;
                     (QRY_DAD)->VALOR_CONTABIL  ,;
                     (QRY_DAD)->BASE_ICMS  ,;
                     (QRY_DAD)->VAL_ICMS  ,;					
                     (QRY_DAD)->ICMS_ISENTO  ,;
                     (QRY_DAD)->ICMS_OUTROS  ,;
                     (QRY_DAD)->ICMS_DIFAL   ,;
                     (QRY_DAD)->BASE_SUBST  ,;
                     (QRY_DAD)->VALOR_SUBST  ,;
                     (QRY_DAD)->BASE_IPI  ,;
                     (QRY_DAD)->VAL_IPI  ,;
                     (QRY_DAD)->IPI_ISENTO  ,;					
                     (QRY_DAD)->IPI_OUTROS  ,;
                     (QRY_DAD)->OUTRAS_DESPESAS  ,;
                     (QRY_DAD)->DESCONTO  ,;
                     (QRY_DAD)->BASE_PIS  ,;					
                     (QRY_DAD)->VALOR_PIS  ,;
                     (QRY_DAD)->BASE_COF  ,;
                     (QRY_DAD)->VALOR_COF  ,;
                     (QRY_DAD)->CHAVE  ,;					
                     (QRY_DAD)->PIS_ST_ZFM  ,;
                     (QRY_DAD)->VAL_PISSTZFM  ,;
                     (QRY_DAD)->COF_ST_ZFM  ,;
                     (QRY_DAD)->VAL_COFST_ZFM  ,;					
                     (QRY_DAD)->OBSERVACAO  ,;
                     cLogInc  ,;
                     cLogAlt   })
        ENDIF
        (QRY_DAD)->(DbSkip())
    EndDo
    //nf canceladas
     //Criando a aba da planilha
    oFWMsExcel:AddworkSheet(cWorkSh)
     
    //Criando a Tabela e as colunas
   oFWMsExcel:AddTable(cWorkSh, cTitul)
	oFWMsExcel:AddColumn(cWorkSh, cTitul, "CNPJ", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSh, cTitul, "INS_EST", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSh, cTitul, "CODIGO", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSh, cTitul, "LOJA", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSh, cTitul, "CLIENTE", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSh, cTitul, "ESTADO", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSh, cTitul, "NOTA_FISCAL", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSh, cTitul, "SERIE", 1, 1, .F.)
    oFWMSExcel:AddColumn(cWorkSh, cTitul, "TIPO", 1, 1, .F.)
    oFWMSExcel:AddColumn(cWorksh, cTitul, "FORMULARIO", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSh, cTitul, "ESPECIE", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSh, cTitul, "CFOP", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSh, cTitul, "DT_ENTRADA", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSh, cTitul, "DATA CANCELAMENTO", 1, 1, .F.)
    oFWMSExcel:AddColumn(cWorkSh, cTitul, "VALOR_ITENS", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSh, cTitul, "VALOR_CONTABIL", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSh, cTitul, "BASE_ICMS", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSh, cTitul, "VAL_ICMS", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSh, cTitul, "ICMS_ISENTO", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSh, cTitul, "ICMS_OUTROS", 1, 1, .F.)
    oFWMsExcel:AddColumn(cWorkSh, cTitul, "ICMS_DIFAL", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSh, cTitul, "BASE_SUBST ", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSh, cTitul, " VALOR_SUBST", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSh, cTitul, "BASE_IPI ", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSh, cTitul, "VAL_IPI ", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSh, cTitul, "IPI_ISENTO ", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSh, cTitul, "IPI_OUTROS ", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSh, cTitul, " OUTRAS_DESPESAS", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSh, cTitul, " DESCONTO", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSh, cTitul, "BASE_PIS ", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSh, cTitul, "VALOR_PIS ", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSh, cTitul, "BASE_COF ", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSh, cTitul, "VALOR_COF ", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSh, cTitul, "CHAVE ", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSh, cTitul, "PIS_ST_ZFM ", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSh, cTitul, "VAL_PISSTZFM ", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSh, cTitul, " COF_ST_ZFM", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSh, cTitul, "VAL_COFST_ZFM ", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSh, cTitul, " OBSERVACAO", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSh, cTitul, "USERINC ", 1, 1, .F.)
	oFWMsExcel:AddColumn(cWorkSh, cTitul, "USERALT ", 1, 1, .F.) 
     
    //Definindo o tamanho da regua
    //Count To nTotal
    //ProcRegua(nTotal)
    (QRY_DAD)->(DbGoTop())
     
    //Percorrendo os dados da query
    While !(QRY_DAD)->(EoF())
         
        //Incrementando a regua
             IncProc("Adicionando registro " + cValToChar(nAtual) + " de " + cValToChar(nTotal) + "...")
        IF !Empty((QRY_DAD)->F3_DTCANC) 
         nAtual++

        // TRATAMENTO PARA BUSCAR O LOG DO USUÁRIO.
        // F2_FILIAL + F2_DOC + F2_SERIE + F2_CLIENTE + F2_LOJA + F2_FORMUL + F2_TIPO
        cKey := (QRY_DAD)->FILIAL + (QRY_DAD)->NOTA_FISCAL + (QRY_DAD)->SERIE + (QRY_DAD)->CODIGO + (QRY_DAD)->LOJA + (QRY_DAD)->FORMULARIO + (QRY_DAD)->TIPO
        aLog := ConvUsr( cKey )
        cLogInc := aLog[1]
        cLogAlt := aLog[2]

        //Adicionando uma nova linha
       oFWMsExcel:AddRow(cWorkSh, cTitul, {;
                     (QRY_DAD)->CNPJ  ,;
                     (QRY_DAD)->INS_EST  ,;
                     (QRY_DAD)->CODIGO  ,;
                     (QRY_DAD)->LOJA  ,;
                     (QRY_DAD)->FORNECEDOR  ,;
                     (QRY_DAD)->ESTADO  ,;
                     (QRY_DAD)->NOTA_FISCAL  ,;
                     (QRY_DAD)->SERIE  ,;
                     (QRY_DAD)->TIPO ,;
                     (QRY_DAD)->FORMULARIO   ,;
                     (QRY_DAD)->ESPECIE  ,;
                     (QRY_DAD)->CFOP  ,;
                     (QRY_DAD)->DT_ENTRADA  ,;
                     (QRY_DAD)->DT_LANC  ,;
                     (QRY_DAD)->VALOR_ITENS  ,;
                     (QRY_DAD)->VALOR_CONTABIL  ,;
                     (QRY_DAD)->BASE_ICMS  ,;
                     (QRY_DAD)->VAL_ICMS  ,;					
                     (QRY_DAD)->ICMS_ISENTO  ,;
                     (QRY_DAD)->ICMS_OUTROS  ,;
                     (QRY_DAD)->ICMS_DIFAL   ,;
                     (QRY_DAD)->BASE_SUBST  ,;
                     (QRY_DAD)->VALOR_SUBST  ,;
                     (QRY_DAD)->BASE_IPI  ,;
                     (QRY_DAD)->VAL_IPI  ,;
                     (QRY_DAD)->IPI_ISENTO  ,;					
                     (QRY_DAD)->IPI_OUTROS  ,;
                     (QRY_DAD)->OUTRAS_DESPESAS  ,;
                     (QRY_DAD)->DESCONTO  ,;
                     (QRY_DAD)->BASE_PIS  ,;					
                     (QRY_DAD)->VALOR_PIS  ,;
                     (QRY_DAD)->BASE_COF  ,;
                     (QRY_DAD)->VALOR_COF  ,;
                     (QRY_DAD)->CHAVE  ,;					
                     (QRY_DAD)->PIS_ST_ZFM  ,;
                     (QRY_DAD)->VAL_PISSTZFM  ,;
                     (QRY_DAD)->COF_ST_ZFM  ,;
                     (QRY_DAD)->VAL_COFST_ZFM  ,;					
                     (QRY_DAD)->OBSERVACAO  ,;
                     cLogInc  ,;
                     cLogAlt   })
        ENDIF
        (QRY_DAD)->(DbSkip())
    EndDo
   
    (QRY_DAD)->(DbCloseArea())




    //Ativando o arquivo e gerando o xml
    oFWMsExcel:Activate()
    oFWMsExcel:GetXMLFile(cArquivo)
     
    //Abrindo o excel e abrindo o arquivo xml
    oExcel := MsExcel():New()
    oExcel:WorkBooks:Open(cArquivo)
    oExcel:SetVisible(.T.)
    oExcel:Destroy()
     
Return

/*/{Protheus.doc} ConvUsr
    Função para conversão dos campos F2_USERLGI e F2_USERLGA
    @type  Function
    @author Victor G. Matos
    @since 05/09/2024
    @version 1.0
    @param cUser, Caractere, Usuário
    @param cTipo, Caractere, Tipo 'I' (inclusão), ou 'A' (Alteração)
    @return cRet, Caractere, Nome do usuário registrado
    @example
    (examples)
    @see (links_or_references)
/*/

Static Function ConvUsr( cKey )
    
Local aRet := {}

    DbSelectArea('SF2')
    SF2->( DbSetOrder(1) ) // F2_FILIAL + F2_DOC + F2_SERIE + F2_CLIENTE + F2_LOJA + F2_FORMUL + F2_TIPO

        If SF2->(dbSeek( cKey ))
            
            aAdd(aRet, FWLeUserlg( "F2_USERLGI" ) )
            aAdd(aRet, FWLeUserlg( "F2_USERLGA" ) )
        
        Else

            aRet := { '' , '' }

        EndIf
    
    SF2->(DbCloseArea())

Return aRet
