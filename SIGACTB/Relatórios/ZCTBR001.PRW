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
Local lNF 			:= .T.	

Local nOpc	:= 0
Local cMsg	:= "O relatório será sobre importações:"

Private aRet 		:= {}

// Pergunta
nOpc := Aviso("Mapa de Importação", cMsg, {"Com NF", "Sem NF", "Sair"}, 1, "")

If nOpc == 1

	lNF := .T.

	aAdd(aParamBox,{ 1 , "Emissao NF De:"	     , Date() , "" , "" , "" , "" , 80 , .T. } ) // [1]
	aAdd(aParamBox,{ 1 , "Emissao NF Ate:"	     , Date() , "" , "" , "" , "" , 80 , .T. } ) // [2]

ElseIf nOpc == 2

	lNF := .F.

	aAdd(aParamBox,{ 1 , "Data do Processo De:"  , Date() , "" , "" , "" , "" , 80 , .T. } ) // [1]
	aAdd(aParamBox,{ 1 , "Data do Processo Ate:" , Date() , "" , "" , "" , "" , 80 , .T. } ) // [2]

ElseIf nOpc == 3

	RestArea(aArea)
	return

EndIf

If ParamBox( aParamBox /*1*/,"ZCTBR001" /*2*/, aRet /*3*/,/*4*/,/*5*/,/*6*/,/*7*/,/*8*/,/*9*/,/*10*/, .F. /*11*/, .T. /*12*/ )

   	cArquivo := cGetFile(cExtens,cTitulo,,cMainPath,.F.,,) + "ZCTBR001.xml"

	If !Empty(cArquivo)

        Processa({|| CTBR001( cArquivo , lNF )}	,"Gerando Mapa de Importação..."	)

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
Static Function CTBR001(cArquivo , lNF)

Local cQuery	  	:= ""
Local cAliasTRB		:= GetNextAlias()
Local oFWMsExcel
Local oExcel

//Criando o objeto que irá gerar o conteúdo do Excel
oFWMsExcel := FWMSExcel():New()

//Aba
oFWMsExcel:AddworkSheet("Mapa de Importacao")

