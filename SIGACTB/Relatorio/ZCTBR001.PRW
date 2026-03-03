#Include 'Protheus.ch'
#Include 'Topconn.ch'
#Include "TOTVS.CH"

#define CRLF chr(13) + chr(10)  

/*/{Protheus.doc} ZCTBR001
    Mapa de Importação
	@type user function
	@author Victor G. Matos
	@since 13/02/2026
	@version version
	@param param_name, param_type, param_descr
	@return return_var, return_type, return_description
	@example
	(examples)
	@see (links_or_references)
/*/
User Function ZCTBR001()

Local aArea		  	:= GetArea()
Local cArquivo	  	:= "" //GetTempPath()+'Mapa'+SUBSTRING(dtoc(date()),1,2)+SUBSTRING(dtoc(date()),4,2)+SUBSTRING(dtoc(date()),9,2)+'_'+SUBSTRING(time(),1,2) +SUBSTRING(time(),4,2) +SUBSTRING(time(),7,2)+'.xml'
Local cExtens       := "Arquivo XML | *.XML"
Local cTitulo	    := "Escolha o caminho para salvar o arquivo!"
Local cMainPath     := "\"
Local aParamBox 	:= {}

Private aRet 		:= {}

aAdd(aParamBox,{ 1 , "Nota Fiscal De:"	, Space(TamSX3("D1_DOC")[1])	, "" , "" , "" , "" , 80 , .F. } ) // [1]
aAdd(aParamBox,{ 1 , "Nota Fiscal Ate:"	, Space(TamSX3("D1_DOC")[1])	, "" , "" , "" , "" , 80 , .F. } ) // [2]
aAdd(aParamBox,{ 1 , "Serie NF:"		, Space(TamSX3("D1_SERIE")[1])	, "" , "" , "" , "" , 80 , .F. } ) // [3]
aAdd(aParamBox,{ 1 , "Emissao NF De:"	, Date() 						, "" , "" , "" , "" , 80 , .T. } ) // [4]
aAdd(aParamBox,{ 1 , "Emissao NF Ate:"	, Date() 						, "" , "" , "" , "" , 80 , .T. } ) // [5]

If ParamBox( aParamBox /*1*/,"ZCTBR001" /*2*/, aRet /*3*/,/*4*/,/*5*/,/*6*/,/*7*/,/*8*/,/*9*/,/*10*/, .T. /*11*/, .T. /*12*/ )

   	cArquivo := cGetFile(cExtens,cTitulo,,cMainPath,.F.,,) + "ZCTBR001.xml"

	If !Empty(cArquivo)

        Processa({|| CTBR001(cArquivo)}	,"Gerando Mapa de Importação..."	)

    EndIf

EndIf

RestArea(aArea)

return

/*/{Protheus.doc} CTBR001
	Processamento do Mapa de Importação
	@type  Static Function
	@author user
	@since 23/02/2026
	@version version
	@param param_name, param_type, param_descr
	@return return_var, return_type, return_description
	@example
	(examples)
	@see (links_or_references)
/*/
Static Function CTBR001(cArquivo)

Local cQuery	  	:= ""
Local cAliasTRB		:= GetNextAlias()
Local oFWMsExcel
Local oExcel
Local _cGrpMot      := AllTrim(SuperGetMV("CMP_GRPMOT",,"2010022001"))
Local _cGrpPec      := AllTrim(SuperGetMV("CMP_GRPPEC",,"2010033001"))
Local _cFilial		:= AllTrim(FWCodFil())

//Criando o objeto que irá gerar o conteúdo do Excel
oFWMsExcel := FWMSExcel():New()

//Aba
oFWMsExcel:AddworkSheet("Mapa de Importacao")

