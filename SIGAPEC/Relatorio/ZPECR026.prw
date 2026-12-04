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
	Local cDescri 		:=  ""
	Local aSituacao     := {"Saldos","Todos"}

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

		If Select( (cAliasTRB) ) > 0
			(cAliasTRB)->(DbCloseArea())
		EndIf

		cQuery := "	"
		cQuery := " SELECT                                       "
		cQuery := "    SB9.B9_FILIAL  AS FILIAL,                 "
		cQuery := "    SB1.B1_ITEMCC  AS MARCA,                  "    
		cQuery := "    SB9.B9_COD     AS CODIGO,                 "
		cQuery := "    SB1.B1_DESC    AS DESCRICAO,              "
		//cQuery := "    --VS3.VS3_NUMORC AS ORCAMENTO,            "
		//cQuery := "    --SB9.B9_LOCAL   AS ARMAZEM,              "
		//cQuery := "    --SC7.C7_NUM     AS PEDIDO,               "    
		cQuery := "    SB9.B9_QINI    AS ESTOQUE,                "
		cQuery := "    (SC7.C7_QUANT - SC7.C7_QUJE) AS COMPRADO, "
		cQuery := "    SUM(CASE WHEN VS1.VS1_STATUS = '4' THEN NVL(VS3.VS3_QTDITE, 0) ELSE 0 END) AS QTD_SEP, "
		cQuery := "    SUM(CASE WHEN VS1.VS1_STATUS = '0' THEN NVL(VS3.VS3_QTDITE, 0) ELSE 0 END) AS QTD_PED  "
		cQuery := "(SELECT /*+ LEADING(VS1) USE_NL(VS1 VS3) INDEX(VS1) INDEX(VS3) */ "
		cQuery := "   VS3.VS3_CODITE,                        "
		cQuery := "   SUM(VS3.VS3_QTDITE) AS VS3_QTDITE      "
		cQuery := "FROM " +  RetSQLName("VS1") + " VS1       "
		cQuery := "INNER JOIN " +  RetSQLName("VS3") + " VS3 "
		cQuery := "   ON VS3.VS3_FILIAL = VS1.VS1_FILIAL     "
		cQuery := "  AND VS3.VS3_NUMORC = VS1.VS1_NUMORC     "
		cQuery := "  AND VS3.D_E_L_E_T_ = ' '                "
		cQuery := "WHERE VS1.VS1_FILIAL = '2010033001'       "
		cQuery := "  AND VS1.D_E_L_E_T_ = ' '                "
		cQuery := "  AND VS1.VS1_STATUS IN ('0', '3')        "
		cQuery := "GROUP BY VS3.VS3_CODITE) AS BO            "
		cQuery := " FROM " +  RetSQLName("SB9") + " SB9 "
		cQuery := " INNER JOIN " +  RetSQLName("SB1") + " SB1 "
		cQuery := "    ON SB1.D_E_L_E_T_ = ' '                   "
		cQuery := "   AND SUBSTR(SB1.B1_FILIAL, 1, 6) = SUBSTR(SB9.B9_FILIAL, 1, 6)"
		cQuery := "   AND SB1.B1_COD = SB9.B9_COD                "
		cQuery := " INNER JOIN " +  RetSQLName("SC7") + " SC7 "
		cQuery := "    ON SC7.D_E_L_E_T_ = ' '                   "
		cQuery := "   AND SUBSTR(SC7.C7_FILIAL, 1, 6) = SUBSTR(SB9.B9_FILIAL, 1, 6) "
		cQuery := "   AND SC7.C7_PRODUTO = SB9.B9_COD            "
		cQuery := "   AND (SC7.C7_QUANT - SC7.C7_QUJE) > 0       "
		cQuery := "   AND SC7.C7_EMISSAO BETWEEN '20261001' AND '20261031'
		cQuery := " INNER JOIN " +  RetSQLName("VS3") + " VS3 "
		cQuery := "    ON VS3.VS3_FILIAL = '2010033001'          "
		cQuery := "   AND VS3.VS3_CODITE = SB9.B9_COD            "
		cQuery := "   AND VS3.D_E_L_E_T_ = ' '                   "
		cQuery := " INNER JOIN " +  RetSQLName("VS1") + " VS1 " 
		cQuery := "    ON VS1.VS1_FILIAL = VS3.VS3_FILIAL        "
		cQuery := "   AND VS1.VS1_NUMORC = VS3.VS3_NUMORC        "
		cQuery := "   AND VS1.VS1_STATUS IN ('4', '0')           "
		cQuery := "   AND VS1.D_E_L_E_T_ = ' '                   "
		cQuery := " WHERE SB9.D_E_L_E_T_ = ' '                   "
		cQuery := "   AND SB9.B9_FILIAL = '2010033001'           "
		cQuery := "   AND SB9.B9_LOCAL IN ('02', '10', '11', '90')"
		cQuery := "   AND SB9.B9_DATA = TO_CHAR(TRUNC(TO_DATE('20261016', 'YYYYMMDD'), 'MM') - 1, 'YYYYMMDD')
		cQuery := "   AND SB1.B1_ITEMCC = 'CH'                   "
		cQuery := " GROUP BY                                     "
		cQuery := "    SB9.B9_FILIAL,                            "
		cQuery := "    SB9.B9_COD,                               "
		cQuery := "    SB1.B1_DESC,                              "
		cQuery := "    SB9.B9_QINI,                              "
		cQuery := "    (SC7.C7_QUANT - SC7.C7_QUJE),             "
		cQuery := "    SB1.B1_ITEMCC                             "
		//cQuery := "    --SC7.C7_NUM,                             "
		//cQuery := "    --SB9.B9_LOCAL,                           "
		//cQuery := "    --VS3.VS3_NUMORC                          "
		cQuery := " ORDER BY                                     "
		cQuery := "    SB9.B9_COD,                               "
		cQuery := "    SB9.B9_LOCAL                              "
		//cQuery := "    --VS3.VS3_NUMORC                          "

		cQuery := ChangeQuery(cQuery)

		// Executa a consulta.
		DbUseArea( .T., "TOPCONN", TcGenQry(,,cQuery), cAliasTRB, .T., .T. )

		DbSelectArea((cAliasTRB))
		nTotReg := Contar(cAliasTRB,"!Eof()")
		ProcRegua(nTotReg)
		(cAliasTRB)->(dbGoTop())
   
		While !(cAliasTRB)->(EoF())
			cDescri := Posicione("SB1",1,FWxFilial('SB1') + (cAliasTRB)->COD,"B1_DESC")
			// Incrementa a mensagem na régua.
			nRegAtual++
			IncProc("Exportando informacoes para Excel... Registo: " + alltrim(Str(nRegAtual)) + " de "+ alltrim(Str(nTotReg)) )

			oFWMsExcel:AddRow(	"Relatorio","Planilha01",{;
								(cAliasTRB)->FILIAL,;			
								(cAliasTRB)->MARCA,;
								(cAliasTRB)->CODIGO,;
								(cAliasTRB)->DESCRICAO,;
								(cAliasTRB)->ORCAMENTO,;
								(cAliasTRB)->ARMAZEM,;
								(cAliasTRB)->PEDIDO,;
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