If lNF // COM NF

	//Criando a Tabela
	oFWMsExcel:AddTable("Mapa de Importacao","Mapa")
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Nr PO"			  ,1) // [01]
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Moeda Origem"		  ,1) // [02]
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Valor Moeda Origem" ,1) // [03]
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Codigo Item"		  ,1) // [04]
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Quantidade"		  ,1) // [05]
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Nr PLI"			  ,1) // [06]
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","House"			  ,1) // [07]
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Modal"			  ,1) // [08]
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Origem"			  ,1) // [09]
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Destino"			  ,1) // [10]
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Data Embarque"	  ,1) // [11]
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Data Reg DI/DUIMP"  ,1) // [12]
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Nr DI/DUIMP"		  ,1) // [13]
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Tx Conv. Moeda"	  ,1) // [14]
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Invoice"			  ,1) // [15]
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Data Invoice"		  ,1) // [16]
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","NF/Serie"			  ,1) // [17]
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","CIF/FOB"			  ,1) // [18]
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","II"				  ,1) // [19]
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Valor Produto"	  ,1) // [20]
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","IPI"				  ,1) // [21]
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","PIS"				  ,1) // [22]
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","COFINS"			  ,1) // [23]
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","ICMS"				  ,1) // [24]
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Frete"			  ,1) // [25]
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Despesas"			  ,1) // [26]
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Valor NF"			  ,1) // [27]
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Data Emissao NF"	  ,1) // [28]
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Previsao Entrega"	  ,1) // [29]
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Status"			  ,1) // [30]

	If Select( (cAliasTRB) ) > 0

		(cAliasTRB)->(DbCloseArea())

	EndIf

	cQuery := " " 																															+ CRLF
	cQuery += "SELECT DISTINCT " 																											+ CRLF
	cQuery += "    SW8.W8_PO_NUM                                                               						AS NR_PO, "				+ CRLF // [01]
	cQuery += "    SW9.W9_MOE_FOB 																					AS MOEDA_ORI, "			+ CRLF // [02]
	cQuery += "    SW8.W8_PRECO_R 																					AS VALOR_MOEDA_ORI, "	+ CRLF // [03]
	cQuery += "    SW8.W8_COD_I 																					AS COD_ITEM, "			+ CRLF // [04]
	cQuery += "    SW8.W8_QTDE 																						AS QTD, "				+ CRLF // [05]
	cQuery += "    CASE "																													+ CRLF
	cQuery += "        WHEN TRIM(SW8.W8_PGI_NUM) LIKE '*%' OR TRIM(SW8.W8_PGI_NUM) LIKE '%*' THEN ' ' "										+ CRLF
	cQuery += "        ELSE SW8.W8_PGI_NUM "																								+ CRLF
	cQuery += "    END 																								AS NR_PLI, "			+ CRLF // [06]
	cQuery += "    SW6.W6_HOUSE 																					AS HOUSE, "				+ CRLF // [07]
	cQuery += "    CASE "																													+ CRLF
	cQuery += "        WHEN SW6.W6_VIA_TRA = 'M' THEN 'Marítimo' "																			+ CRLF
	cQuery += "        WHEN SW6.W6_VIA_TRA = 'A' THEN 'Aéreo' "																				+ CRLF
	cQuery += "        ELSE ' ' "																											+ CRLF
	cQuery += "    END 																								AS MODAL, "				+ CRLF // [08]
	cQuery += "    SW6.W6_ORIGEM 																					AS ORIGEM, "			+ CRLF // [09]
	cQuery += "    SW6.W6_DEST 																						AS DESTINO, "			+ CRLF // [10]
	cQuery += "    CASE " 																													+ CRLF
	cQuery += "        WHEN LENGTH(TRIM(SW6.W6_DT_EMB)) = 8 THEN TO_CHAR(TO_DATE(SW6.W6_DT_EMB, 'YYYYMMDD'), 'DD/MM/YYYY') "				+ CRLF
	cQuery += "        ELSE NULL " 																											+ CRLF
	cQuery += "    END                                                     											AS DATA_EMBARQUE, "		+ CRLF // [11]
	cQuery += "    CASE " 																													+ CRLF
	cQuery += "        WHEN LENGTH(TRIM(SW6.W6_DTREG_D)) = 8 THEN TO_CHAR(TO_DATE(SW6.W6_DTREG_D, 'YYYYMMDD'), 'DD/MM/YYYY') "				+ CRLF
	cQuery += "        ELSE NULL " 																											+ CRLF
	cQuery += "    END                                                     											AS DATA_REG_DUIMP, "	+ CRLF // [12]
	cQuery += "    SW6.W6_DI_NUM 																					AS NR_DUIMP, "			+ CRLF // [13]
	cQuery += "    SW9.W9_TX_FOB 																					AS TX_CONV_MOEDA, "		+ CRLF // [14]
	cQuery += "    SW9.W9_INVOICE 																					AS INVOICE, "			+ CRLF // [15]
	cQuery += "    CASE " 																													+ CRLF
	cQuery += "        WHEN LENGTH(TRIM(SW9.W9_DT_EMIS)) = 8 THEN TO_CHAR(TO_DATE(SW9.W9_DT_EMIS, 'YYYYMMDD'), 'DD/MM/YYYY') "				+ CRLF
	cQuery += "        ELSE NULL " 																											+ CRLF
	cQuery += "    END                                                     											AS DATA_INVOICE, "		+ CRLF // [16]
	cQuery += "    TRIM(SD1.D1_DOC) || '/' || TRIM(SD1.D1_SERIE) 													AS DOC_SERIE, "			+ CRLF // [17]
	cQuery += "    SWN.WN_CIF 																						AS CIF_FOB, "			+ CRLF // [18]
	cQuery += "    SD1.D1_II 																						AS II, "				+ CRLF // [19]
	cQuery += "    SWN.WN_VALOR 																					AS VALOR_PROD, "		+ CRLF // [20]
	cQuery += "    SD1.D1_VALIPI 																					AS IPI, "				+ CRLF // [21]
	cQuery += "    SD1.D1_VALIMP6 																					AS PIS, "				+ CRLF // [22]
	cQuery += "    SD1.D1_VALIMP5 																					AS COFINS, "			+ CRLF // [23]
	cQuery += "    SD1.D1_VALICM 																					AS ICMS, "				+ CRLF // [24]
	cQuery += "    SWN.WN_FRETE 																					AS FRETE, "				+ CRLF // [25]
	cQuery += "    SD1.D1_DESPESA 																					AS DESPESAS, "			+ CRLF // [26]
	cQuery += "    SWN.WN_VALOR + SD1.D1_VALIPI + SD1.D1_VALICM + SD1.D1_VALIMP5 + SD1.D1_VALIMP6 + SD1.D1_DESPESA 	AS VALOR_NF, "			+ CRLF // [27]
	cQuery += "    TO_CHAR(TO_DATE(SD1.D1_EMISSAO, 'YYYYMMDD'), 'DD/MM/YYYY') 										AS EMISSAO, "			+ CRLF // [28]
	cQuery += "    CASE " 																													+ CRLF
	cQuery += "        WHEN LENGTH(TRIM(SW6.W6_PRVENTR)) = 8 THEN TO_CHAR(TO_DATE(SW6.W6_PRVENTR, 'YYYYMMDD'), 'DD/MM/YYYY') "				+ CRLF
	cQuery += "        ELSE NULL " 																											+ CRLF
	cQuery += "    END                                                     											AS PREV_ENTREGA, "		+ CRLF // [29]
	cQuery += "    CASE "																													+ CRLF
	cQuery += "        WHEN SD1.D1_TESACLA <> ' ' AND SD1.D1_TES = ' ' THEN 'Em Trânsito' "													+ CRLF
	cQuery += "        WHEN SD1.D1_TES <> ' ' THEN 'Recebido em ' || TO_CHAR(TO_DATE(SD1.D1_DTDIGIT,'YYYYMMDD'), 'DD/MM/YYYY') "			+ CRLF
	cQuery += "        ELSE ' ' "																											+ CRLF
	cQuery += "    END 																								AS STATUS "				+ CRLF // [30]
	cQuery += "FROM " +  RetSQLName("SD1") +" SD1 "																							+ CRLF
	cQuery += "    LEFT JOIN " +  RetSQLName("SW6") + " SW6 " 																				+ CRLF
	cQuery += "        ON SW6.W6_FILIAL 	= SD1.D1_FILIAL " 																				+ CRLF
	cQuery += "        AND SW6.W6_HAWB 	= SD1.D1_CONHEC " 																					+ CRLF
	cQuery += "        AND SW6.D_E_L_E_T_ 	= ' ' " 																						+ CRLF
	cQuery += "    LEFT JOIN " +  RetSQLName("SW8") + " SW8 " 																				+ CRLF
	cQuery += "        ON SW8.W8_FILIAL 	= SD1.D1_FILIAL " 																				+ CRLF
	cQuery += "        AND SW8.W8_HAWB 	= SD1.D1_CONHEC " 																					+ CRLF
	cQuery += "        AND SW8.W8_FORN 	= SD1.D1_FORNECE " 																					+ CRLF
	cQuery += "        AND SW8.W8_FORLOJ 	= SD1.D1_LOJA " 																				+ CRLF
	cQuery += "        AND SW8.W8_COD_I 	= SD1.D1_COD " 																					+ CRLF
	cQuery += "        AND SW8.W8_POSICAO 	= SD1.D1_ITEMPC " 																				+ CRLF
	cQuery += "        AND SW8.W8_XCASE 	= SD1.D1_XCASE " 																				+ CRLF
	cQuery += "        AND SW8.W8_XCONT 	= SD1.D1_XCONT " 																				+ CRLF
	cQuery += "        AND SW8.D_E_L_E_T_ 	= ' ' " 																						+ CRLF
	cQuery += "    LEFT JOIN " +  RetSQLName("SW9") + " SW9 " 																				+ CRLF
	cQuery += "        ON SW9.W9_FILIAL 	= SW6.W6_FILIAL " 																				+ CRLF
	cQuery += "        AND SW9.W9_HAWB 	= SW6.W6_HAWB " 																					+ CRLF
	cQuery += "        AND SW9.W9_INVOICE  = SW8.W8_INVOICE " 																				+ CRLF
	cQuery += "        AND SW9.D_E_L_E_T_	= ' ' " 																						+ CRLF
	cQuery += "    LEFT JOIN " +  RetSQLName("SWN") + " SWN " 																				+ CRLF
	cQuery += "        ON SWN.WN_FILIAL 	= SD1.D1_FILIAL " 																				+ CRLF
	cQuery += "        AND SWN.WN_DOC 		= SD1.D1_DOC " 																					+ CRLF
	cQuery += "        AND SWN.WN_SERIE 	= SD1.D1_SERIE " 																				+ CRLF
	cQuery += "        AND SWN.WN_FORNECE	= SD1.D1_FORNECE " 																				+ CRLF
	cQuery += "        AND SWN.WN_LOJA 	= SD1.D1_LOJA " 																					+ CRLF
	cQuery += "        AND SWN.WN_PRODUTO 	= SD1.D1_COD " 																					+ CRLF
	cQuery += "        AND SWN.WN_ITEM 	= SD1.D1_ITEMPC " 																					+ CRLF
	cQuery += "        AND SWN.D_E_L_E_T_ 	= ' ' " 																						+ CRLF
	cQuery += "WHERE   SD1.D1_FILIAL = '" + FWxFilial('SD1') + "' " 																		+ CRLF
	cQuery += "    AND SD1.D1_EMISSAO BETWEEN '" + DtoS(aRet[1]) + "' AND '" + DtoS(aRet[2]) + "' " 										+ CRLF
	cQuery += "    AND SD1.D1_CONHEC <> ' ' " 																								+ CRLF // -- Só vai trazer NFs que possuem importação (Notas Filhas)
	cQuery += "    AND SD1.D_E_L_E_T_ = ' ' " 																								+ CRLF

	cQuery := ChangeQuery(cQuery)

	// Executa a consulta.
	DbUseArea( .T., "TOPCONN", TcGenQry(,,cQuery), cAliasTRB, .T., .T. )

	DbSelectArea((cAliasTRB))
	(cAliasTRB)->(dbGoTop())

	While !(cAliasTRB)->(EoF())

		// Incrementa a mensagem na régua.
		IncProc("Exportando informações para Excel...")

		oFWMsExcel:AddRow("Mapa de Importacao","Mapa",{;
			(cAliasTRB)->NR_PO				,; // [01]
			(cAliasTRB)->MOEDA_ORI			,; // [02] 
			(cAliasTRB)->VALOR_MOEDA_ORI	,; // [03] 
			(cAliasTRB)->COD_ITEM			,; // [04] 
			(cAliasTRB)->QTD				,; // [05] 
			(cAliasTRB)->NR_PLI				,; // [06] Iif( '*' $ (cAliasTRB)->NR_PLI, " ", (cAliasTRB)->NR_PLI )	,; // [6] -- MOSTRAR SOMENTE OS QUE NÃO POSSUEM '*' NO INICIO E FIM DO REGISTRO. CASO TENHA '*' DEIXAR EM BRANCO
			(cAliasTRB)->HOUSE				,; // [07] 
			(cAliasTRB)->MODAL				,; // [08] 
			(cAliasTRB)->ORIGEM				,; // [09] 
			(cAliasTRB)->DESTINO			,; // [10] 
			(cAliasTRB)->DATA_EMBARQUE		,; // [11] 
			(cAliasTRB)->DATA_REG_DUIMP		,; // [12] 
			(cAliasTRB)->NR_DUIMP			,; // [13] 
			(cAliasTRB)->TX_CONV_MOEDA		,; // [14] 
			(cAliasTRB)->INVOICE			,; // [15] 
			(cAliasTRB)->DATA_INVOICE		,; // [16] 
			(cAliasTRB)->DOC_SERIE			,; // [17] 
			(cAliasTRB)->CIF_FOB			,; // [18] 
			(cAliasTRB)->II					,; // [19] 
			(cAliasTRB)->VALOR_PROD			,; // [20] 
			(cAliasTRB)->IPI				,; // [21] 
			(cAliasTRB)->PIS				,; // [22] 
			(cAliasTRB)->COFINS				,; // [23] 
			(cAliasTRB)->ICMS				,; // [24] 
			(cAliasTRB)->FRETE				,; // [25] 
			(cAliasTRB)->DESPESAS			,; // [26] 
			(cAliasTRB)->VALOR_NF			,; // [27] 
			(cAliasTRB)->EMISSAO			,; // [28] 
			(cAliasTRB)->PREV_ENTREGA		,; // [29] 
			(cAliasTRB)->STATUS 			;  // [30]
		})

		(cAliasTRB)->(DbSkip())

	EndDo

