#Include "Protheus.Ch"
#Include "Totvs.Ch"
#include 'parmtype.ch'
#include "TBICONN.CH"
#include 'TOPCONN.CH'

#Define CRLF Chr(13) + Chr(10)

/*/{Protheus.doc} ZWMSR003.PRW
Relatório de Saldos em Armazens - CAOA  KARDEX SINTETICO
@author 	DAC - Denilso
@since 		10/02/2025
@version 	
@project	GAP312 - Desenvolver Painel Kardex sintético	
@type function
/*/
Function U_ZWMSR003()
Local _aParamBox	:= {}			As Array
Local _aRet 		:= {}			As Array
Local _aArea		:= GetArea()	As Array 

	aAdd(_aParamBox,	{1 ,"Data Movimento De:" 	, CtoD(Space(08))				,"@D",""	,		,"",50	,.F.}) // Tipo caractere
	aAdd(_aParamBox,	{1 ,"Data Movimento Ate:" 	, CtoD(Space(08))				,"@D",""	,		,"",50	,.T.}) // Tipo caractere
	aAdd(_aParamBox,	{1 ,"Cod Produto De:" 		, Space(TamSx3("B1_COD")[1])	,"@!",""	,"SB1"	,"",120	,.F.}) // Tipo caractere
	aAdd(_aParamBox,	{1 ,"Cod Produto Ate:" 		, Space(TamSx3("B1_COD")[1])	,"@!",""	,"SB1"	,"",120	,.T.}) // Tipo caractere
	aAdd(_aParamBox,	{1 ,"Data Inventário De:" 	, CtoD(Space(08))				,"@D",""	,		,"",50	,.F.}) // Tipo caractere
	aAdd(_aParamBox,	{1 ,"Data Inventário Ate:" 	, CtoD(Space(08))				,"@D",""	,		,"",50	,.F.}) // Tipo caractere

	//aAdd(aParamBox,	{1 ,"Local De:" 			, Space(TamSx3("D2_LOCAL")[1])	,"@!",""	,"NNR"	,"",20	,.F.}) // Tipo caractere
	//aAdd(aParamBox,	{1 ,"Local Ate:" 			, Space(TamSx3("D2_LOCAL")[1])	,"@!",""	,"NNR"	,"",20	,.F.}) // Tipo caractere
	If ParamBox(_aParamBox,"Parametros para geração do Arquivo...",@_aRet)
		Processa({|| ZWMSR003Prc(_aRet, _aParamBox)}	,"Gerando Relatório..."	)
	Endif 
	RestArea(_aArea)
Return Nil


/*/{Protheus.doc} ZWMSR003Prc
Gerar processo de Kardex
@author 	DAC - Denilso
@since 		10/02/2025
@version 	
@project	GAP312 - Desenvolver Painel Kardex sintético	
@type function
/*/
Static Function ZWMSR003Prc(_aRet, _aParamBox)
Local _dDataIni 	:= _aRet[1]			As Date
Local _dDataFim 	:= _aRet[2]			As Date
Local _cCodPrdDe	:= _aRet[3]			As Character
Local _cCodPrdAte 	:= _aRet[4]			As Character
Local _dDataIInv	:= _aRet[5]			As Date
Local _dDataFInv	:= _aRet[6]			As Date
Local _dDataSIni	:= CtoD(Space(08))	As Data
Local _cQuery	  	:= ""				As Character
Local _cAliasTRB	:= GetNextAlias()	As Character
Local _cArquivo	  	:= ""				As Character
Local _nTotReg		:= 0				As Numeric
Local _nPos			:= 0				As Numeric
Local _nLin			:= 0 				As Numeric
Local _aCabec		:= {}				As Array
Local _aLinha		:= {}				As Array
Local _oFWMsExcel						As Object
Local _oExcel							As Object

