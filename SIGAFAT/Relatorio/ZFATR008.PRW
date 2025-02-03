#Include "Protheus.ch"
#Include "Topconn.ch"

/*
==========================================================================
Programa...:    ZFATR008
Autor......:    CAOA - Sandro Ferreira
Data.......:    22/01/2025
==========================================================================
*/

User Function ZFATR008()
    Local oReport,  oSection

    Private cAliasTMP := GetNextAlias()

	oReport:= TReport():New("ZFATR008", "Relatorio de Divergencia - Pedido Protheus x Pedidos AutoWare.", "ZFATR008", {|oReport|  ReportPrint(oReport)})
	oReport:HideParamPage()     // Desabilita a impressao da pagina de parametros.
    oReport:HideHeader()        //--Define que não será impresso o cabeçalho padrão da página
    oReport:HideFooter()        //--Define que não será impresso o rodapé padrão da página
    //oReport:SetDevice(1)      //--Define o tipo de impressão selecionado. Opções: 1-Arquivo,2-Impressora,3-Email,4-Planilha, 5-Html e 6-PDF
    oReport:SetPreview(.T.)     //--Define se será apresentada a visualização do relatório antes da impressão física
    //oReport:SetEnvironment(2) //--Define o ambiente para impressão 	Ambiente: 1-Server e 2-Client
    //oReport:SetEdit(.T.) 
	
	//Verifica os parâmetros selecionados via Pergunte
    Pergunte(oReport:GetParam(),.F.)
	
	oSection := TRSection():New(oReport    ,"Colunas"    ,{cAliasTMP}) 

    TRCell():New( oSection ,"PED_CLI"         ,cAliasTMP ,"PEDIDO AUTOWARE"           , PesqPict( "SC6" , "C6_PEDCLI" )  , TamSx3("C6_PEDCLI")[1] , /*lPixel*/ , /* {|| }*/ )
    TRCell():New( oSection ,"PED_TOT"         ,cAliasTMP ,"PEDIDO PROTHEUS"           , PesqPict( "SC5" , "C5_NUM" )     , TamSx3("C5_NUM")[1]    , /*lPixel*/ , /* {|| }*/ )
    TRCell():New( oSection ,"COND_PGTO"       ,cAliasTMP ,"FORMA DE PAGAMENTO"        , PesqPict( "SE4" , "E4_DESCRI" )  , TamSx3("E4_DESCRI")[1] , /*lPixel*/ , /* {|| }*/ )
    TRCell():New( oSection ,"DATA_PEDIDO"     ,cAliasTMP ,"DATA DO PEDIDO"            , PesqPict( "SC5" , "C5_EMISSAO" ) , TamSx3("C5_EMISSAO"  )[1] , /*lPixel*/ , /* {|| }*/ )
    TRCell():New( oSection ,"HORA_PEDIDO"     ,cAliasTMP ,"HORA DO PEDIDO"            , PesqPict( "SC5" , "C5_XHREMIS" ) , TamSx3("C5_XHREMIS"  )[1] , /*lPixel*/ , /* {|| }*/ )
    TRCell():New( oSection ,"MARCA"           ,cAliasTMP ,"MARCA"                     , PesqPict( "SC6" , "C6_XDESMAR" ) , TamSx3("C6_XDESMAR")[1] , /*lPixel*/ , /* {|| }*/ )
    TRCell():New( oSection ,"USUARIO"         ,cAliasTMP ,"USUARIO"                   , PesqPict( "SC6" , "C6_XUSUPVR" )  , TamSx3("C6_XUSUPVR")[1] , /*lPixel*/ , /* {|| }*/ )
    TRCell():New( oSection ,"CGC_CLI"         ,cAliasTMP ,"CNPJ DO CLIENTE"           , PesqPict( "SA1" , "A1_CGC" )      , TamSx3("A1_CGC")[1] , /*lPixel*/ , /* {|| }*/ )
    TRCell():New( oSection ,"COD_CLI"         ,cAliasTMP ,"CODIGO DO CLIENTE"         , PesqPict( "SA1" , "A1_COD" )      , TamSx3("A1_COD")[1] , /*lPixel*/ , /* {|| }*/ )
    TRCell():New( oSection ,"NOME_CLI"        ,cAliasTMP ,"NOME DO CLIENTE"           , PesqPict( "SA1" , "A1_NOME"   )   , TamSx3("A1_NOME"  )[1] , /*lPixel*/ , /* {|| }*/ )
    TRCell():New( oSection ,"CID_CLI"         ,cAliasTMP ,"CIDADE DO CLIENTE"         , PesqPict( "SA1" , "A1_MUN"   )    , TamSx3("A1_MUN"  )[1] , /*lPixel*/ , /* {|| }*/ )
    TRCell():New( oSection ,"EST_CLI"         ,cAliasTMP ,"ESTADO DO CLIENTE"         , PesqPict( "SA1" , "A1_ESTADO" )   , TamSx3("A1_EST")[1] , /*lPixel*/ , /* {|| }*/ )
    TRCell():New( oSection ,"COD_PROD"        ,cAliasTMP ,"CODIGO DO PRODUTO"         , PesqPict( "SC6" , "C6_PRODUTO" )  , TamSx3("C6_PRODUTO"  )[1] , /*lPixel*/ , /* {|| }*/ )
    TRCell():New( oSection ,"DES_PROD"        ,cAliasTMP ,"DESCRICAO DO PRODUTO"      , PesqPict( "SC6" , "C6_DESCRI" )   , TamSx3("C6_DESCRI")[1] , /*lPixel*/ , /* {|| }*/ )
    TRCell():New( oSection ,"MOD_VEI"         ,cAliasTMP ,"MODELO DO VEICULO"         , PesqPict( "SC6" , "C6_XMODVEI" )  , TamSx3("C6_XMODVEI")[1] , /*lPixel*/ , /* {|| }*/ )
    TRCell():New( oSection ,"DES_SEG"         ,cAliasTMP ,"DES_SEG"                   , PesqPict( "SC6" , "C6_XDESSEG" )  , TamSx3("C6_XDESSEG")[1] , /*lPixel*/ , /* {|| }*/ )
    TRCell():New( oSection ,"FAB_MOD"         ,cAliasTMP ,"ANO FAB/MOD"               , PesqPict( "SC6" , "C6_XFABMOD"   ), TamSx3("C6_XFABMOD"  )[1] , /*lPixel*/ , /* {|| }*/ )
    TRCell():New( oSection ,"ANO_MOD"         ,cAliasTMP ,"ANO MODELO"                , PesqPict( "SC6" , "C6_XFABMOD"   ), TamSx3("C6_XFABMOD"  )[1] , /*lPixel*/ , /* {|| }*/ )
    TRCell():New( oSection ,"COR_INT"         ,cAliasTMP ,"COR INTERNA"               , PesqPict( "SC6" , "C6_XCORINT"   ), TamSx3("C6_XCORINT"  )[1] , /*lPixel*/ , /* {|| }*/ )
    TRCell():New( oSection ,"COR_INTD"        ,cAliasTMP ,"DESCRICAO COR INTERNA"     , PesqPict( "VX5" , "VX5_DESCRI"   ), 25 , /*lPixel*/ , /* {|| }*/ )
    TRCell():New( oSection ,"COR_EXT"         ,cAliasTMP ,"COR EXTERNA"               , PesqPict( "SC6" , "C6_XCOREXT" )  , TamSx3("C6_XCOREXT")[1] , /*lPixel*/ , /* {|| }*/ )
    TRCell():New( oSection ,"COR_EXTD"        ,cAliasTMP ,"DESCRICAO COR EXTERNA"     , PesqPict( "VX5" , "VX5_DESCRI" )  , 25, /*lPixel*/ , /* {|| }*/ )
    TRCell():New( oSection ,"QUANTIDADE"      ,cAliasTMP ,"QUANTIDADE"                , PesqPict( "SC6" , "C6_QTDVEN" )  , TamSx3("C6_QTDVEN")[1] , /*lPixel*/ , /* {|| }*/ )
    TRCell():New( oSection ,"QUANT_LIBERADA" ,cAliasTMP ,"QUANT. LIBERADA"           , PesqPict( "SC6" , "C6_QTDLIB" )  , TamSx3("C6_QTDLIB")[1] , /*lPixel*/ , /* {|| }*/ )

    TRCell():New( oSection ,"STATUS"          ,cAliasTMP ,"STATUS"                    ,                                 , 20 , /*lPixel*/ , /* {|| }*/ )
    TRCell():New( oSection ,"CHASSI"          ,cAliasTMP ,"CHASSI"                    , PesqPict( "SC6" , "C6_CHASSI" )  , TamSx3("C6_CHASSI")[1] , /*lPixel*/ , /* {|| }*/ )
    TRCell():New( oSection ,"DATA_FAT"        ,cAliasTMP ,"DATA FATURADO"             , PesqPict( "SC6" , "C6_DATFAT"   ), TamSx3("C6_DATFAT"  )[1] , /*lPixel*/ , /* {|| }*/ )
    TRCell():New( oSection ,"NOTA"            ,cAliasTMP ,"NOTA FISCAL"               , PesqPict( "SC6" , "C6_NOTA" )  , TamSx3("C6_NOTA")[1] , /*lPixel*/ , /* {|| }*/ )
    TRCell():New( oSection ,"SERIE"           ,cAliasTMP ,"SERIE NF"                  , PesqPict( "SC6" , "C6_SERIE" )  , TamSx3("C6_SERIE")[1] , /*lPixel*/ , /* {|| }*/ )
    TRCell():New( oSection ,"PREVISAO"        ,cAliasTMP ,"PREVISAO ENTREGA"          , PesqPict( "SC6" , "C6_XDTPVR" )  , TamSx3("C6_XDTPVR")[1] , /*lPixel*/ , /* {|| }*/ )
    TRCell():New( oSection ,"ENTREGA"         ,cAliasTMP ,"DATA DE ENTREGA"           , PesqPict( "SC6" , "C6_ENTREG" )  , TamSx3("C6_ENTREG")[1] , /*lPixel*/ , /* {|| }*/ )
    TRCell():New( oSection ,"ATRASO"          ,cAliasTMP ,"DIAS DE ATRASO"            ,                                 ,                        3, /*lPixel*/ , /* {|| }*/ )

    oReport:PrintDialog()

