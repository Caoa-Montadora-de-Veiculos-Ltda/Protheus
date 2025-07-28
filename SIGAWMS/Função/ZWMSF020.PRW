<<<<<<< Updated upstream
#Include "Protheus.Ch"
#Include "Totvs.Ch"
#include 'parmtype.ch'
#include "TBICONN.CH" 
#include 'TOPCONN.CH' 


#Define CRLF Chr(13) + Chr(10)

/*/{Protheus.doc} ZWMSF020.PRW
Relatório de SLA - CAOA
@author Ademar Junior
@since 17/01/2025
@version 1.0
@type function
/*/

User Function ZWMSF020()
		
	Local	aArea 	:= FwGetArea()
	Local	dDtInMov := Ctod(Space(8))
	Local	dDtFiMov := Ctod(Space(8))
	Local	ListaPro := {'Aguard. Compras', 'Pedido Criado', 'Contrato Criado'}
	Local	SeqConsu := {'Digitação', 'Calculo', 'Cálculo Mensal'}
	Local	ListSN	 := {'Sim','Não'} 
	Local	ListSNS  := {'Sim', 'Não', 'Somente'}
	Local	nQualArm := Space(8)
	Local	cSaItaIt := Space(8)
	Local	cQualMoe := Space(8)
	Local	cMendPro := Space(8)
	Local	cSeqCons := Space(8)
	Local	cLTraPro := Space(8)
	Local	aPergs	 := {}
	Private	oReport
    Private cPerg   := PadR ("ZWMSF20X", Len (SX1->X1_GRUPO))

  
	
	aAdd(aPergs, {1,"Data Inicio dos Movimentos "	,dDtInMov, /*Pict*/	,/*Valid*/			,/*F3*/		 ,/*When*/,50,.T.})  //MV_PAR01
	aAdd(aPergs, {1,"Data Final dos Movimentos "	,dDtFiMov, /*Pict*/	,MV_PAR02 > MV_PAR01,/*F3*/		 ,/*When*/,50,.T.})  //MV_PAR02
	aAdd(aPergs, {1,"Qual Armazem "					,nQualArm, /*Pict*/	,/*Valid*/			,/*F3*/	 	 ,/*When*/,50,.F.})  //MV_PAR03
	aAdd(aPergs ,{2,"Saldo Item a Item "			,cSaItaIt, ListSN	, 50				,'.T.'		 ,.F.})  			 //MV_PAR04 
	aAdd(aPergs ,{2,"Qual Moeda "					,cQualMoe, ListSNS	, 50				,'.T.' 		 ,.F.}) 			 //MV_PAR05
	aAdd(aPergs, {2,"Mostra o Endereco do Produto "	,cMendPro, ListSN	, 50				,'.T.'  	 ,.F.}) 			 //MV_PAR06
	aAdd(aPergs, {2,"Sequencia da Consulta "		,cSeqCons, SeqConsu , 70				,'.T.'	 	 ,.F.})  			 //MV_PAR07
	aAdd(aPergs, {2,"Lista as Transf.do.Produto "	,cLTraPro, ListaPro , 70				,'.T.'       ,.F.})  			 //MV_PAR08
	

	If ParamBox(aPergs, "Informe os parâmetros", , , , , , , , , .F., .F.)
		oReport := ZWMSF20A()
	
	EndIf

	FWRestArea(aArea)
	//CriSx1()
	//ZWMSF20A()
	

Return
Static Function ZWMSF20A(cArquivo)
    Local cQry		 := ""
	//Local nTotal	 := 0
	Local cAliasTRB	 := GetNextAlias()
	Local cAba		 := "Kardex Sintetico"
	Local cTabela	 := "Relatório Kardex Sintetico"




	//If !ApOleClient( "MSExcel" )
//		MsgAlert( "Microsoft Excel não instalado!!" )
//		Return
//	EndIf


	If Select( (cAliasTRB) ) > 0
		(cAliasTRB)->(DbCloseArea())
	EndIf
