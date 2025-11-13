#INCLUDE "TOTVS.CH"
#INCLUDE "TopConn.ch"
#INCLUDE "RESTFUL.CH"
#Include "RWMAKE.Ch"
#Include "TBICONN.CH"
#Include "parmtype.ch"
#Include "PROTHEUS.CH"
#Include "FWMBROWSE.CH"

/*/{Protheus.doc} ZEICF034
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
User Function ZEICF034()
Local _lRet			:= .F.
Local _cQuery       := " "
//Local _aPergs       := {}
//Local _aRet         := {}
//Local _Encer        := ' '
Private _cAlias 	:= GetNextAlias()
Private _cPO_NUM    := " "
Private _cLogWrite  := " "
Private _cStatus    := " Erro "
Private _cProcde    := " "
Private _cProcate   := " "
Private _aCelulas   := {}
Private _aStruLog   := {}

    AADD(_aCelulas,{'Processo'     ,"A",04,'C',30,0})
    AADD(_aCelulas,{'Produto'      ,"A",04,'C',23,0})    
    AADD(_aCelulas,{'NCM'          ,"A",04,'C',10,0})
    AADD(_aCelulas,{'EX_NCM'       ,"A",04,'C',03,0})
    AADD(_aCelulas,{'B1_NCM'       ,"A",04,'C',10,0})
    AADD(_aCelulas,{'B1_EX_NCM'    ,"A",04,'C',03,0})

    AADD(_aStruLog,{"Processo"     ,"C",060,0})
    AADD(_aStruLog,{"Produto"      ,"C",030,0})
    AADD(_aStruLog,{"NCM"          ,"C",020,0})
    AADD(_aStruLog,{"EX_NCM"       ,"C",020,0})
    AADD(_aStruLog,{"B1_NCM"       ,"C",020,0})
    AADD(_aStruLog,{"B1_EX_NCM"    ,"C",020,0})

    If Select(_cAlias) <> 0
        (_cAlias)->(DbCloseArea())
        Ferase(_cAlias+GetDBExtension())
    Endif 

    DbSelectArea( "SW6"  )
    DbSelectArea( "SW7"  )
    DbSelectArea( "SW8"  )
	dbSetOrder(1)

    //aAdd(_aPergs, {1 ,"Processo De"	 ,Space(TamSX3("W6_PO_NUM")[1]),""	,""    ,"SW6_1" ,""    ,080,.F. })
    //aAdd(_aPergs, {1 ,"Processo Até" ,Space(TamSX3("W6_PO_NUM")[1]),""	,".T." ,"SW6_1" ,".T." ,080,.F. })

    //IF ParamBox( _aPergs ,"Informar processo para verificar NCM" ,@_aRet )

        //_cProcde  := _aRet[1]
        //_cProcate := _aRet[2]

        //if Empty(_cProcde) //.or. Empty(_cProcate)
        //    Return()
        //EndIf

        //_cQuery := " "
		_cQuery += " SELECT W7_HAWB PROCESSO,W7_COD_I PRODUTO,W7.W7_NCM NCM,W7.W7_EX_NCM EX_NCM,B1_POSIPI B1_NCM,B1_EX_NCM" 
		_cQuery += " FROM " + RetSqlName("SW7") + " W7" 
        _cQuery += " INNER JOIN " + RetSqlName("SW8") + " W8"
		_cQuery += " ON W8_COD_I = W7_COD_I" 
		_cQuery += " AND W7_HAWB = W8_HAWB"
		_cQuery += " AND W7_EX_NCM = W8_EX_NCM"
		_cQuery += " INNER JOIN " + RetSqlName("SB1") + " B1"
		_cQuery += " ON W7_COD_I = B1_COD"
		_cQuery += " WHERE  W7.D_E_L_E_T_ = ' '"
		_cQuery += "    AND B1.D_E_L_E_T_ = ' '" 
		_cQuery += "    AND W8.D_E_L_E_T_ = ' '" 
		_cQuery += "    AND B1.B1_POSIPI <> W7.W7_NCM"
		_cQuery += "    AND B1.B1_POSIPI <> W8.W8_TEC"
		_cQuery += "    AND W7_HAWB IN (SELECT W6_HAWB FROM " + RetSqlName("SW6")  + " WHERE D_E_L_E_T_ = ' ' AND W6_NF_ENT = ' ' AND W6_SE_NF = ' ' AND W6_DT_NF = ' ')"
		_cQuery += "    AND W8_HAWB IN (SELECT W6_HAWB FROM " + RetSqlName("SW6") + " WHERE D_E_L_E_T_ = ' ' AND W6_NF_ENT = ' ' AND W6_SE_NF = ' ' AND W6_DT_NF = ' ')"
		_cQuery += "    AND B1_COD  IN (SELECT W7_COD_I FROM " + RetSqlName("SW7") + " WHERE D_E_L_E_T_ = ' '" 
		_cQuery += " AND W7_HAWB IN (SELECT W6_HAWB FROM " + RetSqlName("SW6") + " WHERE D_E_L_E_T_ = ' ' AND W6_NF_ENT = ' ' AND W6_SE_NF = ' ' AND W6_DT_NF = ' '))"

		/*_cQuery += "SELECT W6_FILIAL,W6_PO_NUM,SW7.W7_PO_NUM W7P,SW7.W7_COD_I,SW7.W7_NCM W7NCM,SW7.R_E_C_N_O_ NREGSW7"
    	_cQuery += ", SW8.W8_PO_NUM W8P,SW8.W8_COD_I,SW8.W8_TEC W8NCM,SW8.R_E_C_N_O_ NREGSW8" 
		_cQuery += " FROM " + RetSqlName("SW6") + " SW6"
		_cQuery += " INNER JOIN " + RetSqlName("SW7") + " SW7" 
		_cQuery += " ON W7_FILIAL  = '" + XFilial("SW6") + "' "  
		_cQuery += " AND W7_PO_NUM = SW6.W6_PO_NUM  "
		_cQuery += " AND SW7.D_E_L_E_T_ = ' '"
		_cQuery += " INNER JOIN " + RetSqlName("SW8") + " SW8" 
		_cQuery += " ON W8_FILIAL  = '" + XFilial("SW6") + "' "  
		_cQuery += " AND W8_PO_NUM = SW6.W6_PO_NUM "
		_cQuery += " AND SW8.D_E_L_E_T_ = ' '"
		_cQuery += " WHERE SW6.W6_FILIAL= '" + XFilial("SW6") + "' "
		_cQuery += "     AND SW6.W6_NF_ENT = '" + _Encer + "' "
        _cQuery += "     AND SW6.W6_PO_NUM = '" + _cProcde +"' "  //+"' AND '"+ _cProcate +"' "
        _cQuery += " AND SW6.D_E_L_E_T_ = ' '"*/

		DbUseArea( .T., "TOPCONN", TcGenQry( ,, _cQuery ), _cAlias, .F., .T. )

        (_cAlias)->(dbGoTop())   
        IF (_cAlias)->(!EOF())
            Processa({|| IMPEXC() },"Gerando Relatorio de Log... "+"[ZEICF034]")
        Endif

    //ENDIF 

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
       
    AADD(_aCelulas,{'Processo'  ,"A",04,'C',30,0})
    AADD(_aCelulas,{'Produto'   ,"A",04,'C',23,0})    
    AADD(_aCelulas,{'NCM'       ,"A",04,'C',10,0})
    AADD(_aCelulas,{'EX_NCM'    ,"A",04,'C',03,0})
    AADD(_aCelulas,{'B1_NCM'    ,"A",04,'C',10,0})
    AADD(_aCelulas,{'B1_EX_NCM' ,"A",04,'C',03,0})

    TRCell():New(oSection1,"Processo"  ,"_cAlias","Processo"  ,PesqPict("SW7","W7_HAWB"),TamSX3("W7_HAWB")[1],/*lPixel*/    ,{|| (_cAlias)->PROCESSO })
    TRCell():New(oSection1,"Produto"   ,"_cAlias","Produto"   ,PesqPict("SW7","W7_COD_I"),TamSX3("W7_COD_I")[1],/*lPixel*/  ,{|| (_cAlias)->PRODUTO })
    TRCell():New(oSection1,"NCM"       ,"_cAlias","NCM"       ,PesqPict("SW7","W7_NCM"),TamSX3("W7_NCM")[1],/*lPixel*/      ,{|| (_cAlias)->NCM })
    TRCell():New(oSection1,"EX_NCM"    ,"_cAlias","EX_NCM"    ,PesqPict("SW7","W7_EX_NCM"),TamSX3("W7_EX_NCM")[1],/*lPixel*/,{|| (_cAlias)->EX_NCM })
    TRCell():New(oSection1,"B1_NCM"    ,"_cAlias","B1_NCM"    ,PesqPict("SB1","B1_POSIPI"),TamSX3("B1_POSIPI")[1],/*lPixel*/,{|| (_cAlias)->B1_NCM })
    TRCell():New(oSection1,"B1_EX_NCM" ,"_cAlias","B1_EX_NCM" ,PesqPict("SB1","B1_EX_NCM"),TamSX3("B1_EX_NCM")[1],/*lPixel*/,{|| (_cAlias)->B1_EX_NCM })

    oSection1:Cell("Processo")      :SetHeaderAlign("RIGHT")
    oSection1:Cell("Produto")       :SetHeaderAlign("RIGHT")
    oSection1:Cell("NCM")           :SetHeaderAlign("RIGHT")
    oSection1:Cell("EX_NCM")        :SetHeaderAlign("RIGHT")
    oSection1:Cell("B1_NCM")        :SetHeaderAlign("RIGHT")
    oSection1:Cell("B1_EX_NCM")     :SetHeaderAlign("RIGHT")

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