//Criando a Tabela
oFWMsExcel:AddTable("Mapa de Importacao","Mapa")
oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Nr PO"				,1)	// [1]
oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Moeda Origem"			,1) // [2]
oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Valor Moeda Origem"	,1) // [3]
oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Codigo Item"			,1) // [4]
oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Quantidade"			,1) // [5]
oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Nr PLI"				,1) // [6]
oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","HAWB"					,1) // [7]
oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Modal"				,1) // [8]
oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Origem"				,1) // [9]
oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Destino"				,1) // [10]
oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Data Embarque"		,1) // [11]
oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Data Reg DI/DUIMP"	,1) // [12]
oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Nr DI/DUIMP"			,1) // [13]
oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Tx Conv. Moeda"		,1) // [14]
oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Invoice"				,1) // [15]
oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Data Invoice"			,1) // [16]
oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","NF/Serie"				,1) // [17]
oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Valor NF"				,1) // [18]
oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Valor Produto"		,1) // [19]
oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","ICMS"					,1) // [20]
oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","IPI"					,1) // [21]
oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","II"					,1) // [22]
oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","PIS"					,1) // [23]
oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","COFINS"				,1) // [24]
oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Frete"				,1) // [25]
oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","CIF/FOB"				,1) // [26]
oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Data Emissao NF"		,1) // [27]
oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Previsao Entrega"		,1) // [28]
oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Data Entrega"			,1) // [29]

If Select( (cAliasTRB) ) > 0

	(cAliasTRB)->(DbCloseArea())

EndIf

