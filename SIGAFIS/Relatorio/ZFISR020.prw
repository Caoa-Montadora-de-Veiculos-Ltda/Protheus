#Include "Protheus.ch"
#Include "Topconn.ch"

//----------------------------------------------------------
//Relatória Reforma Tributária
//----------------------------------------------------------
User Function ZFISR020()
    Local aPergs    := {}
    Local aRet      := {}
	Local dDtEmiss  := Ctod(Space(8))
    Local oReport,  oSection

    Private cAliasTMP := GetNextAlias()
    Private __cSelNfs := ""

    //Adicionando os parametros do ParamBox
    aAdd(aPergs, {1,"Emissao De"  ,dDtEmiss	,/*Pict*/	,/*Valid*/	            ,/*F3*/     ,/*When*/   ,50 ,.F.,,.T.})  //MV_PAR01
	aAdd(aPergs, {1,"Emissao Ate" ,dDtEmiss	,/*Pict*/   ,MV_PAR02 > MV_PAR01    ,/*F3*/     ,/*When*/   ,50 ,.F.,,.T.})  //MV_PAR02

    aAdd(aPergs, {1,"Nota De"  , Replicate(' ',TAMSX3('D2_DOC')[1]),"","","SD2","",060,.F.,,.T.})	//MV_PAR03
    aAdd(aPergs, {1,"Nota ate" , Replicate('Z',TAMSX3('D2_DOC')[1]),"","","SD2","",060,.F.,,.T.})	//MV_PAR04

	If ParamBox( aPergs ,"Parametros de execução" ,@aRet )

    oReport:= TReport():New("ZFISR020",;
                            "Saidas",;
                            "ZFISR020",;
                            {|oReport|  ReportPrint(oReport)},;
                            "Este relatorio efetua a impressão REFORMA TRIBUTÁRIA")
	oReport:HideParamPage()     // Desabilita a impressao da pagina de parametros.
    oReport:HideHeader()        //--Define que não será impresso o cabeçalho padrão da página
    oReport:HideFooter()        //--Define que não será impresso o rodapé padrão da página
    oReport:SetDevice(4)        //--Define o tipo de impressão selecionado. Opções: 1-Arquivo,2-Impressora,3-Email,4-Planilha, 5-Html e 6-PDF
    oReport:SetPreview(.T.)     //--Define se será apresentada a visualização do relatório antes da impressão física
    oReport:SetEnvironment(2)   //--Define o ambiente para impressão 	Ambiente: 1-Server e 2-Client
    //oReport:SetEdit(.T.) 
	
	//Verifica os parâmetros selecionados via Pergunte
    Pergunte(oReport:GetParam(),.F.)
	
	oSection := TRSection():New(oReport    ,"Colunas"    ,{cAliasTMP}) 

    TRCell():New( oSection  ,"Filial"     ,cAliasTMP  ,"Filial"  	)
    TRCell():New( oSection  ,"Emissao"    ,cAliasTMP  ,"Emissao"	)
    TRCell():New( oSection  ,"Documento"  ,cAliasTMP  ,"Documento"	)
    TRCell():New( oSection  ,"Serie"      ,cAliasTMP  ,"Serie"		)
    TRCell():New( oSection  ,"Total"      ,cAliasTMP  ,"Total"		)
    TRCell():New( oSection  ,"Regra"      ,cAliasTMP  ,"Regra"		)
    TRCell():New( oSection  ,"Cclasstrib" ,cAliasTMP  ,"Cclasstrib" )
    TRCell():New( oSection  ,"CST"        ,cAliasTMP  ,"CST"		)
    TRCell():New( oSection  ,"Aliquota"   ,cAliasTMP  ,"Aliquota"	)
    TRCell():New( oSection  ,"Base"       ,cAliasTMP  ,"Base"		)
    
    oReport:PrintDialog()

    endif

Return

