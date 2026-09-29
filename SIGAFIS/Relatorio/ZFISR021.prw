#Include "Protheus.ch"
#Include "Topconn.ch"

//----------------------------------------------------------
User Function ZFISR021()
    Local aPergs    := {}
    Local aRet      := {}
    Local oReport,  oSection

    Private cAliasTMP := GetNextAlias()
    Private __cSelNfs := ""

    //Adicionando os parametros do ParamBox

    // 1 - < aParametros > - Vetor com as configurações
    // 2 - < cTitle >      - Título da janela
    // 3 - < aRet >        - Vetor passador por referencia que contém o retorno dos parâmetros
    // 4 - < bOk >         - Code block para validar o botão Ok
    // 5 - < aButtons >    - Vetor com mais botões além dos botões de Ok e Cancel
    // 6 - < lCentered >   - Centralizar a janela
    // 7 - < nPosX >       - Se não centralizar janela coordenada X para início
    // 8 - < nPosY >       - Se não centralizar janela coordenada Y para início
    // 9 - < oDlgWizard >  - Utiliza o objeto da janela ativa
    //10 - < cLoad >       - Nome do perfil se caso for carregar
    //11 - < lCanSave >    - Salvar os dados informados nos parâmetros por perfil
    //12 - < lUserSave >   - Configuração por usuário

    aAdd(aPergs, {1,"Filial De"  , Replicate(' ',TAMSX3('D2_Filial')[1]),"","","SD2FIL","",060,.F.,,.T.,.T.})	//MV_PAR03
    aAdd(aPergs, {1,"Filial ate" , Replicate('Z',TAMSX3('D2_Filial')[1]),"","","SD2FIL","",060,.F.,,.T.,.T.})	//MV_PAR04

    aAdd(aPergs, {1,"Regra De"  , Replicate(' ',TAMSX3('F2B_REGRA ')[1]),"","","F2B2","",060,.F.,,.T.,.T.})	//MV_PAR03
    aAdd(aPergs, {1,"Regra ate" , Replicate('Z',TAMSX3('F2B_REGRA ')[1]),"","","F2B2","",060,.F.,,.T.,.T.})	//MV_PAR04

	If ParamBox( aPergs ,"Parametros de execução" ,@aRet )

    oReport:= TReport():New("ZFISR021",;
                            "Saidas",;
                            "ZFISR021",;
                            {|oReport|  ReportPrint(oReport)},;
                            "Este relatorio efetua a impressão COMPOSIÇÃO DAS REGRAS")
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

    TRCell():New( oSection  ,"Filial"            ,cAliasTMP  ,"Filial"  	      )
    TRCell():New( oSection  ,"Regra"             ,cAliasTMP  ,"Regra"	          )
    TRCell():New( oSection  ,"Descrição"         ,cAliasTMP  ,"Descrição"	      )
    TRCell():New( oSection  ,"Tributo"           ,cAliasTMP  ,"Tributo"           )
    TRCell():New( oSection  ,"Início"            ,cAliasTMP  ,"Início"		      )
    TRCell():New( oSection  ,"Fim"               ,cAliasTMP  ,"Fim"		          )
    TRCell():New( oSection  ,"Cclasstrib"        ,cAliasTMP  ,"Cclasstrib"        )
    TRCell():New( oSection  ,"Base"              ,cAliasTMP  ,"Base"		      )
    TRCell():New( oSection  ,"Desc_Base"         ,cAliasTMP  ,"Desc_Base"	      )   
    TRCell():New( oSection  ,"Aliquota"          ,cAliasTMP  ,"Aliquota"          )
    TRCell():New( oSection  ,"Percentual"        ,cAliasTMP  ,"Percentual"		  )
    TRCell():New( oSection  ,"Origem"            ,cAliasTMP  ,"Origem"            )
    TRCell():New( oSection  ,"Desc_Participante" ,cAliasTMP  ,"Desc_Participante" )
    TRCell():New( oSection  ,"Desc_Operacao"     ,cAliasTMP  ,"Desc_Operacao"	  )   
    TRCell():New( oSection  ,"Desc_Produto"      ,cAliasTMP  ,"Desc_Produto"	  )
    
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
    _cQryDad += " SELECT                                           " + CRLF 
    _cQryDad += "    F2B.F2B_FILIAL FILIAL,                        " + CRLF 
    _cQryDad += "    F2B.F2B_REGRA REGRA,                          " + CRLF 
    _cQryDad += "    F2B.F2B_DESC DESC_REGRA,                      " + CRLF       
    _cQryDad += "    F2B.F2B_TRIB TRIBUTO,                         " + CRLF 
    _cQryDad += "    F2B.F2B_VIGINI INICIO,                        " + CRLF 
    _cQryDad += "    F2B.F2B_VIGFIM FIM,                           " + CRLF 
    _cQryDad += "    F2B.F2B_CODESC CCLASSTRIB,                    " + CRLF 
    _cQryDad += "    F2B.F2B_RBASE BASE,                           " + CRLF 
    _cQryDad += "    F27.F27_DESC DESC_BASE,                       " + CRLF 
    _cQryDad += "    F2B.F2B_RALIQ ALIQUOTA,                       " + CRLF 
    _cQryDad += "    F28.F28_ALIQ PERCENTUAL,                      " + CRLF 
    _cQryDad += "    F20_ORIG.F20_DESC ORIGEM,                     " + CRLF 
    _cQryDad += "    F20_PART.F20_DESC DESC_PARTICIPANTE,          " + CRLF 
    _cQryDad += "    F20_OPER.F20_DESC DESC_OPERACAO,              " + CRLF 
    _cQryDad += "    F20_PROD.F20_DESC DESC_PRODUTO                " + CRLF 
    _cQryDad += " FROM " + RetSQLName( 'F2B' ) + ' F2B '             + CRLF 
    _cQryDad += " LEFT JOIN " + RetSQLName( 'F27' ) + ' F27 '        + CRLF 
    _cQryDad += "     ON ( F27.F27_FILIAL = F2B.F2B_FILIAL         " + CRLF 
    _cQryDad += " 	AND F27.F27_CODIGO = F2B.F2B_RBASE             " + CRLF 
    _cQryDad += " 	AND F27.D_E_L_E_T_ = ' '                       " + CRLF
    _cQryDad += " )                                                " + CRLF
    _cQryDad += " LEFT JOIN " + RetSQLName( 'F28' ) + ' F28 '        + CRLF
    _cQryDad += "     ON ( F28.F28_FILIAL = F2B.F2B_FILIAL         " + CRLF
    _cQryDad += " 	AND F28.F28_CODIGO = F2B.F2B_RALIQ             " + CRLF
    _cQryDad += " 	AND F28.D_E_L_E_T_ = ' '                       " + CRLF
    _cQryDad += " )                                                " + CRLF
    _cQryDad += " LEFT JOIN " + RetSQLName( 'F20' ) + ' F20_ORIG '   + CRLF
    _cQryDad += "     ON ( F20_ORIG.F20_FILIAL = F2B.F2B_FILIAL    " + CRLF
    _cQryDad += " 	AND F20_ORIG.F20_CODIGO = F2B.F2B_PEROD        " + CRLF
    _cQryDad += " 	AND F20_ORIG.F20_TIPO   = '01'                 " + CRLF
    _cQryDad += " 	AND F20_ORIG.D_E_L_E_T_ = ' '                  " + CRLF
    _cQryDad += " )                                                " + CRLF
    _cQryDad += " LEFT JOIN " + RetSQLName( 'F20' ) + ' F20_PART '   + CRLF
    _cQryDad += "     ON (F20_PART.F20_FILIAL = F2B.F2B_FILIAL     " + CRLF
    _cQryDad += " 	AND F20_PART.F20_CODIGO = F2B.F2B_PERFPA       " + CRLF
    _cQryDad += " 	AND F20_PART.F20_TIPO   = '02'                 " + CRLF
    _cQryDad += " 	AND F20_PART.D_E_L_E_T_ = ' '                  " + CRLF
    _cQryDad += " )                                                " + CRLF
    _cQryDad += " LEFT JOIN " + RetSQLName( 'F20' ) + ' F20_OPER '   + CRLF
    _cQryDad += "     ON ( F20_OPER.F20_FILIAL = F2B.F2B_FILIAL    " + CRLF
    _cQryDad += " 	AND F20_OPER.F20_CODIGO = F2B.F2B_PERFOP       " + CRLF
    _cQryDad += " 	AND F20_OPER.F20_TIPO   = '03'                 " + CRLF
    _cQryDad += " 	AND F20_OPER.D_E_L_E_T_ = ' '                  " + CRLF
    _cQryDad += " )                                                " + CRLF
    _cQryDad += " LEFT JOIN " + RetSQLName( 'F20' ) + ' F20_PROD '   + CRLF
    _cQryDad += "     ON (F20_PROD.F20_FILIAL = F2B.F2B_FILIAL     " + CRLF
    _cQryDad += " 	AND F20_PROD.F20_CODIGO = F2B.F2B_PERFPR       " + CRLF
    _cQryDad += " 	AND F20_PROD.F20_TIPO   = '04'                 " + CRLF
    _cQryDad += " 	AND F20_PROD.D_E_L_E_T_ = ' '                  " + CRLF
    _cQryDad += " )                                                " + CRLF
    _cQryDad += " WHERE                                            " + CRLF
    _cQryDad += "      F2B.F2B_FILIAL BETWEEN '" + MV_PAR01 + "' AND '" + MV_PAR02 + "'" + CRLF
    _cQryDad += " 	AND F2B.F2B_REGRA BETWEEN '" + MV_PAR03 + "' AND '" + MV_PAR04 + "'" + CRLF
    _cQryDad += "     AND F2B.D_E_L_E_T_ = ' '                     " + CRLF

    DbUseArea( .T., "TOPCONN", TcGenQry(,,_cQryDad), cAliasTMP, .T., .T. )
    DbSelectArea(cAliasTMP)
    (cAliasTMP)->(dbGoTop())

    While (cAliasTMP)->(!EoF()) .And. !oReport:Cancel()

        // Incrementa a mensagem na régua.
        oReport:IncMeter()

        oSection:Cell( "Filial"     ):SetValue( Alltrim( (cAliasTMP)->Filial )       ) //--Filial
        oSection:Cell( "Regra"      ):SetValue( Alltrim( (cAliasTMP)->Regra  )       ) //--Emissao
        oSection:Cell( "Descrição"  ):SetValue( Alltrim( (cAliasTMP)->DESC_REGRA )   ) //--Documento
        oSection:Cell( "Tributo"    ):SetValue( Alltrim( (cAliasTMP)->Tributo )      ) //--Serie
        oSection:Cell( "Inicio"     ):SetValue( Alltrim( (cAliasTMP)->Inicio  )      ) //--Total
        oSection:Cell( "Fim"        ):SetValue( Alltrim( (cAliasTMP)->Fim     )      ) //--Regra
        oSection:Cell( "Cclasstrib" ):SetValue( Alltrim( (cAliasTMP)->Cclasstrib )   ) //--Cclasstrib
        oSection:Cell( "Base"       ):SetValue( AllTrim( (cAliasTMP)->Base )         ) //--CST
        oSection:Cell( "Desc_Base"  ):SetValue( AllTrim( (cAliasTMP)->DESC_BASE )    ) //--CST    
        oSection:Cell( "Aliquota"   ):SetValue( AllTrim( (cAliasTMP)->Aliquota )     ) //--Aliquota
        oSection:Cell( "Percentual" ):SetValue( AllTrim( (cAliasTMP)->PERCENTUAL )   ) //--Aliquota
        oSection:Cell( "Origem"     ):SetValue( AllTrim( (cAliasTMP)->Origem )       ) //--Aliquota
        oSection:Cell( "Desc_Participante" ):SetValue( AllTrim( (cAliasTMP)->DESC_PARTICIPANTE ) ) //--Aliquota
        oSection:Cell( "Desc_Operacao" ):SetValue( AllTrim( (cAliasTMP)->DESC_OPERACAO ) ) //--Aliquota
        oSection:Cell( "Desc_Produto" ):SetValue( AllTrim( (cAliasTMP)->DESC_PRODUTO )     ) //--Aliquota

        oSection:PrintLine()

        (cAliasTMP)->(DbSkip())

    EndDo
    oSection:Finish()	

Return
