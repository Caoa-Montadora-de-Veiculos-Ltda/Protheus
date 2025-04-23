#Include "Protheus.Ch"
#Include "Totvs.Ch"
#include 'parmtype.ch'
#include "TBICONN.CH"
#include 'TOPCONN.CH'



#Define CRLF Chr(13) + Chr(10)
User Function ZEICF034()


    Local	aArea 	:= FwGetArea()
	Local	cPro := Space(15)
	Local	cAprocesso := Space(15)
	Local	aPergs	 := {}
	Private	oReport
    //Private cPerg   := PadR ("ZWMSF20X", Len (SX1->X1_GRUPO))

  	aAdd(aPergs, {1,"Do processo: "	 ,cPro, /*Pict*/	,/*Valid*/	,/*F3*/	,/*When*/,50,.T.})  //MV_PAR01
	aAdd(aPergs, {1,"Até o Processo:",cAprocesso, /*Pict*/	,/*Valid*/,/*F3*/ ,/*When*/,50,.T.})  //MV_PAR02

	

	If ParamBox(aPergs, "Correção da NCM", , , , , , , , , .F., .F.)
		// Verificar se os campos foram preenchidos corretamente
        oReport := ZEICF34()
	
	EndIf

	FWRestArea(aArea)
	//CriSx1()
	//ZWMSF20A()
	

Return
Static Function ZEICF34(cArquivo)
    Local cQry		 := ""
	//Local nTotal	 := 0
	Local cAliasTRB	 := GetNextAlias()
	Local cAba		 := "Planilha1"
	Local cTabela	 := "Relatório"
	Local nAtual := 0
    Local nTotal := 0




	If !ApOleClient( "MSExcel" )
		MsgAlert( "Microsoft Excel não instalado!!" ,/*uu*/)
		Return
	EndIf


	If Select( (cAliasTRB) ) > 0
		(cAliasTRB)->(DbCloseArea())
	EndIf
cQry +=" SELECT  W7_HAWB PROCESSO, W7_COD_I PRODUTO,W7.W7_NCM NCM,W7.W7_EX_NCM EX_NCM, B1_POSIPI B1_NCM,B1_EX_NCM, " + CRLF
cQry +=" 'UPDATE  ABDHDU_PROT."+ RetSQLName( 'SW7' ) + "  SET W7_NCM ='' '||TRIM(B1_POSIPI)||' '',W7_EX_NCM  ='' '||TRIM(B1_EX_NCM)||' '' where r_e_c_n_o_ =' || W7.R_E_C_N_O_ ||';' UPD_W7," + CRLF
cQry +=" 'UPDATE  ABDHDU_PROT."+ RetSQLName( 'SW8' ) + "  SET W8_TEC ='' '||TRIM(B1_POSIPI)||' '',W8_EX_NCM  ='' '||TRIM(B1_EX_NCM)||' '' where r_e_c_n_o_ =' || W8.R_E_C_N_O_ ||';' UPD_W8 "  + CRLF
cQry +=" FROM ABDHDU_PROT."+ RetSQLName( 'SW7' ) + "  W7 " 		+ CRLF
cQry +=" INNER JOIN ABDHDU_PROT."+ RetSQLName( 'SW8' ) +"  W8 " + CRLF
cQry +=" ON W8_COD_I = W7_COD_I "                                 + CRLF
cQry +=" AND W7_HAWB BETWEEN '" + DtoS(MV_PAR01) + "' AND '" + DtoS(MV_PAR02) + "'" +CRLF
cQry +=" AND W7_HAWB = W8_HAWB"                                   + CRLF
cQry +=" AND W7_EX_NCM = W8_EX_NCM"                               + CRLF
cQry +=" INNER JOIN ABDHDU_PROT."+ RetSQLName( 'SB1' ) +" B1 " + CRLF
cQry +=" ON W7_COD_I = B1_COD"           + CRLF
cQry +=" WHERE  W7.D_E_L_E_T_ = ' '"     + CRLF
cQry +=" AND B1.D_E_L_E_T_ = ' ' "       + CRLF
cQry +=" AND W8.D_E_L_E_T_ = ' ' "       + CRLF
cQry +=" AND B1.B1_POSIPI <>  W7.W7_NCM" + CRLF
cQry +=" AND B1.B1_POSIPI <>  W8.W8_TEC" + CRLF
cQry +=" AND W7_HAWB IN (SELECT W6_HAWB FROM   ABDHDU_PROT."+ RetSQLName( 'SW6' ) +" SW6  WHERE  D_E_L_E_T_ = ' ' AND W6_NF_ENT = ' ' AND W6_SE_NF = ' ' AND W6_DT_NF = ' ') "+ CRLF
cQry +=" AND W8_HAWB IN (SELECT W6_HAWB FROM   ABDHDU_PROT."+ RetSQLName( 'SW6' ) +" SW6  WHERE  D_E_L_E_T_ = ' ' AND W6_NF_ENT = ' ' AND W6_SE_NF = ' ' AND W6_DT_NF = ' ') " + CRLF
cQry +=" AND B1_COD IN (SELECT W7_COD_I FROM ABDHDU_PROT."+ RetSQLName( 'SW7' ) +" SW7 "                                                                                   + CRLF
cQry +=" WHERE  D_E_L_E_T_ = ' ' "                                                                                                                                         + CRLF
cQry +=" AND W7_HAWB IN (SELECT W6_HAWB FROM ABDHDU_PROT."+ RetSQLName( 'SW6' ) +" SW6 WHERE  D_E_L_E_T_ = ' ' AND W6_NF_ENT = ' ' AND W6_SE_NF = ' ' AND W6_DT_NF = ' '))"+ CRLF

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
		oFWMsExcel:AddColumn( cAba	,cTabela	,"PROCESSO"	,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba	,cTabela	,"PRODUTO"	    ,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba	,cTabela	,"NCM",2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba	,cTabela	,"EX_NCM"	,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba	,cTabela	,"B1_NCM"	,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba	,cTabela	,"B1_EX_NCM"	,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba	,cTabela	,"UPD_W7"	,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba	,cTabela	,"UPD_W8"	,2	,1	,.F.	) // Center - Texto
		
		
		DbSelectArea((cAliasTRB))
		(cAliasTRB)->(dbGoTop())
		Count To nTotal
    	ProcRegua(nTotal)
    	(QRY_DAD)->(DbGoTop())	
		While (cAliasTRB)->(!EoF())
			
			// Incrementa a mensagem na régua.
			IncProc("Exportando informações para Excel...")
			nAtual++
            oFWMSExcel:AddRow( cAba ,cTabela	,{ 	(cAliasTRB)->PROCESSO,;     //--Codigo
														(cAliasTRB)->PRODUTO,;       //--Tipo
														(cAliasTRB)->NCM,;  //--Descricao
														(cAliasTRB)->EX_NCM,;    	 //--001
														(cAliasTRB)->B1_NCM,;    	 //--011
														(cAliasTRB)->B1_EX_NCM,;	   	 //--040
														(cAliasTRB)->UPD_W7,;	   	 //--040
														(cAliasTRB)->UPD_W8})	   	 //--VN		
            
												     														 
				(cAliasTRB)->(DbSkip())
				//oSectDad:Cell("DESCRICAO"):SetValue(StoD((cAliasTRB)->DESCRICAO))
	
				//Imprimindo a linha atual
				//oSectDad:PrintLine()

				//(cTabela)->(DbSkip())
		EndDo
	
	EndIf
	FWAlertSuccess( "Finalizado a atualização "+ cValToChar(nAtual) + " de " + cValToChar(nTotal) + "..." )
Return