If _cFilial $ _cGrpPec //FRANCO DA ROCHA
	
	cQuery := " " 																									+ CRLF
	cQuery += "SELECT "																								+ CRLF
	cQuery += "    W8_PO_NUM                                                               AS NR_PO, "				+ CRLF
	cQuery += "    W9_MOE_FOB                                                              AS MOEDA_ORI, "			+ CRLF
	cQuery += "    W8_PRECO_R                                                              AS VALOR_MOEDA_ORI, "	+ CRLF
	cQuery += "    W8_COD_I                                                                AS COD_ITEM, "			+ CRLF
	cQuery += "    W8_QTDE                                                                 AS QTD, "				+ CRLF
	cQuery += "    W8_PGI_NUM                                                              AS NR_PLI, " 			+ CRLF // -- MOSTRAR SOMENTE OS QUE NÃO POSSUEM '*' NO INICIO E FIM DO REGISTRO. CASO TENHA '*' DEIXAR EM BRANCO
	cQuery += "    W6_HOUSE                                                                AS HAWB, "				+ CRLF
	cQuery += "    CASE "																							+ CRLF
	cQuery += "        WHEN SW6.W6_VIA_TRA = 'M' THEN 'Marítimo' "													+ CRLF
	cQuery += "        WHEN SW6.W6_VIA_TRA = 'A' THEN 'Aéreo' "														+ CRLF
	cQuery += "        ELSE ' ' "																					+ CRLF
	cQuery += "    END                                                                     AS MODAL, "				+ CRLF // -- SE 'M' Maritimo, SE 'A' Aereo
	cQuery += "    W6_ORIGEM                                                               AS ORIGEM, "				+ CRLF
	cQuery += "    W6_DEST                                                                 AS DESTINO, "			+ CRLF
	cQuery += "    TO_CHAR(TO_DATE(SW6.W6_DT_EMB,'YYYYMMDD'), 'DD/MM/YYYY')                AS DATA_EMBARQUE, "		+ CRLF // TRATAR PARA FORMATO DD/MM/AAAA
	cQuery += "    TO_CHAR(TO_DATE(SW6.W6_DTREG_D,'YYYYMMDD'), 'DD/MM/YYYY')               AS DATA_REG_DUIMP, "		+ CRLF // TRATAR PARA FORMATO DD/MM/AAAA
	cQuery += "    W6_DI_NUM                                                               AS NR_DUIMP, "			+ CRLF
	cQuery += "    W9_TX_FOB                                                               AS TX_CONV_MOEDA, "		+ CRLF
	cQuery += "    W9_INVOICE                                                              AS INVOICE, "			+ CRLF
	cQuery += "    TO_CHAR(TO_DATE(SW9.W9_DT_EMIS,'YYYYMMDD'), 'DD/MM/YYYY')               AS DATA_INVOICE, "		+ CRLF // TRATAR PARA FORMATO DD/MM/AAAA
	cQuery += "    TRIM(D1_DOC) || '/' || TRIM(D1_SERIE)                                   AS DOC_SERIE, "			+ CRLF
	cQuery += "    D1_TOTAL + D1_IPI + D1_VALICM + D1_VALIMP5 + D1_VALIMP6 + D1_DESPESA    AS VALOR_NF, "			+ CRLF
	cQuery += "    D1_VUNIT                                                                AS VALOR_PROD, "			+ CRLF
	cQuery += "    D1_VALICM                                                               AS ICMS, "				+ CRLF
	cQuery += "    D1_VALIPI                                                               AS IPI, "				+ CRLF
	cQuery += "    D1_II                                                                   AS II, "					+ CRLF
	cQuery += "    D1_VALIMP6                                                              AS PIS, "				+ CRLF
	cQuery += "    D1_VALIMP5                                                              AS COFINS, "				+ CRLF
	cQuery += "    WN_FRETE                                                                AS FRETE, "				+ CRLF
	cQuery += "    WN_CIF                                                                  AS CIF_FOB, "			+ CRLF
	cQuery += "    TO_CHAR(TO_DATE(SD1.D1_EMISSAO,'YYYYMMDD'), 'DD/MM/YYYY')               AS EMISSAO, "			+ CRLF //-- TRATAR PARA FORMATO DD/MM/AAAA
	cQuery += "    TO_CHAR(TO_DATE(SW6.W6_DT_ETA,'YYYYMMDD'), 'DD/MM/YYYY')                AS PREV_ENTREGA, "		+ CRLF //-- PREVISAO DE ENTREGA
	cQuery += "    TO_CHAR(TO_DATE(D1_DTDIGIT,'YYYYMMDD'), 'DD/MM/YYYY')                   AS DATA_ENTREGA "		+ CRLF //-- TRATAR PARA FORMATO DD/MM/AAAA
	cQuery += "FROM " +  RetSQLName("SD1") +" SD1 "																	+ CRLF
	cQuery += "    LEFT JOIN " +  RetSQLName("SW8") +" SW8 " 														+ CRLF
	cQuery += "        ON SW8.W8_FILIAL = SD1.D1_FILIAL " 															+ CRLF
	cQuery += "        AND SW8.W8_HAWB = SD1.D1_CONHEC "															+ CRLF
	cQuery += "        AND SW8.W8_COD_I = SD1.D1_COD "																+ CRLF
	cQuery += "        AND SW8.W8_XCASE = SD1.D1_XCASE "															+ CRLF
	cQuery += "        AND SW8.W8_XCONT = SD1.D1_XCONT "															+ CRLF
	cQuery += "        AND SW8.D_E_L_E_T_ = ' ' " 																	+ CRLF
	cQuery += "    LEFT JOIN " +  RetSQLName("SZM") +" SZM " 														+ CRLF
	cQuery += "        ON SZM.ZM_FILIAL = SD1.D1_FILIAL "															+ CRLF
	cQuery += "        AND SZM.ZM_PROD = SD1.D1_COD "																+ CRLF
	cQuery += "        AND SZM.ZM_CONT = SD1.D1_XCONT "																+ CRLF
	cQuery += "        AND SZM.ZM_CASE = SD1.D1_XCASE " 															+ CRLF
	cQuery += "        AND SZM.ZM_POSICAO = SD1.D1_ITEMPC "															+ CRLF
	cQuery += "        AND SZM.D_E_L_E_T_ = ' ' "																	+ CRLF
	cQuery += "    LEFT JOIN " +  RetSQLName("SW9") +" SW9 "														+ CRLF
	cQuery += "        ON SW9.W9_FILIAL = SD1.D1_FILIAL "															+ CRLF
	cQuery += "        AND SW9.W9_HAWB = SD1.D1_CONHEC "															+ CRLF
	cQuery += "        AND SW9.W9_FORN = SD1.D1_FORNECE "															+ CRLF
	cQuery += "        AND SW9.W9_FORLOJ = SD1.D1_LOJA "															+ CRLF
	cQuery += "        AND SW9.D_E_L_E_T_ = ' ' "																	+ CRLF
	cQuery += "    LEFT JOIN " +  RetSQLName("SW6") +" SW6 "														+ CRLF
	cQuery += "        ON SW6.W6_FILIAL = SD1.D1_FILIAL "															+ CRLF
	cQuery += "        AND SW6.W6_HAWB = SD1.D1_CONHEC "															+ CRLF
	cQuery += "        AND SW6.D_E_L_E_T_ = ' ' "																	+ CRLF
	cQuery += "    LEFT JOIN " +  RetSQLName("SWN") +" SWN "														+ CRLF
	cQuery += "        ON SWN.WN_FILIAL = SD1.D1_FILIAL " 															+ CRLF
	cQuery += "        AND SWN.WN_HAWB = SD1.D1_CONHEC " 															+ CRLF
	cQuery += "        AND SWN.WN_XCONT = SD1.D1_XCONT " 															+ CRLF
	cQuery += "        AND SWN.WN_DOC = SD1.D1_DOC " 																+ CRLF
	cQuery += "        AND SWN.WN_SERIE = SD1.D1_SERIE " 															+ CRLF
	cQuery += "        AND SWN.WN_ITEM = SD1.D1_ITEM " 																+ CRLF
	cQuery += "        AND SWN.WN_PRODUTO = SD1.D1_COD " 															+ CRLF
	cQuery += "WHERE   SD1.D1_FILIAL = '" + FWxFilial('SD1') + "' "													+ CRLF
	If  !Empty(aRet[2]) .OR. ( !Empty(aRet[1]) .AND. !Empty(aRet[2]) )
		cQuery += "    AND SD1.D1_DOC BETWEEN '" + aRet[1] + "' AND '" + aRet[2] + "' "								+ CRLF
	EndIf
	If !Empty(aRet[3])
		// Filtra por série da NF, caso os parâmetros tenham sido preenchidos.
		cQuery += "    AND SD1.D1_SERIE = '" + aRet[3] + "' "														+ CRLF
	EndIf
	cQuery += "    AND SD1.D1_EMISSAO BETWEEN '" + DtoS(aRet[4]) + "' AND '" + DtoS(aRet[5]) + "' "					+ CRLF
	cQuery += "    AND SD1.D1_CONHEC <> ' ' "																		+ CRLF // -- Só vai trazer NFs que possuem importação (Notas Filhas)
	cQuery += "    AND SD1.D_E_L_E_T_ = ' ' "																		+ CRLF