Return

//----------------------------------------------------------
Static Function  ReportPrint(oReport)
    Local oSection     := oReport:Section(1)
    Local cStatus := ""

    If empty(MV_PAR02) 
       msginfo("Parametro de Numero de Pedido Até não pode ser em branco!")
       Return .f.
    Endif

    If empty(MV_PAR04) 
       msginfo("Parametro de Numero da Nota Até não pode ser em branco!")
       Return .f.
    Endif

    If empty(MV_PAR06) 
       msginfo("Parametro de Série Até não pode ser em branco!")
       Return .f.
    Endif

    If empty(MV_PAR08) 
       msginfo("Parametro de Cliente Até não pode ser em branco!")
       Return .f.
    Endif

    If empty(MV_PAR09) .or. empty(MV_PAR10)
       msginfo("Parametro de Data de Emissão não pode ser em branco!")
       Return .f.
    Endif

    //Monta Tmp
    zTmpQry()

	oReport:SetMeter( Contar(cAliasTMP,"!Eof()") )
	// Secção 1
	oSection:Init()

    DbSelectArea((cAliasTMP))
    (cAliasTMP)->(dbGoTop())
    While (cAliasTMP)->(!EoF()) .And. !oReport:Cancel()
        cStatus := ' '
        If (cAliasTMP)->C6_QTDVEN = (cAliasTMP)->C6_QTDLIB .and. (cAliasTMP)->C6_QTDLIB > 0
           cStatus := "Em Analise"
        Endif
        If (cAliasTMP)->C6_QTDVEN <> (cAliasTMP)->C6_QTDLIB .and. (cAliasTMP)->C6_QTDLIB = 0
           cStatus := "Faturado"
        Endif
        If (cAliasTMP)->C6_QTDVEN <> (cAliasTMP)->C6_QTDLIB .and. (cAliasTMP)->C6_QTDLIB > 0
           cStatus := "Atendimento Parcial"
        Endif

        If (cAliasTMP)->C6_BLQ  = 'R'
           cStatus := "Encerrado por Residuo"
        Endif
        
        // Incrementa a mensagem na régua.
        //cStatus := alltrim((cAliasTMP)->C6_NUM) + " - " + alltrim((cAliasTMP)->C6_PEDCLI )
        oReport:IncMeter()
      
        oSection:Cell( "PED_CLI"         ):SetValue( Alltrim(      (cAliasTMP)->C6_PEDCLI     ) )
        oSection:Cell( "PED_TOT"         ):SetValue( Alltrim(      (cAliasTMP)->C6_NUM        ) )
        oSection:Cell( "COND_PGTO"       ):SetValue( Alltrim(      (cAliasTMP)->COND_PGTO     ) )
        oSection:Cell( "DATA_PEDIDO"     ):SetValue( Alltrim(      (cAliasTMP)->EMISSAO       ) )
        oSection:Cell( "HORA_PEDIDO"     ):SetValue( Alltrim(      (cAliasTMP)->C5_XHREMIS    ) )  
        oSection:Cell( "MARCA"           ):SetValue( Alltrim(      (cAliasTMP)->C6_XDESMAR    ) )     
        oSection:Cell( "USUARIO"         ):SetValue( Alltrim(      (cAliasTMP)->C6_XUSUPVR     ) ) 
        oSection:Cell( "CGC_CLI"         ):SetValue( Alltrim(      (cAliasTMP)->A1_CGC        ) )
        oSection:Cell( "COD_CLI"         ):SetValue( Alltrim(      (cAliasTMP)->A1_COD        ) )
        oSection:Cell( "NOME_CLI"        ):SetValue( Alltrim(      (cAliasTMP)->A1_NOME       ) )
        oSection:Cell( "CID_CLI"         ):SetValue( Alltrim(      (cAliasTMP)->A1_MUN        ) )  
        oSection:Cell( "EST_CLI"         ):SetValue( Alltrim(      (cAliasTMP)->A1_EST    ) )     
        oSection:Cell( "COD_PROD"        ):SetValue( Alltrim(      (cAliasTMP)->C6_PRODUTO    ) )  
        oSection:Cell( "DES_PROD"        ):SetValue( Alltrim(      (cAliasTMP)->C6_DESCRI     ) )     
        oSection:Cell( "MOD_VEI"         ):SetValue( Alltrim(      (cAliasTMP)->C6_XMODVEI    ) )
        oSection:Cell( "DES_SEG"         ):SetValue( Alltrim(      (cAliasTMP)->C6_XDESSEG    ) )
        oSection:Cell( "FAB_MOD"         ):SetValue( Alltrim(      (cAliasTMP)->C6_XFABMOD    ) )
        oSection:Cell( "ANO_MOD"         ):SetValue( Alltrim(      (cAliasTMP)->C6_ANOMOD     ) )
        oSection:Cell( "COR_INT"         ):SetValue( Alltrim(      (cAliasTMP)->C6_XCORINT    ) )  
        oSection:Cell( "COR_INTD"        ):SetValue( Alltrim(      (cAliasTMP)->DESCCORINT    ) )     
 
        oSection:Cell( "COR_EXT"         ):SetValue( Alltrim(      (cAliasTMP)->C6_XCOREXT    ) )     
        oSection:Cell( "COR_EXTD"        ):SetValue( Alltrim(      (cAliasTMP)->DESCCOREXT    ) )   
        oSection:Cell( "QUANTIDADE"      ):SetValue(               (cAliasTMP)->C6_QTDVEN     )   
        oSection:Cell( "QUANT_LIBERADA"  ):SetValue(               (cAliasTMP)->C6_QTDLIB     )   

        oSection:Cell( "STATUS"          ):SetValue(               cStatus    )   

        oSection:Cell( "CHASSI"          ):SetValue( Alltrim(      (cAliasTMP)->C6_CHASSI     ) ) 
 
        oSection:Cell( "DATA_FAT"        ):SetValue( Alltrim(      (cAliasTMP)->C6_DATFAT     ) )  

        oSection:Cell( "NOTA"            ):SetValue( Alltrim(      (cAliasTMP)->C6_NOTA       ) )     
        oSection:Cell( "SERIE"           ):SetValue( Alltrim(      (cAliasTMP)->C6_SERIE      ) ) 
        oSection:Cell( "PREVISAO"        ):SetValue( Alltrim(      (cAliasTMP)->C6_XDTPVR     ) ) 
        oSection:Cell( "ENTREGA"         ):SetValue( Alltrim(      (cAliasTMP)->C6_ENTREG     ) )  
        oSection:Cell( "ATRASO"          ):SetValue( (             (cAliasTMP)->C6_ATRASO     ) ) 

        oSection:PrintLine()	

	    (cAliasTMP)->(dbSkip() )
	
	EndDo               
	oSection:Finish()	           