Begin Sequence
	If Select( (_cAliasTRB) ) > 0
		(_cAliasTRB)->(DbCloseArea())
	EndIf
	_dDataSIni  := ZWMSR003SI(_dDataIni, _dDataFim)
	//Caso localize a data do ultimo saldo inicial passar esta data para data inicial
	If !Empty(_dDataSIni)
		_dDataIni := _dDataSIni
	Endif 
	_cArquivo	:= GetTempPath()+'Kardex'+SuBsTr(DtoC(Date()),1,2)+SuBsTr(DtoC(Date()),4,2)+'_'+SubsTr(Time(),1,2) +SubsTr(Time(),4,2)+'.xml'

	_cQuery := "	"
	_cQuery += " SELECT " 		 														+ CRLF
	_cQuery += "		  RTRIM(LTRIM(CODIGO)) CODIGO" 		 								+ CRLF
	_cQuery += "		, TIPO" 		 													+ CRLF
	_cQuery += "		, DESCRICAO" 		 												+ CRLF
	_cQuery += '		, CAST(COALESCE(X.A_001,0) AS NUMBER(9,2)) AS "A001"' 				+ CRLF
	_cQuery += '		, CAST(COALESCE(X.A_011,0) AS NUMBER(9,2)) AS "A011"' 				+ CRLF
	_cQuery += '		, CAST(COALESCE(X.A_040,0) AS NUMBER(9,2)) AS "A040"'				+ CRLF
	_cQuery += '		, CAST(COALESCE(X.A_180,0) AS NUMBER(9,2)) AS "A180"' 				+ CRLF
	_cQuery += '		, CAST(COALESCE(X.A_181,0) AS NUMBER(9,2)) AS "A181"' 				+ CRLF
	_cQuery += '		, CAST(COALESCE(X.A_182,0) AS NUMBER(9,2)) AS "A182"' 				+ CRLF
	_cQuery += '		, CAST(COALESCE(X.A_220,0) AS NUMBER(9,2)) AS "A220"' 				+ CRLF
	_cQuery += '		, CAST(COALESCE(X.A_907,0) AS NUMBER(9,2)) AS "A907"' 				+ CRLF
	_cQuery += '		, CAST(COALESCE(X.A_909,0) AS NUMBER(9,2)) AS "A909"' 				+ CRLF
	_cQuery += '		, CAST(COALESCE(X.A_909,0) AS NUMBER(9,2)) AS "A910"' 				+ CRLF
	_cQuery += '		, CAST(COALESCE(X.A_HOM,0) AS NUMBER(9,2)) AS "AHOM"' 				+ CRLF
	_cQuery += '		, CAST(COALESCE(X.A_IND,0) AS NUMBER(9,2)) AS "AIND"' 				+ CRLF
	_cQuery += '		, CAST(COALESCE(X.A_PRD,0) AS NUMBER(9,2)) AS "APRD"' 				+ CRLF
	_cQuery += '		, CAST(COALESCE(X.A_QHS,0) AS NUMBER(9,2)) AS "AQHS"' 				+ CRLF
	_cQuery += '		, CAST(COALESCE(X.A_QUI,0) AS NUMBER(9,2)) AS "AQUI"'				+ CRLF
	_cQuery += '		, CAST(COALESCE(X.A_REF,0) AS NUMBER(9,2)) AS "AREF"' 				+ CRLF
	_cQuery += '		, CAST(COALESCE(X.A_SHE,0) AS NUMBER(9,2)) AS "ASHE"' 				+ CRLF
	_cQuery += '		, CAST(COALESCE(X.A_TEN,0) AS NUMBER(9,2)) AS "ATEN"' 				+ CRLF
	_cQuery += '		, CAST(COALESCE(X.A_TRU,0) AS NUMBER(9,2)) AS "ATRU"' 				+ CRLF
	_cQuery += '		, CAST(COALESCE(X.A_VN ,0) AS NUMBER(9,2)) AS "AVN"' 				+ CRLF 
	_cQuery += " FROM " 		 															+ CRLF				+ CRLF
	_cQuery += "  	( "																	+ CRLF
	_cQuery += "      SELECT  "															+ CRLF			
	_cQuery += "      * "																+ CRLF
	_cQuery += "      FROM( "															+ CRLF
	_cQuery += "      		SELECT " 													+ CRLF	
	_cQuery += "           		  	CODIGO       CODIGO "								+ CRLF
	_cQuery += "          			,LOCAL        LOCAL "								+ CRLF
	_cQuery += "          			,SB1.B1_TIPO  TIPO "								+ CRLF
	_cQuery += "          			,SB1.B1_MRP   MRP "									+ CRLF
	_cQuery += "          			,DESCRICAO    DESCRICAO "							+ CRLF
	_cQuery += "          			,COALESCE(QUANTIDADE,0) QUANTIDADE "				+ CRLF
	_cQuery += "        		FROM( "														+ CRLF
	_cQuery += "         			SELECT '1. Saldo Ultimo Fechamento' DESCRICAO "		+ CRLF
	_cQuery += "                 			,SB9.B9_COD CODIGO "						+ CRLF
	_cQuery += "                 			,SB9.B9_LOCAL LOCAL	"						+ CRLF
	_cQuery += "                 			,SUM(SB9.B9_QINI) QUANTIDADE "				+ CRLF
	_cQuery += "           		 	FROM " + RetSqlName("SB9") + " SB9 " 				+ CRLF
	_cQuery += "          			WHERE SB9.D_E_L_E_T_ 	= ' ' "						+ CRLF
	_cQuery += "            				AND SB9.B9_DATA 	= '"+ DtoS(_dDataSIni)+"' "		+ CRLF
	_cQuery += "            				AND SB9.B9_FILIAL 	= '"+FWxFilial("SB9")+"' "	+ CRLF   
	_cQuery += "          			GROUP BY SB9.B9_COD , SB9.B9_LOCAL  "				+ CRLF
	_cQuery += "         			UNION ALL "													+ CRLF
	_cQuery += "         			SELECT           '2. ENT. - Entrada de notas fiscais' DESCRICAO " + CRLF
	_cQuery += "                 			,SD1.D1_COD CODIGO "								+ CRLF
	_cQuery += "                 			,SD1.D1_LOCAL LOCAL "								+ CRLF
	_cQuery += "                 			,SUM(SD1.D1_QUANT) QUANTIDADE "						+ CRLF		
	_cQuery += "           			FROM " + RetSqlName("SD1") + " SD1 "						+ CRLF 
	_cQuery += "          			INNER JOIN " + RetSqlName("SF4") + " SF4 "					+ CRLF 
	_cQuery += "             			ON SF4.F4_CODIGO 	= SD1.D1_TES "						+ CRLF 
	_cQuery += "            				AND SF4.F4_ESTOQUE 	= 'S' "								+ CRLF
	_cQuery += "            				AND SF4.D_E_L_E_T_ 	= ' ' "								+ CRLF
	_cQuery += "          			WHERE SD1.D_E_L_E_T_ 	= ' ' "								+ CRLF						
	_cQuery += "            				AND SD1.D1_FILIAL 	= '"+FwxFilial("SD1")+"' "			+ CRLF
	_cQuery += "            				AND SD1.D1_DTDIGIT BETWEEN '"+DtoS(_dDataIni)+"' AND '"+DtoS(_dDataFim)+"' " + CRLF 
	_cQuery += "         			GROUP BY SD1.D1_COD, SD1.D1_LOCAL "							+ CRLF
	_cQuery += "         			UNION ALL "													+ CRLF
	_cQuery += "         			SELECT CASE D3_CF
	_cQuery += "           				WHEN 'RE0'  THEN '3. SAI. - RE0 - Baixa manual' "											+ CRLF
	_cQuery += "           				WHEN 'RE1'  THEN '3. SAI. - RE1 - Baixa automatica' "										+ CRLF
	_cQuery += "           				WHEN 'RE2'  THEN '3. SAI. - RE2 - Baixa automatica de material de apropriacao indireta' "	+ CRLF
	_cQuery += "           				WHEN 'RE3'  THEN '3. SAI. - RE3 - Transferencia em geral' "									+ CRLF
	_cQuery += "           				WHEN 'RE3*' THEN '3. SAI. - RE3* - Baixa ao Armazem de Processo (MV_LOCPROC)' "				+ CRLF		
	_cQuery += "           				WHEN 'RE4'  THEN '3. SAI. - RE4 - Baixa por transferencia' "								+ CRLF
	_cQuery += "           				WHEN 'RE5'  THEN '3. SAI. - RE5 - Baixa informando OP na nota fiscal de entrada' "			+ CRLF
	_cQuery += "           				WHEN 'RE6'  THEN '3. SAI. - RE6 - Baixa valorizada' "										+ CRLF
	_cQuery += "           				WHEN 'RE7'  THEN '3. SAI. - RE7 - Baixa para transferencia de um para N' "					+ CRLF
	_cQuery += "           				WHEN 'RE9'  THEN '3. SAI. - RE9 - Baixa para OP sem agregar custo' "						+ CRLF
	_cQuery += "           				WHEN 'DE0'  THEN '2. ENT. - DE0 - Entrada manual' "											+ CRLF
	_cQuery += "           				WHEN 'DE1'  THEN '2. ENT. - DE1 - Entrada automatica - estorno da producao' "				+ CRLF
	_cQuery += "           				WHEN 'DE2'  THEN '2. ENT. - DE2 - Entrada automatica de material de apropriacao indireta - estorno da producao' "+ CRLF
	_cQuery += "           				WHEN 'DE3'  THEN '2. ENT. - DE3 - Estorno de transferencia para local de apropriacao indireta' "+ CRLF
	_cQuery += "           				WHEN 'DE3*' THEN '2. ENT. - DE3* - Entrada do Armazem de Processo (MV_LOCPROC)' "			+ CRLF
	_cQuery += "           				WHEN 'DE4'  THEN '2. ENT. - DE4 - Entrada por transferencia' "								+ CRLF
	_cQuery += "           				WHEN 'DE5'  THEN '2. ENT. - DE5 - Entrada de material apropriado em OP  (exclusao de nota fiscal de entrada)' " + CRLF
	_cQuery += "           				WHEN 'DE6'  THEN '2. ENT. - DE6 - Entrada valorizada' "										+ CRLF	
	_cQuery += "           				WHEN 'DE7'  THEN '2. ENT. - DE7 - Entrada de transferencia de um para N' "					+ CRLF
	_cQuery += "           				WHEN 'DE9'  THEN '2. ENT. - DE9 - Entrada para OP sem agregar custo' "						+ CRLF
	_cQuery += "           				WHEN 'PR0'  THEN '3. PRD - PR0 - Producao manual' "											+ CRLF
	_cQuery += "           				WHEN 'PR1'  THEN '3. PRD - PR1 - Producao automatica' "										+ CRLF
	_cQuery += "           				WHEN 'ER0'  THEN '2. ESTORNO - ER0 -  Estorno de producao manual' "							+ CRLF
	_cQuery += "           				WHEN 'ER1'  THEN '2. ESTORNO - ER1 -  Estorno de producaoo automatica' "					+ CRLF
	_cQuery += "           				ELSE 'ERRO' "																				+ CRLF
	_cQuery += "       					END "																						+ CRLF
	_cQuery += "          				,SD3.D3_COD "																				+ CRLF
	_cQuery += "            				,SD3.D3_LOCAL "																				+ CRLF
	_cQuery += "            				,SUM(SD3.D3_QUANT) * (CASE WHEN D3_CF LIKE 'D%' OR D3_CF LIKE 'E%' THEN 1 ELSE (-1) END) "	+ CRLF
	_cQuery += "            			FROM " + RetSqlName("SD3") + " SD3 "																+ CRLF
	_cQuery += "           			WHERE SD3.D_E_L_E_T_ 	= ' ' "																		+ CRLF
	_cQuery += "             			AND SD3.D3_FILIAL 	= '"+FwxFilial("SD3")+"' "													+ CRLF
	_cQuery += "             			AND SD3.D3_EMISSAO BETWEEN '"+DtoS(_dDataIni)+"' AND '"+DtoS(_dDataFim)+"' " 					+ CRLF
	_cQuery += "             			AND SD3.D3_ESTORNO 	= ' ' "																		+ CRLF	
	_cQuery += "           				GROUP BY SD3.D3_CF, SD3.D3_COD, SD3.D3_LOCAL "																+ CRLF		
	_cQuery += "         			UNION ALL " 																						+ CRLF		
	_cQuery += "         			SELECT           '3. SAI - Saida de notas fiscais' "												+ CRLF 
	_cQuery += "                				,SD2.D2_COD "																				+ CRLF
	_cQuery += "                 			,SD2.D2_LOCAL "																				+ CRLF
	_cQuery += "                 			,SUM(SD2.D2_QUANT) * (-1) "																	+ CRLF
	_cQuery += "           			FROM " + RetSqlName("SD2") + " SD2 "																+ CRLF
	_cQuery += "          			INNER JOIN " + RetSqlName("SF4") + " SF4 "															+ CRLF
	_cQuery += "             			ON SF4.F4_CODIGO 	= SD2.D2_TES  "																+ CRLF
	_cQuery += "            				AND SF4.F4_ESTOQUE 	= 'S' "																		+ CRLF
	_cQuery += "            				AND SF4.D_E_L_E_T_ 	= ' ' "																		+ CRLF				
	_cQuery += "          			WHERE SD2.D_E_L_E_T_ 	= ' ' "																		+ CRLF
	_cQuery += "            				AND SD2.D2_FILIAL = '"+FWxFilial("SD2")+"' "												+ CRLF
	_cQuery += "            				AND SD2.D2_EMISSAO BETWEEN '"+DtoS(_dDataIni)+"' AND '"+DtoS(_dDataFim)+"' " 						+ CRLF
	_cQuery += "          				GROUP BY SD2.D2_COD, SD2.D2_LOCAL "																	+ CRLF
	_cQuery += "         			UNION ALL "																							+ CRLF				
	_cQuery += "         			( "																									+ CRLF	
	_cQuery += "         				SELECT 		'4. Inventario' "																	+ CRLF		
	_cQuery += "            		  				,SB7.B7_COD 		CODIGO "																	+ CRLF
	_cQuery += "                 				,SB7.B7_LOCAL 		LOCAL "																	+ CRLF
	_cQuery += "                					,SUM(SB7.B7_QUANT) 	QUANTIDADE"																	+ CRLF
	_cQuery += "               			FROM " + RetSqlName("SB7") + " SB7 "															+ CRLF
	_cQuery += "              			WHERE SB7.D_E_L_E_T_ 	= ' ' "																	+ CRLF
	_cQuery += "                				AND SB7.B7_DATA BETWEEN '"+DtoS(_dDataIInv)+"' AND '"+DtoS(_dDataFInv)+"' " 				+ CRLF 
	_cQuery += "							GROUP BY SB7.B7_COD, SB7.B7_LOCAL "																+ CRLF
	_cQuery += "             	 	) "																								+ CRLF	 
	_cQuery += " 					UNION ALL "																								+ CRLF	
	_cQuery += " 					SELECT '5. Saldo atual' "																				+ CRLF
	_cQuery += "   							,SB2.B2_COD "																					+ CRLF
	_cQuery += "       						,SB2.B2_LOCAL "																					+ CRLF
	//_cQuery += "         	--,SB2.B2_QATU "
	_cQuery += "  							,NVL((SB2.B2_QATU - SB2.B2_RESERVA - SB2.B2_QACLASS),0) AS B2_QATU "							+ CRLF
	_cQuery += " 					FROM SB2010 SB2 "																						+ CRLF
	_cQuery += " 					WHERE SB2.B2_FILIAL = '"+FwxFilial("SB2")+"' "															+ CRLF
	_cQuery += " 						AND SB2.D_E_L_E_T_ = ' ' "																			+ CRLF
	_cQuery += " 				) X "																									+ CRLF
	_cQuery += "					LEFT JOIN SB1010 SB1 "																						+ CRLF
	_cQuery += " 					ON SB1.B1_COD = X.CODIGO "																				+ CRLF
	_cQuery += " 				WHERE X.CODIGO BETWEEN '"+_cCodPrdDe+"' AND '"+_cCodPrdAte+"' " 											+ CRLF
	_cQuery += " 		) "																											+ CRLF																																		
	_cQuery += " 		PIVOT	( "																										+ CRLF																																			
	_cQuery += "  					SUM(COALESCE(QUANTIDADE,0)) "																			+ CRLF	
	_cQuery += " 		FOR LOCAL IN ('001' AS  "								+ CRLF
	_cQuery += '						"A_001",	'										+ CRLF
	_cQuery += "						'011' AS	"										+ CRLF
	_cQuery += '						"A_011",	'										+ CRLF
	_cQuery += "						'040' AS	"										+ CRLF
	_cQuery += '						"A_040",	'										+ CRLF
	_cQuery += "						'180' AS	"										+ CRLF
	_cQuery += '						"A_180",	'										+ CRLF
	_cQuery += "						'181' AS 	"										+ CRLF
	_cQuery += '						"A_181",	'										+ CRLF
	_cQuery += "						'182' AS 	"										+ CRLF
	_cQuery += '						"A_182",	'										+ CRLF
	_cQuery += "						'220' AS	"										+ CRLF 
	_cQuery += '						"A_220",	'										+ CRLF
	_cQuery += "						'907' AS 	"										+ CRLF
	_cQuery += '						"A_907",	'										+ CRLF
	_cQuery += "						'909' AS	"										+ CRLF 
	_cQuery += '						"A_909",	'										+ CRLF
	_cQuery += "						'910' AS	"										+ CRLF 
	_cQuery += '						"A_910",	'										+ CRLF
	_cQuery += "						'HOM' AS	"										+ CRLF 
	_cQuery += '						"A_HOM",	'										+ CRLF
	_cQuery += "						'IND' AS 	"										+ CRLF
	_cQuery += '						"A_IND", 	'										+ CRLF
	_cQuery += "						'PRD' AS 	"										+ CRLF 
	_cQuery += '						"A_PRD", 	'										+ CRLF
	_cQuery += "						'QHS' AS 	"										+ CRLF 
	_cQuery += '						"A_QHS", 	'										+ CRLF
	_cQuery += "						'QUI' AS 	"										+ CRLF 
	_cQuery += '						"A_QUI", 	'										+ CRLF
	_cQuery += "						'REF' AS 	"										+ CRLF 
	_cQuery += '						"A_REF", 	'										+ CRLF
	_cQuery += " 						'SHE' AS	"										+ CRLF 
	_cQuery += '						"A_SHE",	'										+ CRLF
	_cQuery += "						'TEN' AS 	"										+ CRLF
	_cQuery += '						"A_TEN",	'										+ CRLF
	_cQuery += "						'TRU' AS 	"										+ CRLF
	_cQuery += '						"A_TRU",	'										+ CRLF
	_cQuery += "						'VN ' AS	"										+ CRLF
	_cQuery += '						"A_VN")    )	'									+ CRLF
	_cQuery += "		) X		"															+ CRLF
	_cQuery += " ORDER BY DESCRICAO" 	 													+ CRLF

	// Executa a consulta.
	DbUseArea( .T., "TOPCONN", TcGenQry(,,_cQuery), _cAliasTRB, .T., .T. )
	(_cAliasTRB)->(dbGoTop())

	If (_cAliasTRB)->(EoF())
		FWAlertWarning("Não existe dados para os parâmetros informados.","ATENÇÃO")
		Break
	Endif 

	_nTotReg := Contar(_cAliasTRB,"!Eof()")
	(_cAliasTRB)->(dbGoTop())

	//Criando o objeto que irá gerar o conteúdo do Excel
	_oFWMsExcel := FWMSExcel():New()
	//Adiciona uma Worksheet ( Planilha )
	_oFWMsExcel:AddworkSheet("Kardex Sintetico")
	//Criando a Tabela
	_oFWMsExcel:AddTable( "Kardex Sintetico", "Relacao Armazens",.T.)


	//Adiciona uma coluna a tabela de uma Worksheet.
	_aCabec := ZWMSR003AR()
	For _nPos := 1 To Len(_aCabec)
		_oFWMsExcel:AddColumn("Kardex Sintetico", "Relacao Armazens",	_aCabec[_nPos]    ,1,1)
	Next	
	//Acrescenta os parametros iniciais
	For _nPos := 1 To Len(_aParamBox)
		_oFWMsExcel:AddColumn("Kardex Sintetico", "Relacao Armazens",	_aParamBox[_nPos,2]    ,1,1)
	Next	

	//Acrescentar parametros 
	
	//_oFWMsExcel:AddColumn("Kardex Sintetico", "Relacao Armazens",	_aCabec[_nPos]    ,1,1)
	_nLin := 0
	While (_cAliasTRB)->(!EoF())
		_nLin ++
		// Incrementa a mensagem na régua.
		IncProc("Exportando "+AllTrim(Str(_nTotReg))+" registro(s) para Excel...")
		_aLinha := {}
		For _nPos := 1 To Len(_aCabec)
			Aadd(_aLinha, (_cAliasTRB)->(FieldGet(_nPos))) 
		Next
		//Para primeira linha incluir Parâmetros
		_xVar := ""
		For _nPos := 1 To Len(_aRet)
			If _nLin == 1
				If ValType(_aRet[_nPos]) == "D"
					_xVar := DtoC(_aRet[_nPos])
				ElseIf 	ValType(_aRet) == "N"
					_xVar := AllTrim(Str(_aRet[_nPos]))
				Else 
					_xVar := _aRet[_nPos]	
				Endif
			Endif
			Aadd(_aLinha, _xVar) 
		Next

		_oFWMsExcel:AddRow(	"Kardex Sintetico","Relacao Armazens", _aLinha)
		(_cAliasTRB)->(DbSkip()) 
	EndDo
	
	//Ativando o arquivo e gerando o xml
	_oFWMsExcel:Activate()
	_oFWMsExcel:GetXMLFile(_cArquivo)
	
	//Abrindo o excel e abrindo o arquivo xml
	_oExcel := MsExcel():New() 			    //Abre uma nova conexão com Excel
	_oExcel:WorkBooks:Open(_cArquivo) 	    //Abre uma planilha
	_oExcel:SetVisible(.T.) 				    //Visualiza a planilha
	_oExcel:Destroy()						//Encerra o processo do gerenciador de tarefas