elseif _cFilial $ _cGrpMot //MONTADORA
	
	cQuery := " " 																									+ CRLF
	cQuery += "SELECT " 																							+ CRLF
	cQuery += "    W8_PO_NUM                                                               AS NR_PO, " 				+ CRLF 
	cQuery += "    W9_MOE_FOB                                                              AS MOEDA_ORI, " 			+ CRLF
	cQuery += "    W8_PRECO_R                                                              AS VALOR_MOEDA_ORI, "	+ CRLF
	cQuery += "    W8_COD_I                                                                AS COD_ITEM, " 			+ CRLF
	cQuery += "    W8_QTDE                                                                 AS QTD, " 				+ CRLF
	cQuery += "    W8_PGI_NUM                                                              AS NR_PLI, " 			+ CRLF
	cQuery += "    W6_HOUSE                                                                AS HAWB, " 				+ CRLF
	cQuery += "    CASE " 																							+ CRLF
	cQuery += "        WHEN SW6.W6_VIA_TRA = 'M' THEN 'Marítimo' " 													+ CRLF
	cQuery += "        WHEN SW6.W6_VIA_TRA = 'A' THEN 'Aéreo' " 													+ CRLF
	cQuery += "        ELSE ' ' " 																					+ CRLF
	cQuery += "    END                                                                     AS MODAL, " 				+ CRLF
	cQuery += "    W6_ORIGEM                                                               AS ORIGEM, " 			+ CRLF
	cQuery += "    W6_DEST                                                                 AS DESTINO, " 			+ CRLF
	cQuery += "    TO_CHAR(TO_DATE(SW6.W6_DT_EMB,'YYYYMMDD'), 'DD/MM/YYYY')                AS DATA_EMBARQUE, " 		+ CRLF
	cQuery += "    TO_CHAR(TO_DATE(SW6.W6_DTREG_D,'YYYYMMDD'), 'DD/MM/YYYY')               AS DATA_REG_DUIMP, " 	+ CRLF
	cQuery += "    W6_DI_NUM                                                               AS NR_DUIMP, " 			+ CRLF
	cQuery += "    W9_TX_FOB                                                               AS TX_CONV_MOEDA, " 		+ CRLF
	cQuery += "    W9_INVOICE                                                              AS INVOICE, " 			+ CRLF
	cQuery += "    TO_CHAR(TO_DATE(SW9.W9_DT_EMIS,'YYYYMMDD'), 'DD/MM/YYYY')               AS DATA_INVOICE, " 		+ CRLF
	cQuery += "    TRIM(D1_DOC) || '/' || TRIM(D1_SERIE)                                   AS DOC_SERIE, " 			+ CRLF
	cQuery += "    D1_TOTAL + D1_IPI + D1_VALICM + D1_VALIMP5 + D1_VALIMP6 + D1_DESPESA    AS VALOR_NF, " 			+ CRLF
	cQuery += "    D1_VUNIT                                                                AS VALOR_PROD, " 		+ CRLF
	cQuery += "    D1_VALICM                                                               AS ICMS, " 				+ CRLF
	cQuery += "    D1_VALIPI                                                               AS IPI, " 				+ CRLF
	cQuery += "    D1_II                                                                   AS II, " 				+ CRLF
	cQuery += "    D1_VALIMP6                                                              AS PIS, " 				+ CRLF
	cQuery += "    D1_VALIMP5                                                              AS COFINS, " 			+ CRLF
	cQuery += "    WN_FRETE                                                                AS FRETE, " 				+ CRLF
	cQuery += "    WN_CIF                                                                  AS CIF_FOB, " 			+ CRLF
	cQuery += "    TO_CHAR(TO_DATE(SD1.D1_EMISSAO,'YYYYMMDD'), 'DD/MM/YYYY')               AS EMISSAO, " 			+ CRLF
	cQuery += "    TO_CHAR(TO_DATE(SW6.W6_DT_ETA,'YYYYMMDD'), 'DD/MM/YYYY')                AS PREV_ENTREGA, " 		+ CRLF
	cQuery += "    TO_CHAR(TO_DATE(D1_DTDIGIT,'YYYYMMDD'), 'DD/MM/YYYY')                   AS DATA_ENTREGA " 		+ CRLF
	cQuery += "FROM " +  RetSQLName("SD1") +" SD1 "																	+ CRLF
	cQuery += "    LEFT JOIN " +  RetSQLName("SW8") +" SW8 " 														+ CRLF
	cQuery += "        ON SW8.W8_FILIAL = SD1.D1_FILIAL " 															+ CRLF
	cQuery += "        AND SW8.W8_HAWB = SD1.D1_CONHEC " 															+ CRLF
	cQuery += "        AND SW8.W8_COD_I = SD1.D1_COD " 																+ CRLF
	cQuery += "        AND SW8.W8_XCASE = SD1.D1_XCASE " 															+ CRLF
	cQuery += "        AND SW8.W8_XCONT = SD1.D1_XCONT " 															+ CRLF
	cQuery += "        AND SW8.D_E_L_E_T_ = ' ' " 																	+ CRLF
	cQuery += "    LEFT JOIN " +  RetSQLName("SW9") +" SW9 " 														+ CRLF
	cQuery += "        ON SW9.W9_FILIAL = SD1.D1_FILIAL " 															+ CRLF
	cQuery += "        AND SW9.W9_HAWB = SD1.D1_CONHEC " 															+ CRLF
	cQuery += "        AND SW9.W9_FORN = SD1.D1_FORNECE " 															+ CRLF
	cQuery += "        AND SW9.W9_FORLOJ = SD1.D1_LOJA " 															+ CRLF
	cQuery += "        AND SW9.D_E_L_E_T_ = ' ' " 																	+ CRLF
	cQuery += "    LEFT JOIN " +  RetSQLName("SW6") +" SW6 " 														+ CRLF
	cQuery += "        ON SW6.W6_FILIAL = SD1.D1_FILIAL " 															+ CRLF
	cQuery += "        AND SW6.W6_HAWB = SD1.D1_CONHEC " 															+ CRLF
	cQuery += "        AND SW6.D_E_L_E_T_ = ' ' " 																	+ CRLF
	cQuery += "    LEFT JOIN " +  RetSQLName("SWN") +" SWN " 														+ CRLF
	cQuery += "        ON SWN.WN_FILIAL = SD1.D1_FILIAL " 															+ CRLF
	cQuery += "        AND SWN.WN_HAWB = SD1.D1_CONHEC " 															+ CRLF
	cQuery += "        AND SWN.WN_XCONT = SD1.D1_XCONT " 															+ CRLF
	cQuery += "        AND SWN.WN_DOC = SD1.D1_DOC " 																+ CRLF
	cQuery += "        AND SWN.WN_SERIE = SD1.D1_SERIE " 															+ CRLF
	cQuery += "        AND SWN.WN_ITEM = SD1.D1_ITEM " 																+ CRLF
	cQuery += "        AND SWN.WN_PRODUTO = SD1.D1_COD " 															+ CRLF
	cQuery += "        AND SWN.D_E_L_E_T_ = ' ' " 																	+ CRLF
	cQuery += "WHERE   SD1.D1_FILIAL = '" + FWxFilial('SD1') + "' " 												+ CRLF
	If  !Empty(aRet[2]) .OR. ( !Empty(aRet[1]) .AND. !Empty(aRet[2]) )
		cQuery += "    AND SD1.D1_DOC BETWEEN '" + aRet[1] + "' AND '" + aRet[2] + "' "								+ CRLF
	EndIf
	If !Empty(aRet[3])
		// Filtra por série da NF, caso os parâmetros tenham sido preenchidos.
		cQuery += "    AND SD1.D1_SERIE = '" + aRet[3] + "' "														+ CRLF
	EndIf
	cQuery += "    AND SD1.D1_EMISSAO BETWEEN '" + DtoS(aRet[4]) + "' AND '" + DtoS(aRet[5]) + "' " 				+ CRLF
	cQuery += "    AND SD1.D1_CONHEC <> ' ' " 																		+ CRLF // -- Só vai trazer NFs que possuem importação (Notas Filhas)
	cQuery += "    AND SD1.D_E_L_E_T_ = ' ' " 																		+ CRLF