cQry += " SELECT " 		 										+ CRLF
cQry += "    RTRIM(LTRIM(CODIGO)) CODIGO" 		 				+ CRLF
cQry += "   ,TIPO" 		 										+ CRLF
cQry += "   ,DESCRICAO" 		 								+ CRLF
cQry += '  	,CAST(COALESCE(X.A_001,0) AS NUMBER(9,2)) AS "001"' + CRLF
cQry += '   ,CAST(COALESCE(X.A_011,0) AS NUMBER(9,2)) AS "011"' + CRLF
cQry += '   ,CAST(COALESCE(X.A_040,0) AS NUMBER(9,2)) AS "040"'	+ CRLF
cQry += '   ,CAST(COALESCE(X.A_180,0) AS NUMBER(9,2)) AS "180"' + CRLF
cQry += '   ,CAST(COALESCE(X.A_181,0) AS NUMBER(9,2)) AS "181"' + CRLF
cQry += '   ,CAST(COALESCE(X.A_182,0) AS NUMBER(9,2)) AS "182"' + CRLF
cQry += '   ,CAST(COALESCE(X.A_220,0) AS NUMBER(9,2)) AS "220"' + CRLF
cQry += '   ,CAST(COALESCE(X.A_907,0) AS NUMBER(9,2)) AS "907"' + CRLF
cQry += '   ,CAST(COALESCE(X.A_909,0) AS NUMBER(9,2)) AS "909"' + CRLF
cQry += '   ,CAST(COALESCE(X.A_909,0) AS NUMBER(9,2)) AS "910"' + CRLF
cQry += '   ,CAST(COALESCE(X.A_HOM,0) AS NUMBER(9,2)) AS "HOM"' + CRLF
cQry += '   ,CAST(COALESCE(X.A_IND,0) AS NUMBER(9,2)) AS "IND"' + CRLF
cQry += '   ,CAST(COALESCE(X.A_PRD,0) AS NUMBER(9,2)) AS "PRD"' + CRLF
cQry += '   ,CAST(COALESCE(X.A_QHS,0) AS NUMBER(9,2)) AS "QHS"' + CRLF
cQry += '   ,CAST(COALESCE(X.A_QUI,0) AS NUMBER(9,2)) AS "QUI"'	+ CRLF
cQry += '   ,CAST(COALESCE(X.A_REF,0) AS NUMBER(9,2)) AS "REF"' + CRLF
cQry += '   ,CAST(COALESCE(X.A_SHE,0) AS NUMBER(9,2)) AS "SHE"' + CRLF
cQry += '   ,CAST(COALESCE(X.A_TEN,0) AS NUMBER(9,2)) AS "TEN"' + CRLF
cQry += '   ,CAST(COALESCE(X.A_TRU,0) AS NUMBER(9,2)) AS "TRU"' + CRLF
cQry += '   ,CAST(COALESCE(X.A_VN ,0) AS NUMBER(9,2)) AS "VN"' 	+ CRLF 
cQry += "   FROM" 		 															+ CRLF
cQry += " (" 		 																+ CRLF
cQry += "     SELECT " 		 														+ CRLF
cQry += "        *" 		 														+ CRLF
cQry += "       FROM(" 		 														+ CRLF
cQry += "     SELECT " 		 														+ CRLF
cQry += "          CODIGO       CODIGO " 		 									+ CRLF
cQry += "         ,LOCAL        LOCAL" 		 										+ CRLF
cQry += "         ,SB1.B1_TIPO  TIPO" 		 										+ CRLF
cQry += "         ,SB1.B1_MRP   MRP" 		 										+ CRLF
cQry += "         ,DESCRICAO    DESCRICAO" 		 									+ CRLF
cQry += "         ,COALESCE(QUANTIDADE,0) QUANTIDADE" 		 						+ CRLF       
cQry += "       FROM(" 		 														+ CRLF  
cQry += "         SELECT '1. Saldo inicial' DESCRICAO" 		 						+ CRLF
cQry += "                 ,SB9.B9_COD CODIGO" 		 								+ CRLF
cQry += "                 ,SB9.B9_LOCAL LOCAL" 		 								+ CRLF
cQry += "                 ,SUM(SB9.B9_QINI) QUANTIDADE" 		 					+ CRLF
cQry += "           FROM " + RetSqlName("SB9") + " SB9 "  		 					+ CRLF
cQry += "          WHERE SB9.D_E_L_E_T_ = ' '" 		 								+ CRLF
cQry += "            AND SB9.B9_DATA = '20191231' " 		 						+ CRLF
cQry += "            AND SB9.B9_FILIAL = '" + FWxFilial("SB9") + "'" 		 		+ CRLF
cQry += "          GROUP BY SB9.B9_COD , SB9.B9_LOCAL  " 		 					+ CRLF        
cQry += "         UNION ALL" 		 												+ CRLF        
cQry += "         SELECT           '2. ENT. - Entrada de notas fiscais' DESCRICAO"  + CRLF
cQry += "                 ,SD1.D1_COD CODIGO" 		 								+ CRLF
cQry += "                 ,SD1.D1_LOCAL LOCAL" 		 								+ CRLF
cQry += "                 ,SUM(SD1.D1_QUANT) QUANTIDADE" 		 					+ CRLF
cQry += "           FROM " + RetSqlName("SD1") + " SD1 "		 		+ CRLF
cQry += "          INNER JOIN " + RetSqlName("SF4") + " SF4 "		 	+ CRLF
cQry += "             ON SD1.D1_TES = SF4.F4_CODIGO" 		 						+ CRLF
cQry += "            AND SF4.F4_ESTOQUE = 'S'" 		 								+ CRLF
cQry += "            AND SF4.D_E_L_E_T_ = ' '" 		 								+ CRLF
cQry += "          WHERE SD1.D_E_L_E_T_ = ' '" 		 								+ CRLF
cQry += "            AND SD1.D1_FILIAL = '" + FWxFilial("SD1") + "'"	 			+ CRLF
cQry += "            AND SD1.D1_DTDIGIT >= '20200101' " 		 					+ CRLF
cQry += "         GROUP BY SD1.D1_COD, SD1.D1_LOCAL" 		 						+ CRLF  
cQry += "         UNION ALL" 		 												+ CRLF
cQry += "         SELECT CASE D3_CF" 		 																									+ CRLF
cQry += "                   WHEN 'RE0'  THEN '3. SAI. - RE0 - Baixa manual'" 		 															+ CRLF
cQry += "                   WHEN 'RE1'  THEN '3. SAI. - RE1 - Baixa automática'" 		 														+ CRLF
cQry += "                   WHEN 'RE2'  THEN '3. SAI. - RE2 - Baixa automática de material de apropriação indireta'" 							+ CRLF
cQry += "                   WHEN 'RE3'  THEN '3. SAI. - RE3 - Transferência em geral'" 		 													+ CRLF
cQry += "                  	WHEN 'RE3*' THEN '3. SAI. - RE3* - Baixa ao Armazém de Processo (MV_LOCPROC)'" 		 								+ CRLF
cQry += "                   WHEN 'RE4'  THEN '3. SAI. - RE4 - Baixa por transferência'" 		 												+ CRLF
cQry += "                   WHEN 'RE5'  THEN '3. SAI. - RE5 - Baixa informando OP na nota fiscal de entrada'" 		 							+ CRLF
cQry += "                   WHEN 'RE6'  THEN '3. SAI. - RE6 - Baixa valorizada'" 		 														+ CRLF
cQry += "                   WHEN 'RE7'  THEN '3. SAI. - RE7 - Baixa para transferência de um para “N”'" 		 								+ CRLF
cQry += "                   WHEN 'RE9'  THEN '3. SAI. - RE9 - Baixa para OP sem agregar custo'" 		 										+ CRLF
cQry += "                   WHEN 'DE0'  THEN '2. ENT. - DE0 - Entrada manual'" 		 															+ CRLF
cQry += "                   WHEN 'DE1'  THEN '2. ENT. - DE1 - Entrada automática - estorno da produção'" 		 								+ CRLF
cQry += "                   WHEN 'DE2'  THEN '2. ENT. - DE2 - Entrada automática de material de apropriação indireta - estorno da produção'"  	+ CRLF
cQry += "                   WHEN 'DE3'  THEN '2. ENT. - DE3 - Estorno de transferência para local de apropriação indireta'" 		 			+ CRLF
cQry += "                   WHEN 'DE3*' THEN '2. ENT. - DE3* - Entrada do Armazém de Processo (MV_LOCPROC)'" 		 							+ CRLF
cQry += "                   WHEN 'DE4'  THEN '2. ENT. - DE4 - Entrada por transferência'" 		 												+ CRLF
cQry += "                   WHEN 'DE5'  THEN '2. ENT. - DE5 - Entrada de material apropriado em OP – (exclusão de nota fiscal de entrada)'" 	+ CRLF
cQry += "                   WHEN 'DE6'  THEN '2. ENT. - DE6 - Entrada valorizada'" 		 														+ CRLF
cQry += "                   WHEN 'DE7'  THEN '2. ENT. - DE7 - Entrada de transferência de um para “N”'" 		 								+ CRLF
cQry += "                   WHEN 'DE9'  THEN '2. ENT. - DE9 - Entrada para OP sem agregar custo'" 		 										+ CRLF              
cQry += "                   WHEN 'PR0'  THEN '3. PRD - PR0 - Produção manual'" 		 															+ CRLF
cQry += "                   WHEN 'PR1'  THEN '3. PRD - PR1 - Produção automática'" 		 														+ CRLF              
cQry += "                   WHEN 'ER0'  THEN '2. ESTORNO - ER0 -  Estorno de produção manual'" 		 											+ CRLF
cQry += "                   WHEN 'ER1'  THEN '2. ESTORNO - ER1 -  Estorno de produção automática'" 		 										+ CRLF
cQry += "                   ELSE 'ERRO'" 		 																								+ CRLF
cQry += "                 END " 		 																										+ CRLF
cQry += "                ,D3_COD" 		 																										+ CRLF
cQry += "                ,SD3.D3_LOCAL " 		 																								+ CRLF
cQry += "                ,SUM(SD3.D3_QUANT) * (CASE WHEN D3_CF LIKE 'D%' OR D3_CF LIKE 'E%' THEN 1 ELSE (-1) END)" 		 						+ CRLF
cQry += "           FROM " + RetSqlName("SD3") + " SD3 " 	+ CRLF
cQry += "          WHERE SD3.D_E_L_E_T_ = ' '" 		 					+ CRLF
cQry += "            AND SD3.D3_FILIAL = '" + FWxFilial("SD3") + "'" 	+ CRLF
cQry += "            AND SD3.D3_EMISSAO >= '" 	+ DtoS(mv_par01) + "'"  + CRLF
cQry += "            AND SD3.D3_ESTORNO = ' '" 		 					+ CRLF
cQry += "          GROUP BY D3_CF, D3_COD, SD3.D3_LOCAL" 		 		+ CRLF     
cQry += "         UNION ALL " 		 									+ CRLF    
cQry += "         SELECT           '3. SAI - Saída de notas fiscais' " 	+ CRLF
cQry += "                 ,SD2.D2_COD" 		 							+ CRLF
cQry += "                 ,SD2.D2_LOCAL" 		 						+ CRLF
cQry += "                 ,SUM(SD2.D2_QUANT) * (-1) " 		 			+ CRLF 
cQry += "           FROM " + RetSqlName("SD2") + " SD2 " 	+ CRLF
cQry += "          INNER JOIN " + RetSqlName("SF4") + " SF4"+ CRLF
cQry += "             ON SD2.D2_TES = SF4.F4_CODIGO" 		 			+ CRLF
cQry += "            AND SF4.F4_ESTOQUE = 'S'" 		 					+ CRLF
cQry += "            AND SF4.D_E_L_E_T_ = ' '" 		 					+ CRLF
cQry += "          WHERE SD2.D_E_L_E_T_ = ' '" 		 					+ CRLF
cQry += "            AND SD2.D2_FILIAL = '" + FWxFilial("SD2") + "'" 	+ CRLF
cQry += "            AND SD2.D2_EMISSAO >= '" + DtoS(mv_par01) + "'" 	+ CRLF
cQry += "          GROUP BY SD2.D2_COD, SD2.D2_LOCAL" 		 			+ CRLF      
cQry += "         UNION ALL" 		 									+ CRLF        
cQry += "         (" 		 											+ CRLF
cQry += "         SELECT " 		 										+ CRLF
cQry += "             '4. Inventario Jun/21' " 		 					+ CRLF
cQry += "            ,CODIGO" 		 									+ CRLF
cQry += "            ,LOCAL" 		 									+ CRLF
cQry += "            ,(" 		 										+ CRLF
cQry += "             SUM(QUANTIDADE)" 		 							+ CRLF
cQry += "             -" 		 										+ CRLF
cQry += "             COALESCE(" 		 								+ CRLF
cQry += "             (SELECT " 		 								+ CRLF
cQry += "                 SUM(B7_QUANT)" 		 						+ CRLF
cQry += "               FROM " + RetSqlName("SB7") + " SB7" + CRLF
cQry += "              WHERE D_E_L_E_T_ = ' '" 		 					+ CRLF
cQry += "                AND B7_DATA BETWEEN '" + DtoS(mv_par01) + "' AND '" + DtoS(mv_par02) + "'" + CRLF
cQry += "                AND B7_COD = X.CODIGO" 		 				+ CRLF
cQry += "                AND B7_LOCAL = X.LOCAL" 		 				+ CRLF
cQry += "              GROUP BY SB7.B7_COD, SB7.B7_LOCAL  ),0) " 		+ CRLF
cQry += "             ) * (-1) INVENTARIO" 		 						+ CRLF
cQry += "           FROM " 		 										+ CRLF
cQry += "         ( " 		 											+ CRLF
cQry += "             SELECT  SB9.B9_COD CODIGO" 		 				+ CRLF
cQry += "                    ,SB9.B9_LOCAL LOCAL" 		 				+ CRLF
cQry += "                    ,SUM(SB9.B9_QINI) QUANTIDADE" 		 		+ CRLF
cQry += "               FROM " + RetSqlName("SB9") + " SB9 "+ CRLF
cQry += "              WHERE SB9.D_E_L_E_T_ = ' '" 		 				+ CRLF
cQry += "                AND SB9.B9_DATA = '20191231' " 		 		+ CRLF
cQry += "              GROUP BY SB9.B9_COD , SB9.B9_LOCAL  " 		 	+ CRLF     
cQry += "             UNION ALL" 		 								+ CRLF
cQry += "            SELECT  SD1.D1_COD CODIGO" 		 				+ CRLF
cQry += "                    ,SD1.D1_LOCAL LOCAL" 		 				+ CRLF
cQry += "                    ,SUM(SD1.D1_QUANT) QUANTIDADE" 		 	+ CRLF
cQry += "               FROM " + RetSqlName("SD1") + " SD1 "+ CRLF
cQry += "              INNER JOIN " + RetSqlName("SF4") + " SF4 "+ CRLF
cQry += "                 ON SD1.D1_TES = SF4.F4_CODIGO" 		 		+ CRLF
cQry += "                AND SF4.F4_ESTOQUE = 'S'" 		 				+ CRLF
cQry += "                AND SF4.D_E_L_E_T_ = ' '" 		 				+ CRLF
cQry += "              WHERE SD1.D_E_L_E_T_ = ' '" 		 				+ CRLF
cQry += "                AND SD1.D1_FILIAL = '" + FWxFilial("SD1") + "'"	+ CRLF
cQry += "                AND SD1.D1_DTDIGIT BETWEEN '" + DtoS(mv_par01) + "' AND '" + DtoS(mv_par02) + "'" + CRLF
cQry += "             GROUP BY SD1.D1_COD, SD1.D1_LOCAL" 					   + CRLF          
cQry += "             UNION ALL" 		 									   + CRLF
cQry += "             SELECT  D3_COD" 		 								   + CRLF
cQry += "                    ,SD3.D3_LOCAL D3_LOCAL " 		 				   + CRLF
cQry += "                    ,SUM(SD3.D3_QUANT) * (CASE WHEN D3_CF LIKE 'D%' OR D3_CF LIKE 'E%' THEN 1 ELSE (-1) END) D3_QUANT" + CRLF 
cQry += "               FROM " + RetSqlName("SD3") + " SD3 " 		+ CRLF
cQry += "              WHERE SD3.D_E_L_E_T_ = ' '" 		 						+ CRLF
cQry += "                AND SD3.D3_FILIAL = '" + FWxFilial("SD3") + "'"		+ CRLF
cQry += "               AND SD3.D3_EMISSAO BETWEEN '" + DtoS(mv_par01) + "' AND '" + DtoS(mv_par02) + "'" + CRLF
cQry += "                AND SD3.D3_ESTORNO = ' '" 		 						+ CRLF
cQry += "              GROUP BY D3_CF, D3_COD, SD3.D3_LOCAL " 		 			+ CRLF           
cQry += "              UNION ALL " 		 										+ CRLF             
cQry += "             SELECT  SD2.D2_COD" 		 								+ CRLF
cQry += "                    ,SD2.D2_LOCAL" 		 							+ CRLF
cQry += "                    ,SUM(SD2.D2_QUANT) * (-1)  " 		 				+ CRLF
cQry += "               FROM " + RetSqlName("SD2") + " SD2 "		+ CRLF
cQry += "              INNER JOIN " + RetSqlName("SF4") + " SF4 " 	+ CRLF
cQry += "                 ON SD2.D2_TES = SF4.F4_CODIGO" 		 				+ CRLF
cQry += "                AND SF4.F4_ESTOQUE = 'S'" 		 						+ CRLF
cQry += "                AND SF4.D_E_L_E_T_ = ' '" 		 						+ CRLF
cQry += "              WHERE SD2.D_E_L_E_T_ = ' '" 		 						+ CRLF
cQry += "                AND SD2.D2_FILIAL = '" + FWxFilial("SD2") + "'"	 	+ CRLF
cQry += "                AND SD2.D2_EMISSAO BETWEEN '" + DtoS(mv_par01) + "' AND '" + DtoS(mv_par02) + "'" + CRLF
cQry += "              GROUP BY SD2.D2_COD, SD2.D2_LOCAL" 		 				+ CRLF
cQry += "              ) X" 		 											+ CRLF
cQry += "          GROUP BY CODIGO , LOCAL" 		 							+ CRLF
cQry += "         )" 		 													+ CRLF
cQry += "         UNION ALL" 		 											+ CRLF     
cQry += "         SELECT '5. Saldo atual' " 		 							+ CRLF
cQry += "                ,B2_COD" 		 										+ CRLF
cQry += "                ,B2_LOCAL" 		 									+ CRLF
cQry += "                ,B2_QATU" 		 										+ CRLF
cQry += "           FROM " + RetSqlName("SB2") + " SB2 " 		 	+ CRLF
cQry += "          WHERE SB2.B2_FILIAL = '" + FWxFilial("SB2") + "'"		 	+ CRLF
cQry += "            AND D_E_L_E_T_ = ' '" 		 								+ CRLF   
cQry += "         ) X" 		 													+ CRLF  
cQry += "      LEFT JOIN " + RetSqlName("SB1") + " SB1 " 		 	+ CRLF
cQry += "        ON SB1.B1_COD = X.CODIGO" 		 								+ CRLF
cQry += "     WHERE X.CODIGO = 'LE95'" 		 									+ CRLF
cQry += "     )" 		 														+ CRLF
cQry += "     PIVOT(									" 		 				+ CRLF
cQry += "  			SUM(COALESCE(QUANTIDADE,0)) "								+ CRLF
cQry += "	FOR LOCAL IN ('001' AS  "+ CRLF
cQry += '		"A_001",	'+ CRLF
cQry += "		'011' AS	"+ CRLF
cQry += '		"A_011",	'+ CRLF
cQry += "		'040' AS	"+ CRLF
cQry += '		"A_040",	'+ CRLF
cQry += "		'180' AS	"+ CRLF
cQry += '		"A_180",	'+ CRLF
cQry += "		'181' AS 	"+ CRLF
cQry += '		"A_181",	'+ CRLF
cQry += "		'182' AS 	"+ CRLF
cQry += '		"A_182",	'+ CRLF
cQry += "		'220' AS	"+ CRLF 
cQry += '		"A_220",	'+ CRLF
cQry += "		'907' AS 	"+ CRLF
cQry += '		"A_907",	'+ CRLF
cQry += "		'909' AS	"+ CRLF 
cQry += '		"A_909",	'+ CRLF
cQry += "		'910' AS	"+ CRLF 
cQry += '		"A_910",	'+ CRLF
cQry += "		'HOM' AS	"+ CRLF 
cQry += '		"A_HOM",	'+ CRLF
cQry += "		'IND' AS 	"+ CRLF
cQry += '		"A_IND", 	'+ CRLF
cQry += "		'PRD' AS 	"+ CRLF 
cQry += '		"A_PRD", 	'+ CRLF
cQry += "		'QHS' AS 	"+ CRLF 
cQry += '		"A_QHS", 	'+ CRLF
cQry += "		'QUI' AS 	"+ CRLF 
cQry += '		"A_QUI", 	'+ CRLF
cQry += "		'REF' AS 	"+ CRLF 
cQry += '		"A_REF", 	'+ CRLF
cQry += " 		'SHE' AS	"+ CRLF 
cQry += '		"A_SHE",	'+ CRLF
cQry += "		'TEN' AS 	"+ CRLF
cQry += '		"A_TEN",	'+ CRLF
cQry += "		'TRU' AS 	"+ CRLF
cQry += '		"A_TRU",	'+ CRLF
cQry += "		'VN ' AS	"+ CRLF
cQry += '		"A_VN")    )	'+ CRLF
cQry += "		) X		"+ CRLF
cQry += " ORDER BY DESCRICAO" 		 											+ CRLF


	cQry := ChangeQuery(cQry)

	// Executa a consulta.
	DbUseArea( .T., "TOPCONN", TcGenQry(,,cQry), cAliasTRB, .F., .T. )

	DbSelectArea((cAliasTRB))
	nTotReg := Contar(cAliasTRB,"!Eof()")
	(cAliasTRB)->(dbGoTop())
	If (cAliasTRB)->(!Eof())
			//Enquanto houver dados
		//oSectDad:Init() 

		// Criando o objeto que irá gerar o conteúdo do Excel.
		oFWMsExcel := FWMSExcelEx():New()

		// Aba 01
		oFWMsExcel:AddworkSheet(cAba) // Não utilizar número junto com sinal de menos. Ex.: 1-.

		// Criando a Tabela.
		oFWMsExcel:AddTable( cAba	,cTabela	)

        // Criando Colunas.
		oFWMsExcel:AddColumn( cAba	,cTabela	,"CODIGO"	,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba	,cTabela	,"TIPO"	    ,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba	,cTabela	,"DESCRICAO",2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba	,cTabela	,"001"	,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba	,cTabela	,"011"	,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba	,cTabela	,"040"	,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba	,cTabela	,"180"	,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba	,cTabela	,"181"	,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba	,cTabela	,"182"	,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba	,cTabela	,"220"	,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba	,cTabela	,"907"	,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba	,cTabela	,"909"	,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba	,cTabela	,"910"	,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba	,cTabela	,"HOM"	,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba	,cTabela	,"IND"	,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba	,cTabela	,"PRD"	,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba	,cTabela	,"QHS"	,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba	,cTabela	,"QUI"	,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba	,cTabela	,"REF"	,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba	,cTabela	,"SHE"	,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba	,cTabela	,"TEN"	,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba	,cTabela	,"TRU"	,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba	,cTabela	,"VN"	,2	,1	,.F.	) // Center - Texto

		
		
		DbSelectArea((cAliasTRB))
		(cAliasTRB)->(dbGoTop())
			
		While (cAliasTRB)->(!EoF())
			
			// Incrementa a mensagem na régua.
			IncProc("Exportando informações para Excel...")
            
			oFWMSExcel:AddRow( cAba ,cTabela	,{ 	(cAliasTRB)->CODIGO,;     //--Codigo
														(cAliasTRB)->TIPO,;       //--Tipo
														(cAliasTRB)->DESCRICAO,;  //--Descricao
														001,;    	 //--001
														011,;    	 //--011
														040,;	   	 //--040
														180,;    	 //--180
														181,;    	 //--181
														182,;	   	 //--182
														220,;    	 //--220
														907,;    	 //--907
														909,;	   	 //--909
														910,;    	 //--910
														HOM,;    	 //--HOM
														IND,;    	 //--IND
														PRD,;    	 //--PRD
														QHS,;    	 //--QHS
														QUI,;    	 //--QUI
														REF,;    	 //--REF
														SHE,;    	 //--SHE
														TEN,;    	 //--TEN
														TRU,;    	 //--TRU
														VN })	   	 //--VN											     														 
				(cAliasTRB)->(DbSkip())
				//oSectDad:Cell("DESCRICAO"):SetValue(StoD((cAliasTRB)->DESCRICAO))
	
				//Imprimindo a linha atual
				//oSectDad:PrintLine()

				//(cTabela)->(DbSkip())
		EndDo
	
	EndIf
