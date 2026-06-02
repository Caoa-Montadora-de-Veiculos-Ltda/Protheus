#INCLUDE "TOTVS.CH"
#INCLUDE "TopConn.ch"
#INCLUDE "RESTFUL.CH"
#Include "RWMAKE.Ch"
#Include "TBICONN.CH"
#Include "parmtype.ch"
#Include "PROTHEUS.CH"
#Include "FWMBROWSE.CH"

/*/{Protheus.doc} ZFATR010
Integração  Fução p/ verificar se o NCM da importação bate c/ do cadatro de produto
@author 	A.Carlos
@since 		04/08/2025
@version 	undefined
@param		
@type 		User Function
@client   	CAOA _NUM
@return   	
@project 	
Z	-Customizado
EIC	- Modulo
F 	- Função
034 - Sequencial
/*/

User Function ZFATR010()
Local _lRet			:= .F.
Local _cQuery       := " "
Local _aPergs       := {}
Local _aRet         := {}
//Local _Encer        := ' '
Private _cAlias 	:= GetNextAlias()
Private _cPO_NUM    := " "
Private _cLogWrite  := " "
Private _cStatus    := " Erro "
Private _cProcde    := " "
Private _cProcate   := " "
Private _aCelulas   := {}
Private _aStruLog   := {}

    AADD(_aCelulas,{'NF'              ,"A",04,'C',30,0})
    AADD(_aCelulas,{'SER_NF'          ,"A",04,'C',23,0})    
    AADD(_aCelulas,{'TIPO_NF'         ,"A",04,'C',10,0})
    AADD(_aCelulas,{'ITEM_CTA'        ,"A",04,'C',10,0})
    AADD(_aCelulas,{'COD_FORN'        ,"A",04,'C',03,0})
    AADD(_aCelulas,{'LOJA_FORN'       ,"A",04,'C',10,0})
    AADD(_aCelulas,{'DATA_EMISSAO'    ,"A",04,'C',03,0})
    AADD(_aCelulas,{'DIAS_EM_ABERTO'  ,"A",04,'C',03,0})
    AADD(_aCelulas,{'CNPJ_FORN'       ,"A",04,'C',03,0})
    AADD(_aCelulas,{'NOME_FORNECEDOR' ,"A",04,'C',03,0})
    AADD(_aCelulas,{'CHAVE_NF'        ,"A",04,'C',03,0})
    AADD(_aCelulas,{'DOC_ENT'         ,"A",04,'C',03,0})
    AADD(_aCelulas,{'ESTADO'          ,"A",04,'C',03,0})
    AADD(_aCelulas,{'VALOR'           ,"A",04,'C',03,0})
    AADD(_aCelulas,{'CFOP'            ,"A",04,'C',23,0})     
    AADD(_aCelulas,{'DESCRICAO'       ,"A",04,'C',30,0})
    AADD(_aCelulas,{'TEXTO'           ,"A",04,'C',03,0})    

    AADD(_aStruLog,{"NF"               ,"C",060,0})
    AADD(_aStruLog,{"SER_NF"           ,"C",030,0})
    AADD(_aStruLog,{"TIPO_NF"          ,"C",020,0})
    AADD(_aStruLog,{"ITEMCTA"          ,"C",020,0})
    AADD(_aStruLog,{"COD_FORN"         ,"C",020,0})
    AADD(_aStruLog,{"LOJA_FORN"        ,"C",020,0})
    AADD(_aStruLog,{"DATA_EMISSAO"     ,"C",020,0})
    AADD(_aStruLog,{"DIAS_EM_ABERTO"   ,"C",020,0})
    AADD(_aStruLog,{"CNPJ_FORN"        ,"C",020,0})
    AADD(_aStruLog,{"NOME_FORNECEDOR"  ,"C",020,0})
    AADD(_aStruLog,{"CHAVE_NF"         ,"C",020,0})
    AADD(_aStruLog,{"DOC_ENT"          ,"C",020,0})
    AADD(_aStruLog,{"ESTADO"           ,"C",020,0})
    AADD(_aStruLog,{"VALOR"            ,"C",020,0})
    AADD(_aStruLog,{"CFOP"             ,"C",030,0})    
    AADD(_aStruLog,{"DESCRICAO"        ,"C",060,0})
    AADD(_aStruLog,{"TEXTO"            ,"C",020,0})

    If Select(_cAlias) <> 0
        (_cAlias)->(DbCloseArea())
        Ferase(_cAlias+GetDBExtension())
    Endif 

    DbSelectArea( "SDS"  )
    //DbSelectArea( "SW7"  )
    //DbSelectArea( "SW8"  )
	dbSetOrder(1)

    aAdd(_aPergs, {1 ,"Processo De"	 ,CTOD(""),""	,""    ,"" ,""    ,080,.F. })
    aAdd(_aPergs, {1 ,"Processo Até" ,CTOD(""),""	,".T." ,"" ,".T." ,080,.F. })

    IF ParamBox( _aPergs ,"Informar a data para importação das informações" ,@_aRet )

        _cProcde  := _aRet[1]
        _cProcate := _aRet[2]

        if Empty(_cProcde) //.or. Empty(_cProcate)
            Return()
        EndIf