Else
	
	Alert("Filial não cadastrada para execução do relatório!")
	return

EndIf

cQuery := ChangeQuery(cQuery)

// Executa a consulta.
DbUseArea( .T., "TOPCONN", TcGenQry(,,cQuery), cAliasTRB, .T., .T. )

DbSelectArea((cAliasTRB))
(cAliasTRB)->(dbGoTop())

While !(cAliasTRB)->(EoF())

	// Incrementa a mensagem na régua.
	IncProc("Exportando informações para Excel...")

	oFWMsExcel:AddRow("Mapa de Importacao","Mapa",{;
		(cAliasTRB)->NR_PO				,; // [1]
		(cAliasTRB)->MOEDA_ORI			,; // [2]
		(cAliasTRB)->VALOR_MOEDA_ORI	,; // [3]
		(cAliasTRB)->COD_ITEM			,; // [4]
		(cAliasTRB)->QTD				,; // [5]
		Iif( '*' $ (cAliasTRB)->NR_PLI, " ", (cAliasTRB)->NR_PLI )	,; // [6] -- MOSTRAR SOMENTE OS QUE NÃO POSSUEM '*' NO INICIO E FIM DO REGISTRO. CASO TENHA '*' DEIXAR EM BRANCO
		(cAliasTRB)->HAWB				,; // [7]
		(cAliasTRB)->MODAL				,; // [8]
		(cAliasTRB)->ORIGEM				,; // [9]
		(cAliasTRB)->DESTINO			,; // [10]
		(cAliasTRB)->DATA_EMBARQUE		,; // [11]
		(cAliasTRB)->DATA_REG_DUIMP		,; // [12]
		(cAliasTRB)->NR_DUIMP			,; // [13]
		(cAliasTRB)->TX_CONV_MOEDA		,; // [14]
		(cAliasTRB)->INVOICE			,; // [15]
		(cAliasTRB)->DATA_INVOICE		,; // [16]
		(cAliasTRB)->DOC_SERIE			,; // [17]
		(cAliasTRB)->VALOR_NF			,; // [18]
		(cAliasTRB)->VALOR_PROD			,; // [19]
		(cAliasTRB)->ICMS				,; // [20]
		(cAliasTRB)->IPI				,; // [21]
		(cAliasTRB)->II					,; // [22]
		(cAliasTRB)->PIS				,; // [23]
		(cAliasTRB)->COFINS				,; // [24]
		(cAliasTRB)->FRETE				,; // [25]
		(cAliasTRB)->CIF_FOB			,; // [26]
		(cAliasTRB)->EMISSAO			,; // [27]
		(cAliasTRB)->PREV_ENTREGA 		,; // [28] previsao de entrega
		(cAliasTRB)->DATA_ENTREGA 		; // [29]
		})

		(cAliasTRB)->(DbSkip())

EndDo

//Ativando o arquivo e gerando o xml
oFWMsExcel:Activate()
oFWMsExcel:GetXMLFile(cArquivo)

//Abrindo o excel e abrindo o arquivo xml
oExcel := MsExcel():New() 			    //Abre uma nova conexão com Excel
oExcel:WorkBooks:Open(cArquivo) 	    //Abre uma planilha
oExcel:SetVisible(.T.) 				    //Visualiza a planilha
oExcel:Destroy()						//Encerra o processo do gerenciador de tarefas

(cAliasTRB)->(DbCloseArea())

Return