Return

=======
#Include "Protheus.Ch"
#Include "Totvs.Ch"
#include 'parmtype.ch'
#include "TBICONN.CH"
#include 'TOPCONN.CH'


#Define CRLF Chr(13) + Chr(10)

/*/{Protheus.doc} ZWMSF020.PRW
Relatório de SLA - CAOA
@author Ademar Junior
@since 17/01/2025
@version 1.0
@type function
/*/

User Function ZWMSF020()
		
	Local	aArea 	:= FwGetArea()
	Local	dDtInMov := Ctod(Space(8))
	Local	dDtFiMov := Ctod(Space(8))
	Local	ListaPro := {'Aguard. Compras', 'Pedido Criado', 'Contrato Criado'}
	Local	SeqConsu := {'Digitação', 'Calculo', 'Cálculo Mensal'}
	Local	ListSN	 := {'Sim','Não'} 
	Local	ListSNS  := {'Sim', 'Não', 'Somente'}
	Local	nQualArm := Space(8)
	Local	cSaItaIt := Space(8)
	Local	cQualMoe := Space(8)
	Local	cMendPro := Space(8)
	Local	cSeqCons := Space(8)
	Local	cLTraPro := Space(8)
	Local	aPergs	 := {}
	Private	oReport
    Private cPerg   := PadR ("ZWMSF20X", Len (SX1->X1_GRUPO))

  
	
	aAdd(aPergs, {1,"Data Inicio dos Movimentos "	,dDtInMov, /*Pict*/	,/*Valid*/			,/*F3*/		 ,/*When*/,50,.T.})  //MV_PAR01
	aAdd(aPergs, {1,"Data Final dos Movimentos "	,dDtFiMov, /*Pict*/	,MV_PAR02 > MV_PAR01,/*F3*/		 ,/*When*/,50,.T.})  //MV_PAR02
	aAdd(aPergs, {1,"Qual Armazem "					,nQualArm, /*Pict*/	,/*Valid*/			,/*F3*/	 	 ,/*When*/,50,.F.})  //MV_PAR03
	aAdd(aPergs ,{2,"Saldo Item a Item "			,cSaItaIt, ListSN	, 50				,'.T.'		 ,.F.})  			 //MV_PAR04 
	aAdd(aPergs ,{2,"Qual Moeda "					,cQualMoe, ListSNS	, 50				,'.T.' 		 ,.F.}) 			 //MV_PAR05
	aAdd(aPergs, {2,"Mostra o Endereco do Produto "	,cMendPro, ListSN	, 50				,'.T.'  	 ,.F.}) 			 //MV_PAR06
	aAdd(aPergs, {2,"Sequencia da Consulta "		,cSeqCons, SeqConsu , 70				,'.T.'	 	 ,.F.})  			 //MV_PAR07
	aAdd(aPergs, {2,"Lista as Transf.do.Produto "	,cLTraPro, ListaPro , 70				,'.T.'       ,.F.})  			 //MV_PAR08
	

	If ParamBox(aPergs, "Informe os parâmetros", , , , , , , , , .F., .F.)
		oReport := ZWMSF20A()
	
	EndIf

	FWRestArea(aArea)
	//CriSx1()
	//ZWMSF20A()
	