_cQuery := "SELECT DS_DOC AS NF,"           + CRLF
_cQuery += "       DS_SERIE AS SER_NF,"     + CRLF
_cQuery += "       DS_TIPO AS TIPO_NF,"     + CRLF
_cQuery += "       D1_ITEMCTA AS ITEMCTA,"  + CRLF
_cQuery += "       DS_FORNEC AS COD_FORN,"  + CRLF
_cQuery += "       DS_LOJA AS LOJA_FORN,"   + CRLF
_cQuery += "       TO_CHAR(TO_DATE(SDS.DS_EMISSA, 'YYYYMMDD'), 'DD/MM/YYYY') AS DATA_EMISSAO," + CRLF
_cQuery += "       TRUNC(SYSDATE) - TO_DATE(SDS.DS_EMISSA,'YYYYMMDD') AS DIAS_EM_ABERTO," + CRLF
_cQuery += "       A2_NOME AS NOME_FORNECEDOR," + CRLF
_cQuery += "       DS_CNPJ AS CNPJ_FORN,"   + CRLF
_cQuery += "       DS_CHAVENF AS CHAVE_NF," + CRLF
_cQuery += "       F1_DOC AS DOC_ENT, "     + CRLF
_cQuery += "       DS_EST AS ESTADO, "      + CRLF
_cQuery += "       DS_TOTAL AS VALOR, "     + CRLF
_cQuery += "       D1_CF AS CFOP, "         + CRLF
_cQuery += "       F4_FINALID AS DESCRICAO," + CRLF
_cQuery += "       F4_TEXTO AS TEXTO"       + CRLF
_cQuery += "FROM " + RetSQLName("SDS") + " SDS " + CRLF
_cQuery += "LEFT JOIN " + RetSQLName("SF1") + " SF1 " + CRLF
_cQuery += "     ON SF1.F1_FILIAL  = '"+FwXFilial("SF1")+"' " + CRLF
_cQuery += "    AND SF1.F1_DOC     = SDS.DS_DOC " + CRLF
_cQuery += "    AND SF1.F1_SERIE   = SDS.DS_SERIE " + CRLF
_cQuery += "    AND SF1.F1_FORNECE = SDS.DS_FORNEC " + CRLF
_cQuery += "    AND SF1.F1_LOJA    = SDS.DS_LOJA " + CRLF
_cQuery += "    AND SF1.D_E_L_E_T_ = ' ' "  + CRLF
_cQuery += "LEFT JOIN " + RetSQLName("SD1") + " SD1 " + CRLF
_cQuery += "     ON SD1.D1_FILIAL  = '"+FwXFilial("SD1")+"' " + CRLF
_cQuery += "    AND SD1.D1_DOC     = SDS.DS_DOC " + CRLF
_cQuery += "    AND SD1.D1_SERIE   = SDS.DS_SERIE " + CRLF
_cQuery += "    AND SD1.D1_FORNECE = SDS.DS_FORNEC " + CRLF
_cQuery += "    AND SD1.D1_LOJA    = SDS.DS_LOJA " + CRLF
_cQuery += "    AND SD1.D_E_L_E_T_ = ' ' "  + CRLF
_cQuery += "LEFT JOIN " + RetSQLName("SF4") + " SF4 "+ CRLF
_cQuery += "    ON Substr(SF4.F4_FILIAL,1,6) = Substr(SD1.D1_FILIAL,1,6)"+ CRLF
_cQuery += "    AND SF4.F4_CODIGO = SD1.D1_TES"+ CRLF
_cQuery += "    AND SF4.D_E_L_E_T_ = ' '"   + CRLF
_cQuery += "LEFT JOIN " + RetSQLName("SA2") + " SA2 "+ CRLF
_cQuery += "    ON SA2.A2_CGC = SDS.DS_CNPJ"+ CRLF
_cQuery += "    AND SA2.D_E_L_E_T_ = ' '"+ CRLF
_cQuery += "LEFT JOIN " + RetSQLName("SED") + " SED "+ CRLF
_cQuery += "    ON SED.ED_CODIGO = SF4.F4_NATOPER"  + CRLF
_cQuery += "    AND SED.D_E_L_E_T_ = ' '"   + CRLF
_cQuery += "WHERE SDS.D_E_L_E_T_   = ' ' "  + CRLF
_cQuery += "  AND SDS.DS_FILIAL = '"+FwXFilial("SDS")+"'" + CRLF
_cQuery += "  AND SDS.DS_USERIMP   = 'Importador XML' " + CRLF
_cQuery += "  AND SDS.DS_EMISSA BETWEEN '" + DToS(_cProcde) + "' AND '" + DToS(_cProcate) + "' " + CRLF
_cQuery += "  AND SDS.DS_STATUS IN (' ','B','D','E') " + CRLF
_cQuery += "ORDER BY SDS.DS_DOC"
		
		DbUseArea( .T., "TOPCONN", TcGenQry( ,, _cQuery ), _cAlias, .F., .T. )

        (_cAlias)->(dbGoTop())   
        IF (_cAlias)->(!EOF())
            Processa({|| IMPEXC() },"Gerando Relatorio de Log... "+"[ZFATR010]")
        Endif

    EndIf 

    If Select(_cAlias) <> 0
        (_cAlias)->(DbCloseArea())
        Ferase(_cAlias+GetDBExtension())
    Endif 