End Sequence
If Select(_cAliasTRB) <> 0
	(_cAliasTRB)->(DbCloseArea())
	Ferase(_cAliasTRB+GetDBExtension())
Endif
		
Return Nil


//Retornar Cabeçalho
Static Function ZWMSR003AR()
Local _aRet 	As Array

	_aRet := {}
	Aadd (_aRet, "CODIGO"		)
	Aadd (_aRet, "TIPO"			)
	Aadd (_aRet, "DESCRICAO"	)
	Aadd (_aRet, "A001"			)
	Aadd (_aRet, "A011"			)
	Aadd (_aRet, "A040"			)
	Aadd (_aRet, "A180"			)
	Aadd (_aRet, "A181"			)
	Aadd (_aRet, "A182"			)
	Aadd (_aRet, "A220"			)
	Aadd (_aRet, "A907"			)
	Aadd (_aRet, "A909"			)
	Aadd (_aRet, "A910"			)
	Aadd (_aRet, "AHOM"			)
	Aadd (_aRet, "AIND"			)
	Aadd (_aRet, "APRD"			)
	Aadd (_aRet, "AQHS"			)
	Aadd (_aRet, "AQUI"			)
	Aadd (_aRet, "AREF"			)
	Aadd (_aRet, "ASHE"			)
	Aadd (_aRet, "ATEN"			)
	Aadd (_aRet, "ATRU"			)
	Aadd (_aRet, "AVN"			)
Return _aRet

//Retornar menor data de inventario em um período
Static Function ZWMSR003SI(_dDataIni, _dDataFim)
Local _cAlias		:= GetNextAlias()
Local _dDataSIni 	:= CtoD(Space(08)) 

	BeginSql Alias _cAlias //Define o nome do alias temporÃ¡rio 
		SELECT MAX(SB9.B9_DATA) AS DATASINI 
		FROM %Table:SB9% SB9		
		WHERE 	SB9.%notDel%
			AND SB9.B9_FILIAL	=  %xFilial:SB9%
			AND	SB9.B9_DATA  	BETWEEN %Exp:DtoS(_dDataIni)% AND %Exp:DtoS(_dDataFim)%
	EndSql
	If (_cAlias)->(!Eof()) 
		_dDataSIni := StoD((_cAlias)->DATASINI)
	Endif  

If Select(_cAlias) <> 0
	(_cAlias)->(DbCloseArea())
	Ferase(_cAlias+GetDBExtension())
Endif
Return _dDataSIni