Return
Static Function ZWMSF20A(cArquivo)
    Local cQry		 := ""
	//Local nTotal	 := 0
	Local cAliasTRB	 := GetNextAlias()
	Local cAba		 := "Kardex Sintetico"
	Local cTabela	 := "Relatório Kardex Sintetico"




	//If !ApOleClient( "MSExcel" )
//		MsgAlert( "Microsoft Excel não instalado!!" )
//		Return
//	EndIf


	If Select( (cAliasTRB) ) > 0
		(cAliasTRB)->(DbCloseArea())
	EndIf
cQry += " SELECT " 		 										+ CRLF
cQry += "    RTRIM(LTRIM(CODIGO)) CODIGO" 		 				+ CRLF
cQry += "   ,TIPO" 		 										+ CRLF
cQry += "   ,DESCRICAO" 		 								+ CRLF
cQry += '  	,CAST(COALESCE(X.A_001,0) AS NUMBER(9,2)) AS "001"' + CRLF
cQry += '   ,CAST(COALESCE(X.A_011,0) AS NUMBER(9,2)) AS "011"' + CRLF
cQry += '   ,CAST(COALESCE(X.A_040,0) AS NUMBER(9,2)) AS "040"'	+ CRLF
cQry += '   ,CAST(COALESCE(X.A_180,0) AS NUMBER(9,2)) AS "180"' + CRLF
cQry += '   ,CAST(COALESCE(X.A_181,0) AS NUMBER(9,2)) AS "181"' + CRLF
cQry += '   ,CAST(COALESCE(X.A_182,0) AS NUMBER(9,2)) AS "182"' + CRLF
cQry += '   ,CAST(COALESCE(X.A_220,0) AS NUMBER(9,2)) AS "220"' + CRLF
cQry += '   ,CAST(COALESCE(X.A_907,0) AS NUMBER(9,2)) AS "907"' + CRLF
cQry += '   ,CAST(COALESCE(X.A_909,0) AS NUMBER(9,2)) AS "909"' + CRLF
cQry += '   ,CAST(COALESCE(X.A_909,0) AS NUMBER(9,2)) AS "910"' + CRLF
cQry += '   ,CAST(COALESCE(X.A_HOM,0) AS NUMBER(9,2)) AS "HOM"' + CRLF
cQry += '   ,CAST(COALESCE(X.A_IND,0) AS NUMBER(9,2)) AS "IND"' + CRLF
cQry += '   ,CAST(COALESCE(X.A_PRD,0) AS NUMBER(9,2)) AS "PRD"' + CRLF
cQry += '   ,CAST(COALESCE(X.A_QHS,0) AS NUMBER(9,2)) AS "QHS"' + CRLF
cQry += '   ,CAST(COALESCE(X.A_QUI,0) AS NUMBER(9,2)) AS "QUI"'	+ CRLF
cQry += '   ,CAST(COALESCE(X.A_REF,0) AS NUMBER(9,2)) AS "REF"' + CRLF
cQry += '   ,CAST(COALESCE(X.A_SHE,0) AS NUMBER(9,2)) AS "SHE"' + CRLF
cQry += '   ,CAST(COALESCE(X.A_TEN,0) AS NUMBER(9,2)) AS "TEN"' + CRLF
cQry += '   ,CAST(COALESCE(X.A_TRU,0) AS NUMBER(9,2)) AS "TRU"' + CRLF
cQry += '   ,CAST(COALESCE(X.A_VN ,0) AS NUMBER(9,2)) AS "VN"' 	+ CRLF 
cQry += "   FROM" 		 															+ CRLF
cQry += " (" 		 																+ CRLF
cQry += "     SELECT " 		 														+ CRLF
cQry += "        *" 		 														+ CRLF
cQry += "       FROM(" 		 														+ CRLF
cQry += "     SELECT " 		 														+ CRLF
cQry += "          CODIGO       CODIGO " 		 									+ CRLF
cQry += "         ,LOCAL        LOCAL" 		 										+ CRLF
cQry += "         ,SB1.B1_TIPO  TIPO" 		 										+ CRLF
cQry += "         ,SB1.B1_MRP   MRP" 		 										+ CRLF
cQry += "         ,DESCRICAO    DESCRICAO" 		 									+ CRLF
cQry += "         ,COALESCE(QUANTIDADE,0) QUANTIDADE" 		 						+ CRLF       
cQry += "       FROM(" 		 														+ CRLF  
cQry += "         SELECT '1. Saldo inicial' DESCRICAO" 		 						+ CRLF
cQry += "                 ,SB9.B9_COD CODIGO" 		 								+ CRLF
cQry += "                 ,SB9.B9_LOCAL LOCAL" 		 								+ CRLF
cQry += "                 ,SUM(SB9.B9_QINI) QUANTIDADE" 		 					+ CRLF
cQry += "           FROM " + RetSqlName("SB9") + " SB9 "  		 					+ CRLF
cQry += "          WHERE SB9.D_E_L_E_T_ = ' '" 		 								+ CRLF
cQry += "            AND SB9.B9_DATA = '20191231' " 		 						+ CRLF
cQry += "            AND SB9.B9_FILIAL = '" + FWxFilial("SB9") + "'" 		 		+ CRLF
cQry += "          GROUP BY SB9.B9_COD , SB9.B9_LOCAL  " 		 					+ CRLF        
cQry += "         UNION ALL" 		 												+ CRLF        
cQry += "         SELECT           '2. ENT. - Entrada de notas fiscais' DESCRICAO"  + CRLF
cQry += "                 ,SD1.D1_COD CODIGO" 		 								+ CRLF
cQry += "                 ,SD1.D1_LOCAL LOCAL" 		 								+ CRLF
cQry += "                 ,SUM(SD1.D1_QUANT) QUANTIDADE" 		 					+ CRLF
cQry += "           FROM " + RetSqlName("SD1") + " SD1 "		 		+ CRLF
cQry += "          INNER JOIN " + RetSqlName("SF4") + " SF4 "		 	+ CRLF
cQry += "             ON SD1.D1_TES = SF4.F4_CODIGO" 		 						+ CRLF
cQry += "            AND SF4.F4_ESTOQUE = 'S'" 		 								+ CRLF
cQry += "            AND SF4.D_E_L_E_T_ = ' '" 		 								+ CRLF
cQry += "          WHERE SD1.D_E_L_E_T_ = ' '" 		 								+ CRLF
cQry += "            AND SD1.D1_FILIAL = '" + FWxFilial("SD1") + "'"	 			+ CRLF
cQry += "            AND SD1.D1_DTDIGIT >= '20200101' " 		 					+ CRLF
cQry += "         GROUP BY SD1.D1_COD, SD1.D1_LOCAL" 		 						+ CRLF  
cQry += "         UNION ALL" 		 												+ CRLF
cQry += "         SELECT CASE D3_CF" 		 																									+ CRLF
cQry += "                   WHEN 'RE0'  THEN '3. SAI. - RE0 - Baixa manual'" 		 															+ CRLF
cQry += "                   WHEN 'RE1'  THEN '3. SAI. - RE1 - Baixa automática'" 		 														+ CRLF
cQry += "                   WHEN 'RE2'  THEN '3. SAI. - RE2 - Baixa automática de material de apropriação indireta'" 							+ CRLF
cQry += "                   WHEN 'RE3'  THEN '3. SAI. - RE3 - Transferência em geral'" 		 													+ CRLF
cQry += "                  	WHEN 'RE3*' THEN '3. SAI. - RE3* - Baixa ao Armazém de Processo (MV_LOCPROC)'" 		 								+ CRLF
cQry += "                   WHEN 'RE4'  THEN '3. SAI. - RE4 - Baixa por transferência'" 		 												+ CRLF
cQry += "                   WHEN 'RE5'  THEN '3. SAI. - RE5 - Baixa informando OP na nota fiscal de entrada'" 		 							+ CRLF
cQry += "                   WHEN 'RE6'  THEN '3. SAI. - RE6 - Baixa valorizada'" 		 														+ CRLF
cQry += "                   WHEN 'RE7'  THEN '3. SAI. - RE7 - Baixa para transferência de um para “N”'" 		 								+ CRLF
cQry += "                   WHEN 'RE9'  THEN '3. SAI. - RE9 - Baixa para OP sem agregar custo'" 		 										+ CRLF
cQry += "                   WHEN 'DE0'  THEN '2. ENT. - DE0 - Entrada manual'" 		 															+ CRLF
cQry += "                   WHEN 'DE1'  THEN '2. ENT. - DE1 - Entrada automática - estorno da produção'" 		 								+ CRLF
cQry += "                   WHEN 'DE2'  THEN '2. ENT. - DE2 - Entrada automática de material de apropriação indireta - estorno da produção'"  	+ CRLF
cQry += "                   WHEN 'DE3'  THEN '2. ENT. - DE3 - Estorno de transferência para local de apropriação indireta'" 		 			+ CRLF
cQry += "                   WHEN 'DE3*' THEN '2. ENT. - DE3* - Entrada do Armazém de Processo (MV_LOCPROC)'" 		 							+ CRLF
cQry += "                   WHEN 'DE4'  THEN '2. ENT. - DE4 - Entrada por transferência'" 		 												+ CRLF
cQry += "                   WHEN 'DE5'  THEN '2. ENT. - DE5 - Entrada de material apropriado em OP – (exclusão de nota fiscal de entrada)'" 	+ CRLF
cQry += "                   WHEN 'DE6'  THEN '2. ENT. - DE6 - Entrada valorizada'" 		 														+ CRLF
cQry += "                   WHEN 'DE7'  THEN '2. ENT. - DE7 - Entrada de transferência de um para “N”'" 		 								+ CRLF
cQry += "                   WHEN 'DE9'  THEN '2. ENT. - DE9 - Entrada para OP sem agregar custo'" 		 										+ CRLF              
cQry += "                   WHEN 'PR0'  THEN '3. PRD - PR0 - Produção manual'" 		 															+ CRLF
cQry += "                   WHEN 'PR1'  THEN '3. PRD - PR1 - Produção automática'" 		 														+ CRLF              
cQry += "                   WHEN 'ER0'  THEN '2. ESTORNO - ER0 -  Estorno de produção manual'" 		 											+ CRLF
cQry += "                   WHEN 'ER1'  THEN '2. ESTORNO - ER1 -  Estorno de produção automática'" 		 										+ CRLF
cQry += "                   ELSE 'ERRO'" 		 																								+ CRLF
cQry += "                 END " 		 																										+ CRLF
cQry += "                ,D3_COD" 		 																										+ CRLF
cQry += "                ,SD3.D3_LOCAL " 		 																								+ CRLF
cQry += "                ,SUM(SD3.D3_QUANT) * (CASE WHEN D3_CF LIKE 'D%' OR D3_CF LIKE 'E%' THEN 1 ELSE (-1) END)" 		 						+ CRLF
cQry += "           FROM " + RetSqlName("SD3") + " SD3 " 	+ CRLF
cQry += "          WHERE SD3.D_E_L_E_T_ = ' '" 		 					+ CRLF
cQry += "            AND SD3.D3_FILIAL = '" + FWxFilial("SD3") + "'" 	+ CRLF
cQry += "            AND SD3.D3_EMISSAO >= '" 	+ DtoS(mv_par01) + "'"  + CRLF
cQry += "            AND SD3.D3_ESTORNO = ' '" 		 					+ CRLF
cQry += "          GROUP BY D3_CF, D3_COD, SD3.D3_LOCAL" 		 		+ CRLF     
cQry += "         UNION ALL " 		 									+ CRLF    
cQry += "         SELECT           '3. SAI - Saída de notas fiscais' " 	+ CRLF
cQry += "                 ,SD2.D2_COD" 		 							+ CRLF
cQry += "                 ,SD2.D2_LOCAL" 		 						+ CRLF
cQry += "                 ,SUM(SD2.D2_QUANT) * (-1) " 		 			+ CRLF 
cQry += "           FROM " + RetSqlName("SD2") + " SD2 " 	+ CRLF
cQry += "          INNER JOIN " + RetSqlName("SF4") + " SF4"+ CRLF
cQry += "             ON SD2.D2_TES = SF4.F4_CODIGO" 		 			+ CRLF
cQry += "            AND SF4.F4_ESTOQUE = 'S'" 		 					+ CRLF
cQry += "            AND SF4.D_E_L_E_T_ = ' '" 		 					+ CRLF
cQry += "          WHERE SD2.D_E_L_E_T_ = ' '" 		 					+ CRLF
cQry += "            AND SD2.D2_FILIAL = '" + FWxFilial("SD2") + "'" 	+ CRLF
cQry += "            AND SD2.D2_EMISSAO >= '" + DtoS(mv_par01) + "'" 	+ CRLF
cQry += "          GROUP BY SD2.D2_COD, SD2.D2_LOCAL" 		 			+ CRLF      
cQry += "         UNION ALL" 		 									+ CRLF        
cQry += "         (" 		 											+ CRLF
cQry += "         SELECT " 		 										+ CRLF
cQry += "             '4. Inventario Jun/21' " 		 					+ CRLF
cQry += "            ,CODIGO" 		 									+ CRLF
cQry += "            ,LOCAL" 		 									+ CRLF
cQry += "            ,(" 		 										+ CRLF
cQry += "             SUM(QUANTIDADE)" 		 							+ CRLF
cQry += "             -" 		 										+ CRLF
cQry += "             COALESCE(" 		 								+ CRLF
cQry += "             (SELECT " 		 								+ CRLF
cQry += "                 SUM(B7_QUANT)" 		 						+ CRLF
cQry += "               FROM " + RetSqlName("SB7") + " SB7" + CRLF
cQry += "              WHERE D_E_L_E_T_ = ' '" 		 					+ CRLF
cQry += "                AND B7_DATA BETWEEN '" + DtoS(mv_par01) + "' AND '" + DtoS(mv_par02) + "'" + CRLF
cQry += "                AND B7_COD = X.CODIGO" 		 				+ CRLF
cQry += "                AND B7_LOCAL = X.LOCAL" 		 				+ CRLF
cQry += "              GROUP BY SB7.B7_COD, SB7.B7_LOCAL  ),0) " 		+ CRLF
cQry += "             ) * (-1) INVENTARIO" 		 						+ CRLF
cQry += "           FROM " 		 										+ CRLF
cQry += "         ( " 		 											+ CRLF
cQry += "             SELECT  SB9.B9_COD CODIGO" 		 				+ CRLF
cQry += "                    ,SB9.B9_LOCAL LOCAL" 		 				+ CRLF
cQry += "                    ,SUM(SB9.B9_QINI) QUANTIDADE" 		 		+ CRLF
cQry += "               FROM " + RetSqlName("SB9") + " SB9 "+ CRLF
cQry += "              WHERE SB9.D_E_L_E_T_ = ' '" 		 				+ CRLF
cQry += "                AND SB9.B9_DATA = '20191231' " 		 		+ CRLF
cQry += "              GROUP BY SB9.B9_COD , SB9.B9_LOCAL  " 		 	+ CRLF     
cQry += "             UNION ALL" 		 								+ CRLF
cQry += "            SELECT  SD1.D1_COD CODIGO" 		 				+ CRLF
cQry += "                    ,SD1.D1_LOCAL LOCAL" 		 				+ CRLF
cQry += "                    ,SUM(SD1.D1_QUANT) QUANTIDADE" 		 	+ CRLF
cQry += "               FROM " + RetSqlName("SD1") + " SD1 "+ CRLF
cQry += "              INNER JOIN " + RetSqlName("SF4") + " SF4 "+ CRLF
cQry += "                 ON SD1.D1_TES = SF4.F4_CODIGO" 		 		+ CRLF
cQry += "                AND SF4.F4_ESTOQUE = 'S'" 		 				+ CRLF
cQry += "                AND SF4.D_E_L_E_T_ = ' '" 		 				+ CRLF
cQry += "              WHERE SD1.D_E_L_E_T_ = ' '" 		 				+ CRLF
cQry += "                AND SD1.D1_FILIAL = '" + FWxFilial("SD1") + "'"	+ CRLF
cQry += "                AND SD1.D1_DTDIGIT BETWEEN '" + DtoS(mv_par01) + "' AND '" + DtoS(mv_par02) + "'" + CRLF
cQry += "             GROUP BY SD1.D1_COD, SD1.D1_LOCAL" 					   + CRLF          
cQry += "             UNION ALL" 		 									   + CRLF
cQry += "             SELECT  D3_COD" 		 								   + CRLF
cQry += "                    ,SD3.D3_LOCAL D3_LOCAL " 		 				   + CRLF
cQry += "                    ,SUM(SD3.D3_QUANT) * (CASE WHEN D3_CF LIKE 'D%' OR D3_CF LIKE 'E%' THEN 1 ELSE (-1) END) D3_QUANT" + CRLF 
cQry += "               FROM " + RetSqlName("SD3") + " SD3 " 		+ CRLF
cQry += "              WHERE SD3.D_E_L_E_T_ = ' '" 		 						+ CRLF
cQry += "                AND SD3.D3_FILIAL = '" + FWxFilial("SD3") + "'"		+ CRLF
cQry += "               AND SD3.D3_EMISSAO BETWEEN '" + DtoS(mv_par01) + "' AND '" + DtoS(mv_par02) + "'" + CRLF
cQry += "                AND SD3.D3_ESTORNO = ' '" 		 						+ CRLF
cQry += "              GROUP BY D3_CF, D3_COD, SD3.D3_LOCAL " 		 			+ CRLF           
cQry += "              UNION ALL " 		 										+ CRLF             
cQry += "             SELECT  SD2.D2_COD" 		 								+ CRLF
cQry += "                    ,SD2.D2_LOCAL" 		 							+ CRLF
cQry += "                    ,SUM(SD2.D2_QUANT) * (-1)  " 		 				+ CRLF
cQry += "               FROM " + RetSqlName("SD2") + " SD2 "		+ CRLF
cQry += "              INNER JOIN " + RetSqlName("SF4") + " SF4 " 	+ CRLF
cQry += "                 ON SD2.D2_TES = SF4.F4_CODIGO" 		 				+ CRLF
cQry += "                AND SF4.F4_ESTOQUE = 'S'" 		 						+ CRLF
cQry += "                AND SF4.D_E_L_E_T_ = ' '" 		 						+ CRLF
cQry += "              WHERE SD2.D_E_L_E_T_ = ' '" 		 						+ CRLF
cQry += "                AND SD2.D2_FILIAL = '" + FWxFilial("SD2") + "'"	 	+ CRLF
cQry += "                AND SD2.D2_EMISSAO BETWEEN '" + DtoS(mv_par01) + "' AND '" + DtoS(mv_par02) + "'" + CRLF
cQry += "              GROUP BY SD2.D2_COD, SD2.D2_LOCAL" 		 				+ CRLF
cQry += "              ) X" 		 											+ CRLF
cQry += "          GROUP BY CODIGO , LOCAL" 		 							+ CRLF
cQry += "         )" 		 													+ CRLF
cQry += "         UNION ALL" 		 											+ CRLF     
cQry += "         SELECT '5. Saldo atual' " 		 							+ CRLF
cQry += "                ,B2_COD" 		 										+ CRLF
cQry += "                ,B2_LOCAL" 		 									+ CRLF
cQry += "                ,B2_QATU" 		 										+ CRLF
cQry += "           FROM " + RetSqlName("SB2") + " SB2 " 		 	+ CRLF
cQry += "          WHERE SB2.B2_FILIAL = '" + FWxFilial("SB2") + "'"		 	+ CRLF
cQry += "            AND D_E_L_E_T_ = ' '" 		 								+ CRLF   
cQry += "         ) X" 		 													+ CRLF  
cQry += "      LEFT JOIN " + RetSqlName("SB1") + " SB1 " 		 	+ CRLF
cQry += "        ON SB1.B1_COD = X.CODIGO" 		 								+ CRLF
cQry += "     WHERE X.CODIGO = 'LE95'" 		 									+ CRLF
cQry += "     )" 		 														+ CRLF
cQry += "     PIVOT(									" 		 				+ CRLF
cQry += "  			SUM(COALESCE(QUANTIDADE,0)) "								+ CRLF
cQry += "	FOR LOCAL IN ('001' AS  "+ CRLF
cQry += '		"A_001",	'+ CRLF
cQry += "		'011' AS	"+ CRLF
cQry += '		"A_011",	'+ CRLF
cQry += "		'040' AS	"+ CRLF
cQry += '		"A_040",	'+ CRLF
cQry += "		'180' AS	"+ CRLF
cQry += '		"A_180",	'+ CRLF
cQry += "		'181' AS 	"+ CRLF
cQry += '		"A_181",	'+ CRLF
cQry += "		'182' AS 	"+ CRLF
cQry += '		"A_182",	'+ CRLF
cQry += "		'220' AS	"+ CRLF 
cQry += '		"A_220",	'+ CRLF
cQry += "		'907' AS 	"+ CRLF
cQry += '		"A_907",	'+ CRLF
cQry += "		'909' AS	"+ CRLF 
cQry += '		"A_909",	'+ CRLF
cQry += "		'910' AS	"+ CRLF 
cQry += '		"A_910",	'+ CRLF
cQry += "		'HOM' AS	"+ CRLF 
cQry += '		"A_HOM",	'+ CRLF
cQry += "		'IND' AS 	"+ CRLF
cQry += '		"A_IND", 	'+ CRLF
cQry += "		'PRD' AS 	"+ CRLF 
cQry += '		"A_PRD", 	'+ CRLF
cQry += "		'QHS' AS 	"+ CRLF 
cQry += '		"A_QHS", 	'+ CRLF
cQry += "		'QUI' AS 	"+ CRLF 
cQry += '		"A_QUI", 	'+ CRLF
cQry += "		'REF' AS 	"+ CRLF 
cQry += '		"A_REF", 	'+ CRLF
cQry += " 		'SHE' AS	"+ CRLF 
cQry += '		"A_SHE",	'+ CRLF
cQry += "		'TEN' AS 	"+ CRLF
cQry += '		"A_TEN",	'+ CRLF
cQry += "		'TRU' AS 	"+ CRLF
cQry += '		"A_TRU",	'+ CRLF
cQry += "		'VN ' AS	"+ CRLF
cQry += '		"A_VN")    )	'+ CRLF
cQry += "		) X		"+ CRLF
cQry += " ORDER BY DESCRICAO" 		 											+ CRLF


	cQry := ChangeQuery(cQry)

	// Executa a consulta.
	DbUseArea( .T., "TOPCONN", TcGenQry(,,cQry), cAliasTRB, .F., .T. )

	DbSelectArea((cAliasTRB))
	nTotReg := Contar(cAliasTRB,"!Eof()")
	(cAliasTRB)->(dbGoTop())
	If (cAliasTRB)->(!Eof())
			//Enquanto houver dados
		//oSectDad:Init() 

		// Criando o objeto que irá gerar o conteúdo do Excel.
		oFWMsExcel := FWMSExcelEx():New()

		// Aba 01
		oFWMsExcel:AddworkSheet(cAba) // Não utilizar número junto com sinal de menos. Ex.: 1-.

		// Criando a Tabela.
		oFWMsExcel:AddTable( cAba	,cTabela	)

        // Criando Colunas.
		oFWMsExcel:AddColumn( cAba	,cTabela	,"CODIGO"	,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba	,cTabela	,"TIPO"	    ,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba	,cTabela	,"DESCRICAO",2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba	,cTabela	,"001"	,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba	,cTabela	,"011"	,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba	,cTabela	,"040"	,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba	,cTabela	,"180"	,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba	,cTabela	,"181"	,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba	,cTabela	,"182"	,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba	,cTabela	,"220"	,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba	,cTabela	,"907"	,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba	,cTabela	,"909"	,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba	,cTabela	,"910"	,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba	,cTabela	,"HOM"	,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba	,cTabela	,"IND"	,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba	,cTabela	,"PRD"	,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba	,cTabela	,"QHS"	,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba	,cTabela	,"QUI"	,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba	,cTabela	,"REF"	,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba	,cTabela	,"SHE"	,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba	,cTabela	,"TEN"	,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba	,cTabela	,"TRU"	,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba	,cTabela	,"VN"	,2	,1	,.F.	) // Center - Texto

		
		
		DbSelectArea((cAliasTRB))
		(cAliasTRB)->(dbGoTop())
			
		While (cAliasTRB)->(!EoF())
			
			// Incrementa a mensagem na régua.
			IncProc("Exportando informações para Excel...")
            
			oFWMSExcel:AddRow( cAba ,cTabela	,{ 	(cAliasTRB)->CODIGO,;     //--Codigo
														(cAliasTRB)->TIPO,;       //--Tipo
														(cAliasTRB)->DESCRICAO,;  //--Descricao
														001,;    	 //--001
														011,;    	 //--011
														040,;	   	 //--040
														180,;    	 //--180
														181,;    	 //--181
														182,;	   	 //--182
														220,;    	 //--220
														907,;    	 //--907
														909,;	   	 //--909
														910,;    	 //--910
														HOM,;    	 //--HOM
														IND,;    	 //--IND
														PRD,;    	 //--PRD
														QHS,;    	 //--QHS
														QUI,;    	 //--QUI
														REF,;    	 //--REF
														SHE,;    	 //--SHE
														TEN,;    	 //--TEN
														TRU,;    	 //--TRU
														VN })	   	 //--VN											     														 
				(cAliasTRB)->(DbSkip())
				//oSectDad:Cell("DESCRICAO"):SetValue(StoD((cAliasTRB)->DESCRICAO))
	
				//Imprimindo a linha atual
				//oSectDad:PrintLine()

				//(cTabela)->(DbSkip())
		EndDo
	
	EndIf
Return

>>>>>>> Stashed changes