Return

//----------------------------------------------------------
Static Function zTmpQry()
    Local cQuery    := ""

	If Select( cAliasTMP ) > 0
		(cAliasTMP)->(DbCloseArea())
	EndIf

    cQuery := " "
    cQuery += CRLF + " SELECT SC6.C6_NUM,SC6.C6_ITEM, SC6.C6_PEDCLI , SC5.C5_CONDPAG, SE4.E4_DESCRI AS COND_PGTO , SC6.C6_XDESMAR,"
    cQuery += CRLF + " SUBSTR(C5_EMISSAO,7,2)||'/'||SUBSTR(C5_EMISSAO,5,2)||'/'||SUBSTR(C5_EMISSAO,1,4) AS EMISSAO, C5_XHREMIS ,  "
    cQuery += CRLF + " SA1.A1_COD, SA1.A1_NOME, SA1.A1_CGC, SA1.A1_MUN, SA1.A1_EST , SA1.A1_CGC, SC6.C6_XUSUPVR , "
    cQuery += CRLF + " SUBSTR(C6_DATFAT,7,2)||'/'||SUBSTR(C6_DATFAT,5,2)||'/'||SUBSTR(C6_DATFAT,1,4) AS C6_DATFAT, "
    cQuery += CRLF + " C6_SERIE , C6_NOTA, "
    cQuery += CRLF + " SC6.C6_PRODUTO , SC6.C6_DESCRI , SC6.C6_XMODVEI , SC6.C6_XDESSEG , SC6.C6_XFABMOD, SC6.C6_XCORINT, SC6.C6_XCOREXT, SC6.C6_CHASSI , "
    cQuery += CRLF + " SUBSTR(SC6.C6_XFABMOD,5,4) AS C6_ANOMOD , 
    cQuery += CRLF + " SUBSTR(C6_XDTPVR,7,2)||'/'||SUBSTR(C6_XDTPVR,5,2)||'/'||SUBSTR(C6_XDTPVR,1,4) AS C6_XDTPVR, "
    cQuery += CRLF + " SUBSTR(C6_ENTREG,7,2)||'/'||SUBSTR(C6_ENTREG,5,2)||'/'||SUBSTR(C6_ENTREG,1,4) AS  C6_ENTREG , " 
    cQuery += CRLF + " COALESCE( TRUNC(SC6.C6_ENTREG - SC6.C6_XDTPVR), 0 ) AS C6_ATRASO , SC6.C6_XCODPVR, C6_QTDVEN, C6_QTDLIB, C6_BLQ, "
    cQuery += CRLF + " SUBSTR( VX5EXT.VX5_DESCRI  ,1, 20 ) DESCCOREXT , "
	cQuery += CRLF + " SUBSTR( VX5INT.VX5_DESCRI  ,1, 20 ) DESCCORINT "

    cQuery += CRLF + " 			FROM " + RetSQLName( 'SC6' ) + " SC6"

    cQuery += CRLF + "INNER JOIN " + RetSQLName( 'SC5' ) + " SC5"
    cQuery += CRLF + "		ON  SC5.C5_FILIAL = SC6.C6_FILIAL "
    cQuery += CRLF + "		AND SC5.C5_NUM    = SC6.C6_NUM "
    cQuery += CRLF + "		AND SC5.D_E_L_E_T_ = ' ' "

    cQuery += CRLF + "LEFT JOIN " + RetSQLName( 'SE4' ) + " SE4"
    cQuery += CRLF + "		ON SE4.E4_CODIGO = SC5.C5_CONDPAG"
    cQuery += CRLF + "		AND	SE4.D_E_L_E_T_ = ' '"

    cQuery += CRLF + "INNER JOIN " + RetSQLName( 'SA1' ) + " SA1"
    cQuery += CRLF + "		ON  SA1.A1_COD = SC5.C5_CLIENTE "
    cQuery += CRLF + "      AND SA1.A1_LOJA = SC5.C5_LOJACLI "
    cQuery += CRLF + "		AND SA1.D_E_L_E_T_ = ' ' "

    cQuery +=	CRLF +	" LEFT JOIN " + RetSqlName("VX5") + " VX5INT ON VX5INT.VX5_FILIAL = '" + xFilial("VX5") + "' AND VX5INT.VX5_CHAVE = '066' AND VX5INT.VX5_CODIGO = SC6.C6_XCORINT AND VX5INT.D_E_L_E_T_ = ' ' " 
	cQuery +=	CRLF +	" LEFT JOIN " + RetSqlName("VX5") + " VX5EXT ON VX5EXT.VX5_FILIAL = '" + xFilial("VX5") + "' AND VX5EXT.VX5_CHAVE = '067' AND VX5EXT.VX5_CODIGO = SC6.C6_XCOREXT AND VX5EXT.D_E_L_E_T_ = ' ' " 

    cQuery += CRLF + " 	WHERE   SC6.D_E_L_E_T_ = ' '"
    cQuery += CRLF + "              AND SC6.C6_NUM     BETWEEN '" + MV_PAR01 +  "' AND '" + MV_PAR02 +"'"
    cQuery += CRLF + "              AND SC6.C6_NOTA    BETWEEN '" + MV_PAR03 +  "' AND '" + MV_PAR04 +"'"
    cQuery += CRLF + "              AND SC6.C6_SERIE   BETWEEN '" + MV_PAR05 +  "' AND '" + MV_PAR06 +"'"
    cQuery += CRLF + "              AND SC5.C5_CLIENTE BETWEEN '" + MV_PAR07 +  "' AND '" + MV_PAR08 +"'"
    cQuery += CRLF + "              AND SC5.C5_EMISSAO BETWEEN '" + dtos(MV_PAR09) +  "' AND '" + dtos(MV_PAR10) +"'"
    if MV_PAR11 = 1 //Pedidos em aberto
       cQuery += CRLF + "           AND SC6.C6_NOTA = ' ' "
    ElseIf MV_PAR11 = 2 //Pedidos Fatuados
            cQuery += CRLF + "           AND SC6.C6_NOTA <> ' ' "
    Endif
    cQuery += CRLF + " 			ORDER BY SC6.C6_NUM , SC6.C6_ITEM"

    // Executa a consulta.
	DbUseArea( .T., "TOPCONN", TcGenQry(,,cQuery), cAliasTMP, .T., .T. )

Return
