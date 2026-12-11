#Include 'Protheus.ch'
#Include 'Topconn.ch'
#Include "TOTVS.CH"
/*
=====================================================================================
Programa.:              ZPECR026
Autor....:              CAOA - Evandro A Mariano dos Santos 
Data.....:              16/11/26
Descricao / Objetivo:   Relatorio PURCHASE LIST
Doc. Origem:            
Solicitante:            
Uso......:              
Obs......:
=====================================================================================
*/

User Function ZPECR026()

	Processa({|| U_RZPECR26()}	,"Aguarde... Geracao do Relatorio")

Return

User Function RZPECR26()
	Local aArea		  	:= GetArea()
	Local cQuery	  	:= ""
	Local cAliasTRB		:= GetNextAlias()
	Local cArquivo	  	:= GetTempPath()+'PURCHASE_LIST'+SUBSTRING(dtoc(date()),1,2)+SUBSTRING(dtoc(date()),4,2)+SUBSTRING(dtoc(date()),9,2)+'_'+SUBSTRING(time(),1,2) +SUBSTRING(time(),4,2) +SUBSTRING(time(),7,2)+'.xml'
	Local oFWMsExcel
	Local oExcel
	Local aParamBox 	:= {}
	Local aRet 			:= {}
	Local nTotReg		:= 0
	Local nRegAtual		:= 0
	//Local cDescri 		:=  ""

	aAdd(aParamBox, {1 ,"Data De:" 		,cTod("")						,""  ,"",""   ,"", 80	,.T.}) // Tipo caractere
	aAdd(aParamBox, {1 ,"Data Ate:" 	,cTod("")						,""  ,"",""   ,"", 80	,.T.}) // Tipo caractere
	aAdd(aParamBox, {1 ,"Pedido:" 		,Space(TamSX3("B1_COD"    )[1])	,"@!","","SB1","", 80	,.F.}) // Tipo caractere
	aAdd(aParamBox, {1 ,"Marca:"    	,Space(TamSX3("D1_DOC"    )[1])	,"@!","","SD1","", 80	,.F.}) // Tipo caractere
	aAdd(aParamBox, {1 ,"CNPJ:"	    	,Space(TamSX3("D1_SERIE"  )[1])	,"@!","",""   ,"", 80	,.F.}) // Tipo caractere

	If ParamBox(aParamBox,"Parametros para geracao do Arquivo...",@aRet)

		//Criando o objeto que irá gerar o conteúdo do Excel
		oFWMsExcel := FWMSExcel():New()

		//Aba - Gympass
		oFWMsExcel:AddworkSheet("Relatorio")
	
		//Criando a Tabela

		oFWMsExcel:AddTable(  "Relatorio" , "Planilha01")
		oFWMsExcel:AddColumn( "Relatorio" , "Planilha01" , "Filial"             , 1 )
		oFWMsExcel:AddColumn( "Relatorio" , "Planilha01" , "Marca"              , 1 )
		oFWMsExcel:AddColumn( "Relatorio" , "Planilha01" , "Produto"            , 1 )
		oFWMsExcel:AddColumn( "Relatorio" , "Planilha01" , "Descricao"          , 1 )
		oFWMsExcel:AddColumn( "Relatorio" , "Planilha01" , "Estoque"            , 1 )
		oFWMsExcel:AddColumn( "Relatorio" , "Planilha01" , "Compras"            , 1 )
		oFWMsExcel:AddColumn( "Relatorio" , "Planilha01" , "Qtde Separada"      , 1 )
		oFWMsExcel:AddColumn( "Relatorio" , "Planilha01" , "Qtde Pedida"        , 1 )
		oFWMsExcel:AddColumn( "Relatorio" , "Planilha01" , "BO"         		, 1 )

		If Select( (cAliasTRB) ) > 0
			(cAliasTRB)->(DbCloseArea())
		EndIf

		/*cQuery := "	"																										+ CRLF
		cQuery += "SELECT "																									+ CRLF
		cQuery += "    SB9.B9_FILIAL  AS FILIAL, "																			+ CRLF
		cQuery += "    SB1.B1_ITEMCC  AS MARCA, "																			+ CRLF
		cQuery += "    SB9.B9_COD     AS CODIGO, "																			+ CRLF
		cQuery += "    SB1.B1_DESC    AS DESCRICAO, "																		+ CRLF
		cQuery += "    SB9.B9_QINI    AS ESTOQUE, "																			+ CRLF
		cQuery += "    (SC7.C7_QUANT - SC7.C7_QUJE) AS COMPRADO, "															+ CRLF
		cQuery += "    SUM(CASE WHEN VS1.VS1_STATUS = '4' THEN NVL(VS3.VS3_QTDITE, 0) ELSE 0 END) AS QTD_SEP, "				+ CRLF
		cQuery += "    SUM(CASE WHEN VS1.VS1_STATUS = '0' THEN NVL(VS3.VS3_QTDITE, 0) ELSE 0 END) AS QTD_PED, "				+ CRLF
		cQuery += "    (SELECT " 																							+ CRLF  //+ LEADING(VS1) USE_NL(VS1 VS3) INDEX(VS1) INDEX(VS3) 
		cQuery += "        SUM(VS3.VS3_QTDITE) AS VS3_QTDITE " 																+ CRLF
		cQuery += "    FROM " +  RetSQLName("VS1") + " VS1 " 																+ CRLF
		cQuery += "        INNER JOIN " +  RetSQLName("VS3") + " VS3 " 														+ CRLF
		cQuery += "            ON VS3.VS3_FILIAL = VS1.VS1_FILIAL " 														+ CRLF
		cQuery += "            AND VS3.VS3_NUMORC = VS1.VS1_NUMORC " 														+ CRLF
		cQuery += "            AND VS3.D_E_L_E_T_ = ' ' " 																	+ CRLF
		cQuery += "    WHERE VS1.VS1_FILIAL = '"+FwXFilial("VS1")+"' " 														+ CRLF
		cQuery += "        AND VS1.D_E_L_E_T_ = ' ' " 																		+ CRLF
		cQuery += "        AND VS1.VS1_STATUS IN ('0', '3') " 																+ CRLF
		cQuery += "        AND VS3.VS3_CODITE = SB9.B9_COD " 																+ CRLF
		cQuery += "    GROUP BY VS3.VS3_CODITE) AS BO " 																	+ CRLF
		cQuery += "FROM " +  RetSQLName("SB9") + " SB9 " 																	+ CRLF
		cQuery += "INNER JOIN " +  RetSQLName("SB1") + " SB1 "																+ CRLF
		cQuery += "    ON SB1.D_E_L_E_T_ = ' ' "																			+ CRLF
		cQuery += "    AND SUBSTR(SB1.B1_FILIAL, 1, 6) = SUBSTR(SB9.B9_FILIAL, 1, 6) "										+ CRLF
		cQuery += "    AND SB1.B1_COD = SB9.B9_COD "																		+ CRLF
		cQuery += "INNER JOIN " +  RetSQLName("SC7") + " SC7 "																+ CRLF
		cQuery += "    ON SC7.D_E_L_E_T_ = ' ' "																			+ CRLF
		cQuery += "    AND SUBSTR(SC7.C7_FILIAL, 1, 6) = SUBSTR(SB9.B9_FILIAL, 1, 6) "										+ CRLF
		cQuery += "    AND SC7.C7_PRODUTO = SB9.B9_COD "																	+ CRLF
		cQuery += "    AND (SC7.C7_QUANT - SC7.C7_QUJE) > 0 "																+ CRLF
		cQuery += "    AND SC7.C7_EMISSAO BETWEEN '"+DTOS(mv_par01)+"' AND '"+DTOS(MV_PAR02)+"' "							+ CRLF
		cQuery += "INNER JOIN " +  RetSQLName("VS3") + " VS3 "																+ CRLF
		cQuery += "    ON VS3.VS3_FILIAL = '"+FwXFilial("VS3")+"' " 														+ CRLF
		cQuery += "    AND VS3.VS3_CODITE = SB9.B9_COD "																	+ CRLF
		cQuery += "    AND VS3.D_E_L_E_T_ = ' ' "																			+ CRLF
		cQuery += "INNER JOIN " +  RetSQLName("VS1") + " VS1 " 																+ CRLF
		cQuery += "    ON VS1.VS1_FILIAL = VS3.VS3_FILIAL "																	+ CRLF
		cQuery += "    AND VS1.VS1_NUMORC = VS3.VS3_NUMORC "																+ CRLF
		cQuery += "    AND VS1.VS1_STATUS IN ('4', '0') "																	+ CRLF
		cQuery += "    AND VS1.D_E_L_E_T_ = ' ' "																			+ CRLF
		cQuery += "WHERE SB9.D_E_L_E_T_ = ' ' "																				+ CRLF
		cQuery += "    AND SB9.B9_FILIAL = '"+FwXFilial("SB9")+"' " 														+ CRLF
		cQuery += "    AND SB9.B9_LOCAL IN ('02', '10', '11', '90')"														+ CRLF
		cQuery += "    AND SB9.B9_DATA = TO_CHAR(TRUNC(TO_DATE("+DTOS( mv_par01 )+", 'YYYYMMDD'), 'MM') - 1, 'YYYYMMDD')" 	+ CRLF
		cQuery += "    AND SB1.B1_ITEMCC = 'CH' "																		  	+ CRLF
		cQuery += "GROUP BY "																								+ CRLF
		cQuery += "    SB9.B9_FILIAL, "																						+ CRLF
		cQuery += "    SB9.B9_COD, "																						+ CRLF
		cQuery += "    SB1.B1_DESC, "																						+ CRLF
		cQuery += "    SB9.B9_QINI, "																						+ CRLF
		cQuery += "    (SC7.C7_QUANT - SC7.C7_QUJE), "																		+ CRLF
		cQuery += "    SB1.B1_ITEMCC "																						+ CRLF
		cQuery += "ORDER BY SB9.B9_COD "																					+ CRLF*/

		cQuery := "	"																											+ CRLF
		cQuery += "WITH "																										+ CRLF
		cQuery += "BO AS ( "																									+ CRLF
		cQuery += "    SELECT "																									+ CRLF
		cQuery += "        VS3.VS3_CODITE, "																					+ CRLF
		cQuery += "        SUM(VS3.VS3_QTDITE) AS VS3_QTDITE "																	+ CRLF
		cQuery += "    FROM " +  RetSQLName("VS1") + " VS1 "																	+ CRLF
		cQuery += "        INNER JOIN " +  RetSQLName("VS3") + " VS3 "															+ CRLF
		cQuery += "            ON VS3.VS3_FILIAL = '"+FwXFilial("VS3")+"' "														+ CRLF
		cQuery += "            AND VS3.VS3_NUMORC = VS1.VS1_NUMORC "															+ CRLF
		cQuery += "            AND VS3.D_E_L_E_T_ = ' ' "																		+ CRLF
		cQuery += "    WHERE VS1.VS1_FILIAL = '"+FwXFilial("VS1")+"' "															+ CRLF
		cQuery += "            AND ( "																							+ CRLF
		cQuery += "                (VS1.VS1_STATUS = '0' AND VS1.VS1_XBO = ' ') OR "											+ CRLF
		cQuery += "                (VS1.VS1_STATUS = '3') OR "																	+ CRLF
		cQuery += "                (VS1.VS1_STATUS = '0' AND VS1.VS1_XBO = 'S') "												+ CRLF
		cQuery += "                ) "																							+ CRLF
		cQuery += "            AND VS1.D_E_L_E_T_ = ' ' "																		+ CRLF
		cQuery += "    GROUP BY VS3.VS3_CODITE "																				+ CRLF
		cQuery += "), "																											+ CRLF
		cQuery += "EST AS ( "																									+ CRLF
		cQuery += "    SELECT "																									+ CRLF
		cQuery += "	    SB9.B9_FILIAL, "																						+ CRLF
		cQuery += "		SB9.B9_COD, "																							+ CRLF
		cQuery += "		SUM(SB9.B9_QINI) AS ESTOQUE "																			+ CRLF
		cQuery += "    FROM " +  RetSQLName("SB9") + " SB9 "																	+ CRLF
		cQuery += "    WHERE SB9.B9_FILIAL = '"+FwXFilial("SB9")+"' "															+ CRLF
		cQuery += "        AND SB9.B9_LOCAL IN ('02', '10', '11', '90') "														+ CRLF
		cQuery += "        AND SB9.B9_DATA = TO_CHAR(TRUNC(TO_DATE('"+DTOS(mv_par01)+"', 'YYYYMMDD'), 'MM') - 1, 'YYYYMMDD') "	+ CRLF
		cQuery += "        AND SB9.D_E_L_E_T_ = ' ' "																			+ CRLF
		cQuery += "    GROUP BY SB9.B9_FILIAL, SB9.B9_COD "																		+ CRLF
		cQuery += "), "																											+ CRLF
		cQuery += "COMPRAS AS ( "																								+ CRLF
		cQuery += "    SELECT "																									+ CRLF
		cQuery += "	    SC7.C7_PRODUTO, "																						+ CRLF
		cQuery += "		SUM(SC7.C7_QUANT - SC7.C7_QUJE) AS COMPRADO "															+ CRLF
		cQuery += "    FROM " +  RetSQLName("SC7") + " SC7 "																	+ CRLF
		cQuery += "    WHERE SC7.C7_FILIAL = '"+FwXFilial("SC7")+"' "															+ CRLF
		cQuery += "        AND (SC7.C7_QUANT - SC7.C7_QUJE) > 0 "																+ CRLF
		cQuery += "        AND SC7.C7_EMISSAO BETWEEN '"+DTOS(mv_par01)+"' AND '"+DTOS(mv_par02)+"' "							+ CRLF
		cQuery += "        AND SC7.D_E_L_E_T_ = ' ' "																			+ CRLF
		cQuery += "    GROUP BY SC7.C7_PRODUTO "																				+ CRLF
		cQuery += "), "																											+ CRLF
		cQuery += "ORC AS ( "																									+ CRLF
		cQuery += "    SELECT "																									+ CRLF
		cQuery += "	    VS3.VS3_CODITE, "																						+ CRLF
		cQuery += "        SUM(CASE WHEN VS1.VS1_STATUS = '4' THEN NVL(VS3.VS3_QTDITE, 0) ELSE 0 END) AS QTD_SEP, "				+ CRLF
		cQuery += "        SUM(CASE WHEN VS1.VS1_STATUS = '0' THEN NVL(VS3.VS3_QTDITE, 0) ELSE 0 END) AS QTD_PED "				+ CRLF
		cQuery += "    FROM " +  RetSQLName("VS3") + " VS3 "																	+ CRLF
		cQuery += "    INNER JOIN " +  RetSQLName("VS1") + " VS1 "																+ CRLF
		cQuery += "        ON VS1.VS1_FILIAL = VS3.VS3_FILIAL "																	+ CRLF
		cQuery += "        AND VS1.VS1_NUMORC = VS3.VS3_NUMORC "																+ CRLF
		cQuery += "        AND VS1.D_E_L_E_T_ = ' ' "																			+ CRLF
		cQuery += "    WHERE VS3.VS3_FILIAL = '"+FwXFilial("VS3")+"' "															+ CRLF
		cQuery += "        AND VS1.VS1_STATUS IN ('4', '0') "																	+ CRLF
		cQuery += "        AND VS3.D_E_L_E_T_ = ' ' "																			+ CRLF
		cQuery += "    GROUP BY VS3.VS3_CODITE "																				+ CRLF
		cQuery += ") "																											+ CRLF
		cQuery += "SELECT "																										+ CRLF
		cQuery += "    EST.B9_FILIAL          AS FILIAL, "																		+ CRLF
		cQuery += "    SB1.B1_ITEMCC          AS MARCA, "																		+ CRLF
		cQuery += "    EST.B9_COD             AS CODIGO, "																		+ CRLF
		cQuery += "    SB1.B1_DESC            AS DESCRICAO, "																	+ CRLF
		cQuery += "    EST.ESTOQUE			  AS ESTOQUE, "																		+ CRLF
		cQuery += "    COMPRAS.COMPRADO       AS COMPRADO, "																	+ CRLF
		cQuery += "    ORC.QTD_SEP            AS QTD_SEP, "																	 	+ CRLF
		cQuery += "    ORC.QTD_PED            AS QTD_PED, "																		+ CRLF
		cQuery += "    NVL(BO.VS3_QTDITE, 0)  AS BO "																			+ CRLF
		cQuery += "FROM EST "																									+ CRLF
		cQuery += "INNER JOIN " +  RetSQLName("SB1") + " SB1 "																	+ CRLF
		cQuery += "    ON SUBSTR(SB1.B1_FILIAL, 1, 6) = SUBSTR(EST.B9_FILIAL, 1, 6) "											+ CRLF
		cQuery += "    AND SB1.B1_COD = EST.B9_COD "																			+ CRLF
		cQuery += "    AND SB1.D_E_L_E_T_ = ' ' "																				+ CRLF
		cQuery += "INNER JOIN COMPRAS "																							+ CRLF
		cQuery += "    ON COMPRAS.C7_PRODUTO = EST.B9_COD "																		+ CRLF
		cQuery += "INNER JOIN ORC "																								+ CRLF
		cQuery += "    ON ORC.VS3_CODITE = EST.B9_COD "																			+ CRLF
		cQuery += "LEFT JOIN BO "																								+ CRLF
		cQuery += "    ON BO.VS3_CODITE = EST.B9_COD "																			+ CRLF
		cQuery += "WHERE "																										+ CRLF
		cQuery += "    SB1.B1_ITEMCC = 'CH' "																					+ CRLF
		cQuery += "ORDER BY EST.B9_COD "																						+ CRLF

		//Alert("Antes do ChangeQuery " + cQuery)

		//cQuery := ChangeQuery(cQuery)

		//Alert("Passou do ChangeQuery " + cQuery)

		// Executa a consulta.
		DbUseArea( .T., "TOPCONN", TcGenQry(,,cQuery), cAliasTRB, .T., .T. )

		DbSelectArea((cAliasTRB))
		nTotReg := Contar(cAliasTRB,"!Eof()")
		ProcRegua(nTotReg)
		(cAliasTRB)->(dbGoTop())
   
		While !(cAliasTRB)->(EoF())
			//cDescri := Posicione("SB1",1,FWxFilial('SB1') + (cAliasTRB)->DESCRICAO,"B1_DESC")
			// Incrementa a mensagem na régua.
			nRegAtual++
			IncProc("Exportando informacoes para Excel... Registo: " + alltrim(Str(nRegAtual)) + " de "+ alltrim(Str(nTotReg)) )

			oFWMsExcel:AddRow(	"Relatorio","Planilha01",{;
								(cAliasTRB)->FILIAL,;			
								(cAliasTRB)->MARCA,;
								(cAliasTRB)->CODIGO,;
								(cAliasTRB)->DESCRICAO,;
								(cAliasTRB)->ESTOQUE,;
								(cAliasTRB)->COMPRADO,;
								(cAliasTRB)->QTD_SEP,;
								(cAliasTRB)->QTD_PED,;
								(cAliasTRB)->BO})	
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
		
	EndIf

RestArea(aArea)

Return()