Else // SEM NF

	//Criando a Tabela
	oFWMsExcel:AddTable("Mapa de Importacao","Mapa")
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Nr PO"              ,1) // [01]
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Moeda Origem"       ,1) // [02]
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Valor Moeda Origem" ,1) // [03]
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Codigo Item"        ,1) // [04]
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Quantidade"         ,1) // [05]
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Nr PLI"             ,1) // [06]
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","House"              ,1) // [07]
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Modal"              ,1) // [08]
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Origem"             ,1) // [09]
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Destino"            ,1) // [10]
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Data Embarque"      ,1) // [11]
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Data Reg DI/DUIMP"  ,1) // [12]
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Nr DI/DUIMP"        ,1) // [13]
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Tx Conv. Moeda"     ,1) // [14]
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Invoice"            ,1) // [15]
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Data Invoice"       ,1) // [16]
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Previsao Entrega"   ,1) // [17]

	If Select( (cAliasTRB) ) > 0

		(cAliasTRB)->(DbCloseArea())

	EndIf

	cQuery := " " 																												+ CRLF
	cQuery += "SELECT DISTINCT " 																								+ CRLF
	cQuery += "    SW8.W8_PO_NUM                                           AS NR_PO, " 											+ CRLF // [01]
	cQuery += "    SW9.W9_MOE_FOB                                          AS MOEDA_ORI, " 										+ CRLF // [02]
	cQuery += "    SW8.W8_PRECO_R                                          AS VALOR_MOEDA_ORI, "								+ CRLF // [03]
	cQuery += "    SW8.W8_COD_I                                            AS COD_ITEM, " 										+ CRLF // [04]
	cQuery += "    SW8.W8_QTDE                                             AS QTD, " 											+ CRLF // [05]
	cQuery += "    CASE " 																										+ CRLF
	cQuery += "        WHEN TRIM(SW8.W8_PGI_NUM) LIKE '*%' OR TRIM(SW8.W8_PGI_NUM) LIKE '%*' THEN ' ' "							+ CRLF
	cQuery += "        ELSE SW8.W8_PGI_NUM " 																					+ CRLF
	cQuery += "    END                                                     AS NR_PLI, " 										+ CRLF // [06]
	cQuery += "    SW6.W6_HOUSE                                            AS HOUSE, " 											+ CRLF // [07]
	cQuery += "    CASE " 																										+ CRLF
	cQuery += "        WHEN SW6.W6_VIA_TRA = 'M' THEN 'Marítimo' " 																+ CRLF
	cQuery += "        WHEN SW6.W6_VIA_TRA = 'A' THEN 'Aéreo' " 																+ CRLF
	cQuery += "        ELSE ' ' " 																								+ CRLF
	cQuery += "    END                                                     AS MODAL, " 											+ CRLF // [08]
	cQuery += "    SW6.W6_ORIGEM                                           AS ORIGEM, " 										+ CRLF // [09]
	cQuery += "    SW6.W6_DEST                                             AS DESTINO, " 										+ CRLF // [10]
	cQuery += "    CASE " 																										+ CRLF
	cQuery += "        WHEN LENGTH(TRIM(SW6.W6_DT_EMB)) = 8 THEN TO_CHAR(TO_DATE(SW6.W6_DT_EMB, 'YYYYMMDD'), 'DD/MM/YYYY') "	+ CRLF
	cQuery += "        ELSE NULL " 																								+ CRLF
	cQuery += "    END                                                     AS DATA_EMBARQUE, " 									+ CRLF // [11]
	cQuery += "    CASE " 																										+ CRLF
	cQuery += "        WHEN LENGTH(TRIM(SW6.W6_DTREG_D)) = 8 THEN TO_CHAR(TO_DATE(SW6.W6_DTREG_D, 'YYYYMMDD'), 'DD/MM/YYYY') "	+ CRLF
	cQuery += "        ELSE NULL " 																								+ CRLF
	cQuery += "    END                                                     AS DATA_REG_DUIMP, " 								+ CRLF // [12]
	cQuery += "    SW6.W6_DI_NUM                                           AS NR_DUIMP, " 										+ CRLF // [13]
	cQuery += "    SW9.W9_TX_FOB                                           AS TX_CONV_MOEDA, " 									+ CRLF // [14]
	cQuery += "    SW9.W9_INVOICE                                          AS INVOICE, " 										+ CRLF // [15]
	cQuery += "    CASE " 																										+ CRLF
	cQuery += "        WHEN LENGTH(TRIM(SW9.W9_DT_EMIS)) = 8 THEN TO_CHAR(TO_DATE(SW9.W9_DT_EMIS, 'YYYYMMDD'), 'DD/MM/YYYY') "	+ CRLF
	cQuery += "        ELSE NULL " 																								+ CRLF
	cQuery += "    END                                                     AS DATA_INVOICE, " 									+ CRLF // [16]
	cQuery += "    CASE " 																										+ CRLF
	cQuery += "        WHEN LENGTH(TRIM(SW6.W6_PRVENTR)) = 8 THEN TO_CHAR(TO_DATE(SW6.W6_PRVENTR, 'YYYYMMDD'), 'DD/MM/YYYY') "	+ CRLF
	cQuery += "        ELSE NULL " 																								+ CRLF
	cQuery += "    END                                                     AS PREV_ENTREGA " 									+ CRLF // [17]
	cQuery += "FROM " +  RetSQLName("SW8") + " SW8 " 																			+ CRLF
	cQuery += "LEFT JOIN " +  RetSQLName("SW9") + " SW9 " 																		+ CRLF
	cQuery += "     ON SW9.W9_FILIAL  = SW8.W8_FILIAL " 																		+ CRLF
	cQuery += "    AND SW9.W9_HAWB    = SW8.W8_HAWB " 																			+ CRLF
	cQuery += "    AND SW9.W9_INVOICE = SW8.W8_INVOICE " 																		+ CRLF
	cQuery += "    AND SW9.W9_FORN    = SW8.W8_FORN " 																			+ CRLF
	cQuery += "    AND SW9.W9_FORLOJ  = SW8.W8_FORLOJ " 																		+ CRLF
	cQuery += "    AND SW9.D_E_L_E_T_ = ' ' " 																					+ CRLF
	cQuery += "LEFT JOIN " +  RetSQLName("SW6") + " SW6 " 																		+ CRLF
	cQuery += "     ON SW6.W6_FILIAL  = SW9.W9_FILIAL " 																		+ CRLF
	cQuery += "    AND SW6.W6_HAWB    = SW9.W9_HAWB " 																			+ CRLF
	cQuery += "    AND SW6.D_E_L_E_T_ = ' ' " 																					+ CRLF
	cQuery += "WHERE   SW8.W8_FILIAL  = '" + FWxFilial('SW8') + "' " 															+ CRLF
	cQuery += "    AND SW8.D_E_L_E_T_ = ' ' " 																					+ CRLF
	cQuery += "    AND SW6.W6_DT_HAWB BETWEEN '" + DtoS(aRet[1]) + "' AND '" + DtoS(aRet[2]) + "' " 							+ CRLF
	cQuery += "    AND SW6.W6_NF_ENT = ' ' " 																					+ CRLF
	cQuery += "    AND SW6.W6_SE_NF  = ' ' " 																					+ CRLF

	cQuery := ChangeQuery(cQuery)

	// Executa a consulta.
	DbUseArea( .T., "TOPCONN", TcGenQry(,,cQuery), cAliasTRB, .T., .T. )

	DbSelectArea((cAliasTRB))
	(cAliasTRB)->(dbGoTop())

	While !(cAliasTRB)->(EoF())

		// Incrementa a mensagem na régua.
		IncProc("Exportando informações para Excel...")

		oFWMsExcel:AddRow("Mapa de Importacao","Mapa",{;
			(cAliasTRB)->NR_PO             ,; // [01]
			(cAliasTRB)->MOEDA_ORI         ,; // [02]
			(cAliasTRB)->VALOR_MOEDA_ORI   ,; // [03]
			(cAliasTRB)->COD_ITEM          ,; // [04]
			(cAliasTRB)->QTD               ,; // [05]
			(cAliasTRB)->NR_PLI            ,; // [06]
			(cAliasTRB)->HOUSE             ,; // [07]
			(cAliasTRB)->MODAL             ,; // [08]
			(cAliasTRB)->ORIGEM            ,; // [09]
			(cAliasTRB)->DESTINO           ,; // [10]
			(cAliasTRB)->DATA_EMBARQUE     ,; // [11]
			(cAliasTRB)->DATA_REG_DUIMP    ,; // [12]
			(cAliasTRB)->NR_DUIMP          ,; // [13]
			(cAliasTRB)->TX_CONV_MOEDA     ,; // [14]
			(cAliasTRB)->INVOICE           ,; // [15]
			(cAliasTRB)->DATA_INVOICE      ,; // [16]
			(cAliasTRB)->PREV_ENTREGA      ;  // [17]
		})

		(cAliasTRB)->(DbSkip())

	EndDo

EndIf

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
 