//----------------------------------------------------------
Static Function ReportPrint(oReport)
    Local oSection     := oReport:Section(1)
    Local _cQRYDAD     := GetNextAlias()

	//oReport:SetMeter( Contar(cAliasTMP,"!Eof()") )
	// Secção 1
	oSection:Init()

    _cQryDad := " "                                                + CRLF
    _cQryDad += " SELECT "                                         + CRLF
    _cQryDad += "     SD2.D2_FILIAL FILIAL,"                       + CRLF  
    _cQryDad += "     SD2.D2_EMISSAO EMISSAO,"                     + CRLF  
    _cQryDad += "     SD2.D2_DOC DOCUMENTO,"                       + CRLF  
    _cQryDad += "     SD2.D2_SERIE SERIE,"                         + CRLF  
    _cQryDad += "     SD2.D2_TOTAL TOTAL,"                         + CRLF  
    _cQryDad += "     CJ3.CJ3_TRIB REGRA,"                         + CRLF  
    _cQryDad += "     F2B.F2B_CODESC CCLASSTRIB,"                  + CRLF  
    _cQryDad += "     CJ3.CJ3_CST CST,"                            + CRLF  
    _cQryDad += "     CJ3.CJ3_ALIQOR ALIQUOTA,"                    + CRLF  
    _cQryDad += "     CJ3.CJ3_VLISEN BASE	"                      + CRLF  
    _cQryDad += " FROM " + RetSQLName( 'SD2' ) + " SD2 "           + CRLF  
    _cQryDad += " LEFT JOIN " + RetSQLName( 'CJ3' ) + " CJ3 ON ("  + CRLF  
    _cQryDad += "     CJ3.CJ3_FILIAL = SD2.D2_FILIAL AND"          + CRLF  
    _cQryDad += "     CJ3.CJ3_IDTGEN = SD2.D2_IDTRIB AND "         + CRLF  
    _cQryDad += "     CJ3.D_E_L_E_T_ = ' '"                        + CRLF  
    _cQryDad += " )"                                               + CRLF  
    _cQryDad += " LEFT JOIN " + RetSQLName( 'F2B' ) + " F2B ON ("  + CRLF  
    _cQryDad += "     F2B.F2B_FILIAL = SD2.D2_FILIAL AND"          + CRLF  
    _cQryDad += "     F2B.F2B_REGRA  = CJ3.CJ3_TRIB  AND"          + CRLF  
    _cQryDad += "     F2B.D_E_L_E_T_ = ' '"                        + CRLF  
    _cQryDad += " )"                                               + CRLF  
    _cQryDad += " WHERE "                                          + CRLF  
    _cQryDad += "     SD2.D2_FILIAL = '" + FWxFilial('SD2') + "' " + CRLF  
    _cQryDad += "     AND SD2.D2_DOC BETWEEN '" + MV_PAR03 + "' AND '" + MV_PAR04 + "'"     + CRLF  
    _cQryDad += " 	  AND SD2.D2_EMISSAO BETWEEN '" + DtoS(MV_PAR01) + "' AND '" + DtoS(MV_PAR02) + "'" + CRLF   
    _cQryDad += "     AND SD2.D_E_L_E_T_ = ' '"                     + CRLF  

    DbUseArea( .T., "TOPCONN", TcGenQry(,,_cQryDad), cAliasTMP, .T., .T. )
    DbSelectArea(cAliasTMP)
    (cAliasTMP)->(dbGoTop())

    While (cAliasTMP)->(!EoF()) .And. !oReport:Cancel()

        // Incrementa a mensagem na régua.
        oReport:IncMeter()

        oSection:Cell( "Filial"     ):SetValue( (cAliasTMP)->Filial                ) //--Filial
        oSection:Cell( "Emissao"    ):SetValue( (cAliasTMP)->Emissao               ) //--Emissao
        oSection:Cell( "Documento"  ):SetValue( (cAliasTMP)->Documento             ) //--Documento
        oSection:Cell( "Serie"      ):SetValue( (cAliasTMP)->Serie                 ) //--Serie
        oSection:Cell( "Total"      ):SetValue( (cAliasTMP)->Total                 ) //--Total
        oSection:Cell( "Regra"      ):SetValue( (cAliasTMP)->Regra                 ) //--Regra
        oSection:Cell( "Cclasstrib" ):SetValue( Alltrim( (cAliasTMP)->Cclasstrib ) ) //--Cclasstrib
        oSection:Cell( "CST"        ):SetValue( AllTrim( (cAliasTMP)->CST )        ) //--CST
        oSection:Cell( "Aliquota"   ):SetValue( AllTrim( (cAliasTMP)->Aliquota )   ) //--Aliquota

        oSection:PrintLine()

        (cAliasTMP)->(DbSkip())

    EndDo
    oSection:Finish()	

Return