Return _lRet
Return()


/*/{Protheus.doc} ZEIC034
Importacao de planilha e geracao de log
@param  	
@author 	A. Oliveira
@version  	P12.1.25
@since  	05/08/2025
@return  	NIL
@obs        Imprime Log das Inconsistencias encontradas
@project
@history
/*/
Static Function IMPEXC()
    Local oReport
    Private _cQuebra := " "

    If TRepInUse()	//verifica se relatorios personalizaveis esta disponivel
        oReport := ReportDef()
        oReport:SetTotalInLine(.F.)
    EndIf

Return()


/*/{Protheus.doc} ZEIC034
Importacao de planilha e geracao de log
@param  	
@author 	A. Oliveira
@version  	P12.1.25
@since  	05/08/2025
@return  	NIL
@obs        Impressão Log das Inconsistencias encontradas
@project
@history
/*/
Static Function ReportDef()
    Local oReport
    Local oSection1

    oReport := TReport():New("IMPEXC","Log",,{|oReport| PrintReport(oReport)},"Este relatorio irá imprimir Log")
    oSection1 := TRSection():New(oReport,OemToAnsi("Log"),{"_cAlias"})


    AADD(_aCelulas,{'NF'                ,"A",04,'C',30,0})
    AADD(_aCelulas,{'SER_NF'            ,"A",04,'C',23,0})    
    AADD(_aCelulas,{'TIPO_NF'           ,"A",04,'C',10,0})
    AADD(_aCelulas,{'ITEM_CTA'          ,"A",04,'C',10,0})
    AADD(_aCelulas,{'COD_FORN'          ,"A",04,'C',03,0})
    AADD(_aCelulas,{'LOJA_FORN'         ,"A",04,'C',10,0})
    AADD(_aCelulas,{'DATA_EMISSAO'      ,"D",10,'C',10,0})
    AADD(_aCelulas,{'DIAS_EM_ABERTO'    ,"A",10,'C',10,0})
    AADD(_aCelulas,{'CNPJ_FORN'         ,"A",04,'C',03,0})
    AADD(_aCelulas,{'NOME_FORNECEDOR'   ,"A",10,'C',10,0})
    AADD(_aCelulas,{'CHAVE_NF'          ,"A",04,'C',03,0})
    AADD(_aCelulas,{'DOC_ENT'           ,"A",04,'C',03,0})
    AADD(_aCelulas,{'ESTADO'            ,"A",04,'C',03,0})
    AADD(_aCelulas,{'VALOR'             ,"A",04,'C',03,0})
    AADD(_aCelulas,{'CFOP'              ,"A",04,'C',23,0})       
    AADD(_aCelulas,{'DESCRICAO'         ,"A",04,'C',30,0})
    AADD(_aCelulas,{'TEXTO'             ,"A",10,'C',10,0})

    TRCell():New(oSection1,"NF"              ,"_cAlias","NF"              ,PesqPict("SDS","DS_DOC")     ,TamSX3("DS_DOC")[1]    ,/*lPixel*/ ,{|| (_cAlias)->NF })
    TRCell():New(oSection1,"SER_NF"          ,"_cAlias","SER_NF"          ,PesqPict("SDS","DS_SERIE")   ,TamSX3("DS_SERIE")[1]  ,/*lPixel*/ ,{|| (_cAlias)->SER_NF })
    TRCell():New(oSection1,"TIPO_NF"         ,"_cAlias","TIPO_NF"         ,PesqPict("SDS","DS_TIPO")    ,TamSX3("DS_TIPO")[1]   ,/*lPixel*/ ,{|| (_cAlias)->TIPO_NF })
    TRCell():New(oSection1,"ITEM_CTA"        ,"_cAlias","ITEMCTA"         ,PesqPict("SF1","F1_ESPECIE") ,TamSX3("F1_ESPECIE")[1],/*lPixel*/ ,{|| (_cAlias)->ITEMCTA })
    TRCell():New(oSection1,"COD_FORN"        ,"_cAlias","COD_FORN"        ,PesqPict("SDS","DS_FORNEC")  ,TamSX3("DS_FORNEC")[1] ,/*lPixel*/ ,{|| (_cAlias)->COD_FORN })
    TRCell():New(oSection1,"LOJA_FORN"       ,"_cAlias","LOJA_FORN"       ,PesqPict("SDS","DS_LOJA")    ,TamSX3("DS_LOJA")[1]   ,/*lPixel*/ ,{|| (_cAlias)->LOJA_FORN })
    TRCell():New(oSection1,"DATA_EMISSAO"    ,"_cAlias","DATA_EMISSAO"    ,PesqPict("SDS","DS_EMISSA")  ,TamSX3("DS_EMISSA")[1] ,/*lPixel*/ ,{|| (_cAlias)->DATA_EMISSAO })
    TRCell():New(oSection1,"DIAS_EM_ABERTO"  ,"_cAlias","DIAS_EM_ABERTO"  ,PesqPict("SDS","DS_EMISSA")  ,TamSX3("DS_EMISSA")[1] ,/*lPixel*/ ,{|| (_cAlias)->DIAS_EM_ABERTO })
    TRCell():New(oSection1,"CNPJ_FORN"       ,"_cAlias","CNPJ_FORN"       ,PesqPict("SDS","DS_CNPJ")    ,TamSX3("DS_CNPJ")[1]   ,/*lPixel*/ ,{|| (_cAlias)->CNPJ_FORN })
    TRCell():New(oSection1,"NOME_FORNECEDOR" ,"_cAlias","NOME_FORNECEDOR" ,PesqPict("SA2","A2_NOME ")   ,TamSX3("DS_CNPJ")[1]   ,/*lPixel*/ ,{|| (_cAlias)->NOME_FORNECEDOR })
    TRCell():New(oSection1,"CHAVE_NF"        ,"_cAlias","CHAVE_NF"        ,PesqPict("SDS","DS_CHAVENF") ,TamSX3("DS_CHAVENF")[1],/*lPixel*/ ,{|| (_cAlias)->CHAVE_NF })
    TRCell():New(oSection1,"DOC_ENT"         ,"_cAlias","DOC_ENT"         ,PesqPict("SF1","F1_DOC")     ,TamSX3("F1_DOC")[1]    ,/*lPixel*/ ,{|| (_cAlias)->DOC_ENT })
    TRCell():New(oSection1,"ESTADO"          ,"_cAlias","ESTADO"          ,PesqPict("SDS","DS_EST")     ,TamSX3("DS_EST")[1]    ,/*lPixel*/ ,{|| (_cAlias)->ESTADO })
    TRCell():New(oSection1,"VALOR"           ,"_cAlias","VALOR"           ,PesqPict("SDS","DS_TOTAL")   ,TamSX3("DS_TOTAL")[1]  ,/*lPixel*/ ,{|| (_cAlias)->VALOR })
    TRCell():New(oSection1,"CFOP"            ,"_cAlias","CFOP"            ,PesqPict("SD1","D1_CF")      ,TamSX3("D1_CF")[1]     ,/*lPixel*/ ,{|| (_cAlias)->CFOP })
    TRCell():New(oSection1,"DESCRICAO"       ,"_cAlias","DESCRICAO"       ,PesqPict("SF4","F4_FINALID") ,TamSX3("F4_FINALID")[1],/*lPixel*/ ,{|| (_cAlias)->DESCRICAO })
    TRCell():New(oSection1,"TEXTO"           ,"_cAlias","TEXTO"           ,PesqPict("SF4","F4_TEXTO")   ,TamSX3("F4_TEXTO")[1]  ,/*lPixel*/ ,{|| (_cAlias)->TEXTO })


    oSection1:Cell("NF")           :SetHeaderAlign("RIGHT")
    oSection1:Cell("SER_NF")       :SetHeaderAlign("RIGHT")
    oSection1:Cell("TIPO_NF")      :SetHeaderAlign("RIGHT")
    oSection1:Cell("ITEM_CTA")     :SetHeaderAlign("RIGHT")
    oSection1:Cell("COD_FORN")     :SetHeaderAlign("RIGHT")
    oSection1:Cell("LOJA_FORN")    :SetHeaderAlign("RIGHT")
    oSection1:Cell("DATA_EMISSAO") :SetHeaderAlign("RIGHT")
    oSection1:Cell("CNPJ_FORN")    :SetHeaderAlign("RIGHT")
    oSection1:Cell("CHAVE_NF")     :SetHeaderAlign("RIGHT")
    oSection1:Cell("DOC_ENT")      :SetHeaderAlign("RIGHT")
    oSection1:Cell("ESTADO")       :SetHeaderAlign("RIGHT")
    oSection1:Cell("VALOR")        :SetHeaderAlign("RIGHT")
    oSection1:Cell("CFOP")         :SetHeaderAlign("RIGHT")
    oSection1:Cell("DESCRICAO")    :SetHeaderAlign("RIGHT")
    oSection1:Cell("TEXTO")        :SetHeaderAlign("RIGHT")

    // --- Ajuste de fonte para todas as células ---
      oReport:PrintDialog()
    	
Return oReport


/*/{Protheus.doc} ZEIC034

@param  	
@author 	A. Oliveira
@version  	P12.1.25
@since  	05/08/2025
@return  	NIL
@obs        Processo de Impressão Log das Inconsistencias encontradas
@project
@history
/*/
Static Function PrintReport(oReport)

    Local oSection1 := oReport:Section(1)

    oSection1:SetTotalInLine(.F.)
    oSection1:SetTotalText("Total Geral  ")  // Imprime Titulo antes do Totalizador da Seção
    oReport:OnPageBreak(,.T.)

// Impressao da Primeira secao
    DbSelectArea(_cAlias)
    DbGoTop()

    oReport:SetMeter(RecCount())
    oSection1:Init()
    While  !Eof()
        If oReport:Cancel()
            Exit
        EndIf
        oSection1:PrintLine()

        DbSelectArea(_cAlias)
        DbSkip()
        oReport:IncMeter()
    EndDo
    oSection1:Finish()

Return
