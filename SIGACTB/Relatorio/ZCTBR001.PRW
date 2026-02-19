#Include 'Protheus.ch'
#Include 'Topconn.ch'
#Include "TOTVS.CH"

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
Local cQuery	  	:= ""
Local cAliasTRB		:= GetNextAlias()
Local cArquivo	  	:= GetTempPath()+'Mapa'+SUBSTRING(dtoc(date()),1,2)+SUBSTRING(dtoc(date()),4,2)+SUBSTRING(dtoc(date()),9,2)+'_'+SUBSTRING(time(),1,2) +SUBSTRING(time(),4,2) +SUBSTRING(time(),7,2)+'.xml'
Local oFWMsExcel
Local oExcel
Local aParamBox 	:= {}
Local aRet 			:= {}
Local nTotReg		:= 0

aAdd(aParamBox,{ 1 , "Nota Fiscal De:"	, Space(TamSX3("D1_DOC")[1]) 	 , "@!" , "" , "" , "" , 80 , .F. } ) // [1]
aAdd(aParamBox,{ 1 , "Nota Fiscal Ate:"	, Space(TamSX3("D1_DOC")[1]) 	 , "@!" , "" , "" , "" , 80 , .T. } ) // [2]
aAdd(aParamBox,{ 1 , "Emissao NF De:"	, Space(TamSX3("D1_EMISSAO")[1]) , "@!" , "" , "" , "" , 80 , .F. } ) // [3]
aAdd(aParamBox,{ 1 , "Emissao NF Ate:"	, Space(TamSX3("D1_EMISSAO")[1]) , "@!" , "" , "" , "" , 80 , .F. } ) // [4]

If ParamBox(aParamBox,"Parametros para geração do Arquivo...",@aRet)

	//Criando o objeto que irá gerar o conteúdo do Excel
	oFWMsExcel := FWMSExcel():New()

	//Aba - Gympass
	oFWMsExcel:AddworkSheet("Mapa de Importacao")

	//Criando a Tabela
	oFWMsExcel:AddTable("Mapa de Importacao","Mapa")
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Nr PO"				,1)
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Moeda Origem"			,1)
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Valor Moeda Origem"	,1)
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Codigo Item"			,1)
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Quantidade"			,1)
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Nr PLI"				,1)
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","HAWB"					,1)
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Modal"				,1)
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Origem"				,1)
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Destino"				,1)
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Data Embarque"		,1)
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Data Reg DI/DUIMP"	,1)
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Nr DI/DUIMP"			,1)
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Tx Conv. Moeda"		,1)
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Invoice"				,1)
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Data Invoice"			,1)
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","NF/Serie"				,1)
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Valor NF"				,1)
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Valor Produto"		,1)
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","ICMS"					,1)
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","IPI"					,1)
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","II"					,1)
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","PIS"					,1)
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","COFINS"				,1)
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Frete"				,1)
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","CIF/FOB"				,1)
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Data Emissao NF"		,1)
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Previsao Entrega"		,1)
	oFWMsExcel:AddColumn("Mapa de Importacao","Mapa","Data Entrega"			,1)

	If Select( (cAliasTRB) ) > 0

		(cAliasTRB)->(DbCloseArea())

	EndIf

	cQuery := "	"																								+ CRLF
	cQuery += "SELECT RTRIM(SZM.ZM_INVOICE) 											AS INVOICE, " 			+ CRLF
	cQuery += " 		RTRIM(SZM.ZM_NAVIO)  											AS NAVIO, " 			+ CRLF
	cQuery += " 		RTRIM(SZM.ZM_BL)     											AS BL, " 				+ CRLF
	cQuery += " 		RTRIM(SZM.ZM_CONT)   											AS CONTAINER, "			+ CRLF
	cQuery += " 		RTRIM(SZM.ZM_LOTE)   											AS LOTE, "				+ CRLF
	cQuery += " 		RTRIM(SZM.ZM_CASE)   											AS XCASE, "				+ CRLF
	cQuery += " 		RTRIM(SZM.ZM_PROD)   											AS PRODUTO, "			+ CRLF
	cQuery += " 		SB1.B1_DESC      	 											AS DESCRICAO, "			+ CRLF
	cQuery += " 		SZM.ZM_QTDE      	 											AS QUANTIDADE, "		+ CRLF
	cQuery += " 		RTRIM(SZM.ZM_UNIT)   											AS UNITIZADOR, "		+ CRLF
	cQuery += " 		TO_CHAR(TO_DATE(SW9.W9_DT_EMIS, 'YYYY/MM/DD'), 'DD/MM/YYYY')	AS EMISSAO, "			+ CRLF
	cQuery += " 		RTRIM(SW9.W9_HAWB) 	 											AS PROCESSO, "			+ CRLF
	cQuery += " 		NVL(RTRIM(D14.D14_LOCAL), ' ')									AS ARMAZEM_ATUAL, "		+ CRLF
	cQuery += " 		NVL(RTRIM(D14.D14_ENDER), ' ')									AS ENDERECO_ATUAL, "	+ CRLF
	cQuery += " 		NVL(D14.D14_QTDEST, 0) 											AS QTD_END_ATUAL, "		+ CRLF
	cQuery += " 		NVL(RTRIM(D12.D12_ENDDES), ' ') 								AS ENDERECO_D12, "		+ CRLF
	cQuery += " 		D12.D12_DTGERA													AS DATA_ENDER "			+ CRLF
	cQuery += "FROM " +  RetSQLName("SZM") +" SZM "																+ CRLF
	cQuery += " 	LEFT JOIN " +  RetSQLName("SW9") +" SW9 "													+ CRLF
	cQuery += " 	ON SW9.W9_FILIAL = SZM.ZM_FILIAL "															+ CRLF
	cQuery += " 	AND SW9.W9_INVOICE = SZM.ZM_INVOICE "														+ CRLF
	cQuery += " 	AND SW9.D_E_L_E_T_ = ' ' "																	+ CRLF
	cQuery += "INNER JOIN " +  RetSQLName("SB1") +" SB1 "														+ CRLF
	cQuery += " 	ON SB1.B1_FILIAL = '" + FWxFilial('SB1') + "' "												+ CRLF
	cQuery += " 	AND SB1.B1_COD =  SZM.ZM_PROD "																+ CRLF
	cQuery += " 	AND SB1.D_E_L_E_T_ = ' ' "																	+ CRLF
	cQuery += "LEFT JOIN " +  RetSQLName("D14") +" D14 "														+ CRLF
	cQuery += " 	ON D14.D14_FILIAL = '" + FWxFilial('D14') + "' "											+ CRLF
	cQuery += " 	AND D14.D14_IDUNIT =  SZM.ZM_UNIT "															+ CRLF
	cQuery += " 	AND D14.D14_PRODUT =  SZM.ZM_PROD "															+ CRLF
	cQuery += " 	AND D14.D_E_L_E_T_ = ' ' "																	+ CRLF
	cQuery += "LEFT JOIN " +  RetSQLName("D12") +" D12 "														+ CRLF
	cQuery += "		ON D12.D12_FILIAL = '" + FWxFilial('D12') + "' "											+ CRLF
	cQuery += "		AND D12.D12_IDUNIT =  SZM.ZM_UNIT "															+ CRLF
	cQuery += " 	AND D12.D12_SERVIC = '101' "																+ CRLF
	cQuery += " 	AND D12.D_E_L_E_T_ = ' ' "																	+ CRLF
	cQuery += "WHERE SZM.ZM_FILIAL = '" + FWxFilial('SZM') + "' "												+ CRLF
	cQuery += "		AND SZM.ZM_INVOICE BETWEEN '" + aRet[1] + "' AND '" + aRet[2] + "' "						+ CRLF
	If !Empty(aRet[3])
		cQuery += "		AND SZM.ZM_LOTE = '" + aRet[3] + " ' "	+ CRLF
	EndIf
	If !Empty(aRet[4])
		cQuery += "		AND SZM.ZM_BL = '" + aRet[4] + " ' "	+ CRLF
	EndIf
	If !Empty(aRet[5])
		cQuery += "		AND SZM.ZM_PROD = '" + aRet[5] + " ' "	+ CRLF
	EndIf
	If !Empty(aRet[6])
		cQuery += "		AND SW9.W9_HAWB = '" + aRet[6] + " ' "	+ CRLF
	EndIf
	cQuery += "		AND SZM.D_E_L_E_T_ = ' ' "	+ CRLF

	cQuery := ChangeQuery(cQuery)

	// Executa a consulta.
	DbUseArea( .T., "TOPCONN", TcGenQry(,,cQuery), cAliasTRB, .T., .T. )

	DbSelectArea((cAliasTRB))
	nTotReg := Contar(cAliasTRB,"!Eof()")
	(cAliasTRB)->(dbGoTop())

	While !(cAliasTRB)->(EoF())

		// Incrementa a mensagem na régua.
		IncProc("Exportando informações para Excel...")

		oFWMsExcel:AddRow("Mapa de Importacao","Mapa",{;
			(cAliasTRB)->INVOICE,;
			(cAliasTRB)->NAVIO,;
			(cAliasTRB)->BL,;
			(cAliasTRB)->CONTAINER,;
			(cAliasTRB)->LOTE,;
			(cAliasTRB)->XCASE,;
			(cAliasTRB)->PRODUTO,;
			(cAliasTRB)->DESCRICAO,;
			(cAliasTRB)->QUANTIDADE,;
			(cAliasTRB)->UNITIZADOR,;
			(cAliasTRB)->EMISSAO,;
			(cAliasTRB)->PROCESSO,;
			(cAliasTRB)->ARMAZEM_ATUAL,;
			(cAliasTRB)->ENDERECO_ATUAL,;
			(cAliasTRB)->QTD_END_ATUAL,;
			(cAliasTRB)->ENDERECO_D12,;
			SToD((cAliasTRB)->DATA_ENDER)	})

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

Return
