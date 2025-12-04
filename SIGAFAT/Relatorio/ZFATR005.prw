#Include 'Protheus.ch'
#Include 'Topconn.ch'  
#Include "TOTVS.CH"

/*
=====================================================================================
Programa.:              ZFATR005
Autor....:              CAOA - Fagner Ferraz Barreto
Data.....:              12/03/20
Descricao / Objetivo:   Relatorio Faturamento Floor Plan
Doc. Origem:            
Solicitante:            Renato Mariano
Uso......:              
Obs......:
=====================================================================================
*/
User Function ZFATR005() // u_ZFATR005()
	//Local aPergs   		:= {}
    //Local lRet          := .F.
    Local cExtens       := "Arquivo XML | *.XML"
	Local cTitulo	    := "Escolha o caminho para salvar o arquivo!"
	Local cMainPath     := "\"
	Local cArquivo	    := ""
    /*
    Local cData         := DDATABASE - 60
    Local cDataAt       := DDATABASE
    Private bVldDt      := {|| lRet := Empty(MV_PAR05) .And. Empty(MV_PAR07),; 
                        IIF( !lRet,; 
                        ( MV_PAR01 :=  cData ,; 
                            MV_PAR02 :=  cDataAt  ),;
                        Nil ),;
                        lRet }
    
    Private bVldCli     := {|| lRet := Empty(MV_PAR05) .And. Empty(MV_PAR07),; 
                            IIF( !lRet,; 
                            ( MV_PAR03 :=  Space( TamSX3('A1_COD')[1] ) ),;
                            Nil ),;
                            lRet }

    Private bVldLoj     := {|| lRet := Empty(MV_PAR05) .And. Empty(MV_PAR07),; 
                            IIF( !lRet,; 
                            ( MV_PAR04 :=  Space( TamSX3('A1_LOJA')[1] ) ),;
                            Nil ),;
                            lRet }

    Private aRet        := {}

    aAdd(aPergs, {1 ,"Dt Emissão De (Faturamento) " ,cData                              ,""	        ,".T."	,""	    ,"Eval(bVldDt)"	    ,50	    ,.F.    })
    aAdd(aPergs, {1 ,"Dt Emissão Até (Faturamento)" ,cDataAt	                        ,""	        ,".T."	,""	    ,"Eval(bVldDt)"	    ,50	    ,.F.    })
    aAdd(aPergs, {1 ,"Cliente"                      ,Space( TamSX3('A1_COD')[1] )       ,""         ,""     ,"SA1"  ,"Eval(bVldCli)"    ,0      ,.F.    })
    aAdd(aPergs, {1 ,"Loja"                         ,Space( TamSX3('A1_LOJA')[1] )      ,""         ,""     ,""     ,"Eval(bVldLoj)"    ,0      ,.F.    })
    aAdd(aPergs, {1 ,"Num. NF"                      ,Space( TamSX3('VV0_NUMNFI')[1] )   ,""         ,""     ,"VV0"  ,""                 ,0      ,.F.    })
    aAdd(aPergs, {1 ,"Serie NF"                     ,Space( TamSX3('VV0_SERNFI')[1] )   ,""         ,""     ,""     ,VV0->VV0_SERNFI    ,0      ,.F.    })
    aAdd(aPergs, {1 ,"Nr. Chassi"                   ,Space( TamSX3('C6_CHASSI')[1] )    ,""	        ,".T."	,""	    ,".T."	            ,80	    ,.F.    })
    aAdd(aPergs, {1 ,"Nome Loja"                    ,Space( TamSX3('A1_NOME')[1] )      ,""	        ,".T."	,""	    ,".T."	            ,80	    ,.F.    })
    aAdd(aPergs, {1 ,"Raiz CNPJ"                    ,Space( TamSX3('A1_CGC')[1] )       ,""	        ,"" 	,""	    ,".T."	            ,80	    ,.F.    })
    
    If ParamBox( aPergs ,"Parâmetros Rel Fat Floor Plan" ,aRet )
    	cArquivo := cGetFile(cExtens,cTitulo,,cMainPath,.F.)
		If !Empty(cArquivo)
            Processa({|| zRel0005(cArquivo)}	,"Gerando Relatório Faturamento Floor Plan..."	)
        EndIf
    EndIf
    */
   
   Private cPerg := 'ZFATR00511'
	
   AjustaSX1(cPerg)

    IF !Pergunte(cPerg, .T.)
         Return
    Else
        cArquivo := cGetFile(cExtens,cTitulo,,cMainPath,.F.)
		If !Empty(cArquivo)
            Processa({|| zRel0005(cArquivo)}	,"Gerando Relatório Faturamento Floor Plan..."	)
        EndIf
    EndIf

Return()
/*
=====================================================================================
Programa.:              zRel0005
Autor....:              CAOA - Fagner Ferraz Barreto
Data.....:              12/03/2020
Descricao / Objetivo:   Gera Excel 
Doc. Origem:            
Uso......:              ZFATR005
Obs......:
=====================================================================================
*/
Static Function zRel0005(cArquivo)

	Local cQuery		:= ""
	Local cAliasTRB		:= GetNextAlias()
	Local cAba1			:= "Faturamento Floor Plan"
	Local cTabela1		:= "Relação Faturamento Floor Plan"
	Local oFWMsExcel
	Local oExcel
	Local nTotReg		:= 0
    Local aRet          := array(9)

    aRet[1] := MV_PAR01
    aRet[2] := MV_PAR02
    aRet[3] := MV_PAR03
    aRet[4] := MV_PAR04
    aRet[5] := MV_PAR05
    aRet[6] := MV_PAR06 
    aRet[7] := MV_PAR07
    aRet[8] := MV_PAR08
    aRet[9] := MV_PAR09
/*
	If !ApOleClient( "MSExcel" )
		MsgAlert( "Microsoft Excel não instalado!!" )
		Return
	EndIf
*/
	If Select( (cAliasTRB) ) > 0
		(cAliasTRB)->(DbCloseArea())
	EndIf

	cQuery := CRLF + " SELECT DISTINCT "
    cQuery += CRLF + "      VV1.VV1_CORVEI, "
    cQuery += CRLF + "      SUBSTR(VX5.VX5_DESCRI,1,10) AS VX5_DESCRI, "
    cQuery += CRLF + "      SUBSTR(VVC.VVC_DESCRI,1,20) AS COR, "
    cQuery += CRLF + "      SC6.C6_CHASSI, "
    cQuery += CRLF + "      VV1.VV1_NUMMOT, "
    cQuery += CRLF + "      VV1.VV1_MODVEI, "
    cQuery += CRLF + "      VV1.VV1_SEGMOD, "
    cQuery += CRLF + "      VV2.VV2_MODFAB, "
    cQuery += CRLF + "      SUBSTR(VV1.VV1_FABMOD,5,8) AS ANO_MOD, "
    cQuery += CRLF + "      SUBSTR(VV1.VV1_FABMOD,1,4) AS ANO_FAB, "
    cQuery += CRLF + "      SF2.F2_DOC, "
    cQuery += CRLF + "      SF2.F2_VALFAT, "
    cQuery += CRLF + "      SF2.F2_EMISSAO, "
    cQuery += CRLF + "      SA1.A1_NOME, "
    cQuery += CRLF + "      SA1.A1_CGC, "
    cQuery += CRLF + "      SA1.A1_XCNPJV, "
    cQuery += CRLF + "      SA1.A1_NREDUZ, "
    cQuery += CRLF + "      SA1.A1_END, "
    cQuery += CRLF + "      SE1.E1_BAIXA, "
    cQuery += CRLF + "      SF2.F2_CHVNFE, "
    cQuery += CRLF + "      CASE "
    cQuery += CRLF + "          WHEN NVL(VRK.VRK_CODMAR,SC6.C6_XCODMAR) = 'CHE' THEN 'CHERY' "
    cQuery += CRLF + "          WHEN NVL(VRK.VRK_CODMAR,SC6.C6_XCODMAR) = 'HYU' THEN 'HYUNDAI' "
    cQuery += CRLF + "          WHEN NVL(VRK.VRK_CODMAR,SC6.C6_XCODMAR) = 'SBR' THEN 'SUBARU' "
    cQuery += CRLF + "          WHEN NVL(VRK.VRK_CODMAR,SC6.C6_XCODMAR) = 'OUT' THEN 'OUTROS' "
    cQuery += CRLF + "          WHEN NVL(VRK.VRK_CODMAR,SC6.C6_XCODMAR) = '   ' THEN 'INDEFINIDO'"
    cQuery += CRLF + "          ELSE 'VERIFICAR'"
    cQuery += CRLF + "      END AS MARCA"
    
    cQuery += CRLF + " FROM " + RetSQLName('SE1') + " SE1 (NOLOCK) "
    
    cQuery += CRLF + " 	JOIN " + RetSQLName('SF2') + " SF2 (NOLOCK)   "
    cQuery += CRLF + "         ON  SF2.F2_FILIAL  = '" + FWxFilial('SF2') + "'  "
    cQuery += CRLF + "         AND SF2.F2_DOC     = SE1.E1_NUM  "
    cQuery += CRLF + "         AND SF2.F2_SERIE   = SE1.E1_PREFIXO  "
    cQuery += CRLF + "         AND SF2.F2_CLIENTE = SE1.E1_CLIENTE  "
    cQuery += CRLF + "         AND SF2.F2_LOJA    = SE1.E1_LOJA"
    cQuery += CRLF + "         AND SF2.F2_COND     IN " + FormatIn(SuperGetMV("CMV_VEI007", ,"005" ), "/")
    cQuery += CRLF + "         AND SF2.D_E_L_E_T_ <> '*' "
  
        If  !Empty( aRet[1] )
            cQuery += CRLF + "     AND SF2.F2_EMISSAO BETWEEN '" + DToS( aRet[1] ) + "' AND '" + DToS( aRet[2] ) + "' "
        EndIf 
   

    cQuery += CRLF + " 	JOIN " + RetSQLName('SD2') + " SD2 (NOLOCK)  "
    cQuery += CRLF + "         ON  SD2.D2_FILIAL  = '" + FWxFilial('SD2') + "' "
    cQuery += CRLF + "         AND SD2.D2_DOC     = SF2.F2_DOC  "
    cQuery += CRLF + "         AND SD2.D2_SERIE   = SF2.F2_SERIE  "
    cQuery += CRLF + "         AND SD2.D2_CLIENTE = SF2.F2_CLIENTE  "
    cQuery += CRLF + "         AND SD2.D2_LOJA    = SF2.F2_LOJA "
    cQuery += CRLF + "         AND SD2.D2_NUMSERI <>  ' ' "
    cQuery += CRLF + "         AND SD2.D_E_L_E_T_ <> '*' "
  
    If  !Empty( aRet[1] )
        cQuery += CRLF + "     AND SD2.D2_EMISSAO BETWEEN '" + DToS( aRet[1] ) + "' AND '" + DToS( aRet[2] ) + "' "
    EndIf 
    
    cQuery += CRLF + " 	JOIN " + RetSQLName('SA1') + " (NOLOCK) SA1  "
    cQuery += CRLF + "         ON  SA1.A1_FILIAL  = '" + FWxFilial('SA1') + "'  "
    cQuery += CRLF + "         AND SA1.A1_COD     = SE1.E1_CLIENTE "
    cQuery += CRLF + "         AND SA1.A1_LOJA    = SE1.E1_LOJA  "
    cQuery += CRLF + "   	   AND SA1.D_E_L_E_T_ <> '*'  "
   
    If !Empty(aRet[9])
        cQuery += CRLF + "     AND SUBSTR( SA1.A1_CGC ,1,8 ) = '"+aRet[9]+"'  "
    EndIf

    cQuery += CRLF + " 	JOIN " + RetSQLName('SC6') + " SC6  (NOLOCK)  "
    cQuery += CRLF + " 		   ON  SC6.C6_FILIAL   = '" + FWxFilial('SC6') + "' "
    cQuery += CRLF + "  	   AND SC6.C6_NUM      = SD2.D2_PEDIDO  "
    cQuery += CRLF + "  	   AND SC6.C6_ITEM     = SD2.D2_ITEMPV"
    cQuery += CRLF + " 		   AND SC6.C6_PRODUTO  = SD2.D2_COD"
    cQuery += CRLF + "  	   AND SC6.D_E_L_E_T_  <> '*' "
    
    If !Empty( aRet[7] )
        cQuery +=  CRLF + "     AND SC6.C6_CHASSI = '" + aRet[7] + "' " 
    EndIf
    
    cQuery += CRLF + " 	LEFT JOIN " + RetSQLName('VV0') + " VV0 (NOLOCK)  "
    cQuery += CRLF + "         ON  VV0.VV0_FILIAL = '" + FWxFilial('VV0') + "'  "
    cQuery += CRLF + "         AND VV0.VV0_CODCLI = SE1.E1_CLIENTE  "
    cQuery += CRLF + "         AND VV0.VV0_LOJA   = SE1.E1_LOJA  "
    cQuery += CRLF + "         AND VV0.VV0_SERNFI = SE1.E1_PREFIXO  "
    cQuery += CRLF + "         AND VV0.VV0_NUMNFI = SE1.E1_NUM  "
    cQuery += CRLF + " 		   AND VV0.D_E_L_E_T_ <> '*' "
    
    cQuery += CRLF + " 	LEFT JOIN " + RetSQLName('VV1') + " VV1 (NOLOCK)   "
    cQuery += CRLF + "  	   ON  VV1.VV1_FILIAL = '" + FWxFilial('VV1') + "'  "
    cQuery += CRLF + "         AND VV1.VV1_CHASSI = SD2.D2_NUMSERI  "
    cQuery += CRLF + "         AND VV1.D_E_L_E_T_ <> '*'  "
    
    cQuery += CRLF + " 	LEFT JOIN " + RetSQLName('VV2') + " VV2  (NOLOCK)   "
    cQuery += CRLF + "         ON  VV2.VV2_FILIAL  = '" + FWxFilial('VV2') + "'  "
    cQuery += CRLF + "         AND VV2.VV2_CODMAR  = VV1.VV1_CODMAR    "
    cQuery += CRLF + "         AND VV2.VV2_MODVEI  = VV1.VV1_MODVEI   "
    cQuery += CRLF + "         AND VV2.VV2_SEGMOD  = VV1.VV1_SEGMOD   "
    cQuery += CRLF + "         AND VV2.D_E_L_E_T_  <> '*' "
    
    cQuery += CRLF + " 	LEFT JOIN " + RetSQLName('VRK') + " VRK (NOLOCK)   "
    cQuery += CRLF + "         ON  VRK.VRK_FILIAL  = '" + FWxFilial('VRK') + "'  "
    cQuery += CRLF + "         AND VRK.VRK_NUMTRA  = VV0.VV0_NUMTRA"
    cQuery += CRLF + " 	       AND VRK.D_E_L_E_T_  <> '*' "
    
    cQuery += CRLF + " 	LEFT JOIN " + RetSQLName('VVC') + " VVC (NOLOCK)  "
    cQuery += CRLF + " 		   ON  VVC.VVC_FILIAL = '" + FWxFilial('VVC') + "' "
    cQuery += CRLF + " 		   AND VVC.VVC_CODMAR = VV1.VV1_CODMAR "
    cQuery += CRLF + " 		   AND VVC.VVC_CORVEI = VV1.VV1_CORVEI "
    cQuery += CRLF + " 		   AND VVC.D_E_L_E_T_ <> '*' 		"
    
    cQuery += CRLF + " 	LEFT JOIN  " + RetSQLName('VRJ') + " VRJ (NOLOCK)  "
    cQuery += CRLF + "    	   ON  VRJ.VRJ_FILIAL  = '" + FWxFilial('VRJ') + "' "
    cQuery += CRLF + "     	   AND (VRJ.VRJ_PEDIDO = VRK.VRK_PEDIDO OR VRJ.VRJ_PEDCOM = SC6.C6_PEDCLI)"
    cQuery += CRLF + "         AND VRJ.VRJ_STATUS  IN " + FormatIn(SuperGetMV("CMV_VEI006", ,"F" ), "/")
    cQuery += CRLF + "         AND VRJ.D_E_L_E_T_  <> '*' "
    
    cQuery += CRLF + " 	LEFT JOIN " + RetSQLName('VX5') + " VX5 (NOLOCK)  "
    cQuery += CRLF + " 		   ON VX5.VX5_FILIAL  = '" + FWxFilial('VX5') + "' "
    cQuery += CRLF + " 		   AND VX5.VX5_CHAVE  = '076' "
    cQuery += CRLF + " 		   AND VX5.VX5_CODIGO = VV1.VV1_COMVEI "
    cQuery += CRLF + " 		   AND VX5.D_E_L_E_T_ <> '*' "
    
    cQuery += CRLF + " WHERE SE1.E1_FILIAL = '" + FWxFilial('SE1') + "' "
    cQuery += CRLF + "     AND SE1.E1_NATUREZ IN " + FormatIn(SuperGetMV( "CMV_VEI005", ,"1101" ), "/" )
    
    If !Empty(aRet[3])
        cQuery += CRLF + "     AND SE1.E1_CLIENTE = '" + aRet[3] + "' "
        cQuery += CRLF + "     AND SE1.E1_LOJA    = '" + aRet[4] + "' "
    EndIf  
       
    If !Empty( aRet[5] )
        cQuery += CRLF + "     AND SE1.E1_NUM    = '" + aRet[5] + "' "
        cQuery += CRLF + "     AND SE1.E1PREFIXO = '" + aRet[6] + "' "
    EndIf
    
    If !Empty( aRet[1] )
        cQuery += CRLF + "     AND SE1.E1_EMISSAO BETWEEN '" + DToS( aRet[1] ) + "' AND '" + DToS( aRet[2] ) + "' "
    EndIf 
    
    cQuery += "   AND SE1.D_E_L_E_T_ <> '*' "
    
    If !Empty( aRet[8] )
    	cQuery += "   AND SE1.E1_NOMCLI LIKE '%" + aRet[8] + "%' "
    EndIf
    /*
    cQuery += CRLF + " GROUP BY "
    cQuery += CRLF + "      VV1.VV1_CORVEI, "
    cQuery += CRLF + "      VX5.VX5_DESCRI, "
    cQuery += CRLF + "      VVC.VVC_DESCRI, "
    cQuery += CRLF + "      SC6.C6_CHASSI, "
    cQuery += CRLF + "      VV1.VV1_NUMMOT, "
    cQuery += CRLF + "      VV1.VV1_MODVEI, "
    cQuery += CRLF + "      VV1.VV1_SEGMOD, "
    cQuery += CRLF + "      VV2.VV2_MODFAB, "
    cQuery += CRLF + "      VV1.VV1_FABMOD, "
    cQuery += CRLF + "      SF2.F2_DOC, "
    cQuery += CRLF + "      SF2.F2_VALFAT, "
    cQuery += CRLF + "      SF2.F2_EMISSAO, "
    cQuery += CRLF + "      SA1.A1_NOME, "
    cQuery += CRLF + "      SA1.A1_XCNPJV, "
    cQuery += CRLF + "      SA1.A1_NREDUZ, "
    cQuery += CRLF + "      SA1.A1_CGC, "
    cQuery += CRLF + "      SA1.A1_END, "
    cQuery += CRLF + "      SE1.E1_BAIXA, "
    cQuery += CRLF + "      SF2.F2_CHVNFE, "
    cQuery += CRLF + "      VRK.VRK_CODMAR,"
    cQuery += CRLF + "      SC6.C6_XCODMAR"
    */
    cQuery += CRLF + "  ORDER BY F2_EMISSAO, F2_DOC, A1_CGC "
    
	cQuery := ChangeQuery(cQuery)

	// Executa a consulta.
	DbUseArea( .T., "TOPCONN", TcGenQry(,,cQuery), cAliasTRB, .T., .T. )

	DbSelectArea((cAliasTRB))
	nTotReg := Contar(cAliasTRB,"!Eof()")
	(cAliasTRB)->(dbGoTop())
	If (cAliasTRB)->(!Eof())

		// Criando o objeto que irá gerar o conteúdo do Excel.
		oFWMsExcel := FWMSExcelEx():New()

		// Aba 01
		oFWMsExcel:AddworkSheet(cAba1) // Não utilizar número junto com sinal de menos. Ex.: 1-.

		// Criando a Tabela.
		oFWMsExcel:AddTable( cAba1	,cTabela1	)

		// Criando Colunas.
		oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Nome_montadora"               ,1	,1	,.F.	) // Left - Texto
		oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Cnpj_montadora"               ,1	,1	,.F.	) // Left - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Marca"			            ,1	,1	,.F.	) // Left - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Combustivel"  	            ,1	,1	,.F.	) // Left - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Código do Modelo"             ,1	,1	,.F.	) // Left - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Segmento"                     ,1	,1	,.F.	) // Left - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Cor Veiculo"		            ,1	,1	,.F.	) // Left - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Descrição Cor"                ,1	,1	,.F.	) // Left - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Chassi"                       ,1	,1	,.F.	) // Left - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Motor"                        ,1	,1	,.F.	) // Left - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Renavam"                      ,1	,1	,.F.	) // Left - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Ano_modelo"                   ,1	,1	,.F.	) // Left - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Ano_fabricação"               ,1	,1	,.F.	) // Left - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Nota Fiscal"                  ,1	,1	,.F.	) // Left - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Valor"                        ,3	,2	,.F.	) // Right - Number
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Emissão"                      ,2	,4	,.F.	) // Center - Data
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Nome Concessionaria"          ,1	,1	,.F.	) // Left - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Cnpj"                         ,1	,1	,.F.	) // Left - Texto
        //oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Cnpj Rede Nomeada"            ,1	,1	,.F.	) // Left - Texto
        //oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Nome Reduzido"                ,1	,1	,.F.	) // Left - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Endereço"                     ,1	,1	,.F.	) // Left - Texto
		oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Dt Baixa Financeira"          ,2	,4	,.F.	) // Center - Data
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Chave NFe"                    ,1	,1	,.F.	) // Left - Texto
		
		// Conta quantos registros existem, e seta no tamanho da régua.
		ProcRegua( nTotReg )

		DbSelectArea((cAliasTRB))
		(cAliasTRB)->(dbGoTop())
		While (cAliasTRB)->(!EoF())

			// Incrementa a mensagem na régua.
			IncProc("Exportando informações para Excel...")

			oFWMSExcel:AddRow( cAba1	,cTabela1	,{ 	AllTrim( SM0->M0_FILIAL ),;    //--Nome_montadora
														Transform( AllTrim( SM0->M0_CGC ), "@R 99.999.999/9999-99" ),;    //--Cnpj_montadora
                                                        (cAliasTRB)->MARCA,;         //--Marca	
                                                        (cAliasTRB)->VX5_DESCRI,;    //--Combustivel
                                                        (cAliasTRB)->VV1_MODVEI,;    //--Código do Modelo
                                                        (cAliasTRB)->VV1_SEGMOD,;    //--Segmento
                                                        (cAliasTRB)->VV1_CORVEI,;    //--Cor Veiculo    	
                                                        (cAliasTRB)->COR,;           //--Descrição Cor
                                                        (cAliasTRB)->C6_CHASSI,;     //--Chassi       
                                                        (cAliasTRB)->VV1_NUMMOT,;    //--Motor
                                                        (cAliasTRB)->VV2_MODFAB,;    //--Renavam             
                                                        (cAliasTRB)->ANO_MOD,;       //--Ano_modelo               
                                                        (cAliasTRB)->ANO_FAB,;       //--Ano_fabricação
                                                        (cAliasTRB)->F2_DOC,;        //--Nota Fiscal
                                                        (cAliasTRB)->F2_VALFAT,;     //--Valor
                                                        IIF( Empty( SToD( (cAliasTRB)->F2_EMISSAO ) ), "", SToD( (cAliasTRB)->F2_EMISSAO ) ),;    //--Emissão
                                                        (cAliasTRB)->A1_NOME,;       //--Nome Concessionaria
                                                        (cAliasTRB)->A1_CGC,;       //--Cnpj                                                       
                                                        (cAliasTRB)->A1_END,;        //--Endereço
														IIF( Empty( SToD( (cAliasTRB)->E1_BAIXA ) ), "", SToD( (cAliasTRB)->E1_BAIXA ) ),;    //--Dt Baixa Financeira
                                                        (cAliasTRB)->F2_CHVNFE })    //--Chave NFe
			(cAliasTRB)->(DbSkip())
		EndDo

                                                       /* (cAliasTRB)->A1_NREDUZ,;     //--A1_NREDUZ
                                                        (cAliasTRB)->A1_XCNPJV,;    //--A1_XCNPJV
                                                        */

		// Ativando o arquivo e gerando o xml.
		oFWMsExcel:Activate()
		oFWMsExcel:GetXMLFile(cArquivo)

		oFWMsExcel:DeActivate()
		FreeObj(oFWMsExcel)

		// Abrindo o excel e abrindo o arquivo xml.
		oExcel := MsExcel():New()           // Abre uma nova conexão com Excel.
		oExcel:WorkBooks:Open(cArquivo)     // Abre uma planilha.
		oExcel:SetVisible(.T.)              // Visualiza a planilha.
		oExcel:Destroy()                    // Encerra o processo do gerenciador de tarefas.

	Else
		ApMsgAlert( "Não foi encontrado nenhuma nota fiscal com os parâmetros informados!!" )
	EndIf

	(cAliasTRB)->(DbCloseArea())

Return()
/*/{Protheus.doc} zPutSX1
Cria Perguntas na SX1
@author Luiz Ferreira -> 7Consulting
@since 03/03/2025
@version 1.0
@return ${return}, ${return_description}
@type function
/*/
Static Function zPutSX1(cGrupo, cOrdem, cTexto, cMVPar, cVariavel, cTipoCamp, nTamanho, nDecimal, cTipoPar, cValid, cF3, cPicture, cDef01, cDef02, cDef03, cDef04, cDef05, cHelp)
    Local aArea       := GetArea()
    Local cChaveHelp  := ""
    Local nPreSel     := 0
    Default cGrupo    := Space(10)
    Default cOrdem    := Space(02)
    Default cTexto    := Space(30)
    Default cMVPar    := Space(15)
    Default cVariavel := Space(6)
    Default cTipoCamp := Space(1)
    Default nTamanho  := 0
    Default nDecimal  := 0
    Default cTipoPar  := "G"
    Default cValid    := Space(60)
    Default cF3       := Space(6)
    Default cPicture  := Space(40)
    Default cDef01    := Space(15)
    Default cDef02    := Space(15)
    Default cDef03    := Space(15)
    Default cDef04    := Space(15)
    Default cDef05    := Space(15)
    Default cHelp     := ""
     
    //Se tiver Grupo, Ordem, Texto, Parâmetro, Variável, Tipo e Tamanho, continua para a criação do parâmetro
    If !Empty(cGrupo) .And. !Empty(cOrdem) .And. !Empty(cTexto) .And. !Empty(cMVPar) .And. !Empty(cVariavel) .And. !Empty(cTipoCamp) .And. nTamanho != 0
         
        //Definição de variáveis
        cGrupo     := PadR(cGrupo, Len(SX1->X1_GRUPO), " ")           //Adiciona espaços a direita para utilização no DbSeek
        cChaveHelp := "P." + AllTrim(cGrupo) + AllTrim(cOrdem) + "."  //Define o nome da pergunta
        cMVPar     := Upper(cMVPar)                                   //Deixa o MV_PAR tudo em maiúsculo
        nPreSel    := Iif(cTipoPar == "C", 1, 0)                      //Se for Combo, o pré-selecionado será o Primeiro
        cDef01     := Iif(cTipoPar == "F", "56", cDef01)              //Se for File, muda a definição para ser tanto Servidor quanto Local
        nTamanho   := Iif(nTamanho > 60, 60, nTamanho)                //Se o tamanho for maior que 60, volta para 60 - Limitação do Protheus
        nDecimal   := Iif(nDecimal > 9,  9,  nDecimal)                //Se o decimal for maior que 9, volta para 9
        nDecimal   := Iif(cTipoPar == "N", nDecimal, 0)               //Se não for parâmetro do tipo numérico, será 0 o Decimal
        cTipoCamp  := Upper(cTipoCamp)                                //Deixa o tipo do Campo em maiúsculo
        cTipoCamp  := Iif(! cTipoCamp $ 'C;D;N;', 'C', cTipoCamp)     //Se o tipo do Campo não estiver entre Caracter / Data / Numérico, será Caracter
        cTipoPar   := Upper(cTipoPar)                                 //Deixa o tipo do Parâmetro em maiúsculo
        cTipoPar   := Iif(Empty(cTipoPar), 'G', cTipoPar)             //Se o tipo do Parâmetro estiver em branco, será um Get
        nTamanho   := Iif(cTipoPar == "C", 1, nTamanho)               //Se for Combo, o tamanho será 1
     
        DbSelectArea('SX1')
        SX1->(DbSetOrder(1)) // Grupo + Ordem
     
        //Se não conseguir posicionar, a pergunta será criada
        If ! SX1->(DbSeek(cGrupo + cOrdem))
            RecLock('SX1', .T.)
                X1_GRUPO   := cGrupo
                X1_ORDEM   := cOrdem
                X1_PERGUNT := cTexto
                X1_PERSPA  := cTexto
                X1_PERENG  := cTexto
                X1_VAR01   := cMVPar
                X1_VARIAVL := cVariavel
                X1_TIPO    := cTipoCamp
                X1_TAMANHO := nTamanho
                X1_DECIMAL := nDecimal
                X1_GSC     := cTipoPar
                X1_VALID   := cValid
                X1_F3      := cF3
                X1_PICTURE := cPicture
                X1_DEF01   := cDef01
                X1_DEFSPA1 := cDef01
                X1_DEFENG1 := cDef01
                X1_DEF02   := cDef02
                X1_DEFSPA2 := cDef02
                X1_DEFENG2 := cDef02
                X1_DEF03   := cDef03
                X1_DEFSPA3 := cDef03
                X1_DEFENG3 := cDef03
                X1_DEF04   := cDef04
                X1_DEFSPA4 := cDef04
                X1_DEFENG4 := cDef04
                X1_DEF05   := cDef05
                X1_DEFSPA5 := cDef05
                X1_DEFENG5 := cDef05
                X1_PRESEL  := nPreSel
                 
                //Se tiver Help da Pergunta
                If !Empty(cHelp)
                    X1_HELP    := ""
                     
                    fPutHelp(cChaveHelp, cHelp)
                EndIf
            SX1->(MsUnlock())
        EndIf
    EndIf
     
    RestArea(aArea)
Return
/*/{Protheus.doc} fPutHelp
Cria help de perguntas
@author Luiz Ferreira -> 7Consulting
@since 03/03/2025
@version 1.0
@return ${return}, ${return_description}
@type function
/*/
Static Function fPutHelp(cKey, cHelp, lUpdate)
    Local cFilePor  := "SIGAHLP.HLP"
    Local cFileEng  := "SIGAHLE.HLE"
    Local cFileSpa  := "SIGAHLS.HLS"
    Local nRet      := 0
    Default cKey    := ""
    Default cHelp   := ""
    Default lUpdate := .F.
     
    //Se a Chave ou o Help estiverem em branco
    If Empty(cKey) .Or. Empty(cHelp)
        Return
    EndIf
     
    //**************************** Português
    nRet := SPF_SEEK(cFilePor, cKey, 1)
     
    //Se não encontrar, será inclusão
    If nRet < 0
        SPF_INSERT(cFilePor, cKey, , , cHelp)
     
    //Senão, será atualização
    Else
        If lUpdate
            SPF_UPDATE(cFilePor, nRet, cKey, , , cHelp)
        EndIf
    EndIf
          
     
    //**************************** Inglês
    nRet := SPF_SEEK(cFileEng, cKey, 1)
     
    //Se não encontrar, será inclusão
    If nRet < 0
        SPF_INSERT(cFileEng, cKey, , , cHelp)
     
    //Senão, será atualização
    Else
        If lUpdate
            SPF_UPDATE(cFileEng, nRet, cKey, , , cHelp)
        EndIf
    EndIf
         
     
    //**************************** Espanhol
    nRet := SPF_SEEK(cFileSpa, cKey, 1)
     
    //Se não encontrar, será inclusão
    If nRet < 0
        SPF_INSERT(cFileSpa, cKey, , , cHelp)
     
    //Senão, será atualização
    Else
        If lUpdate
            SPF_UPDATE(cFileSpa, nRet, cKey, , , cHelp)
        EndIf
    EndIf
Return
/*/{Protheus.doc} AjustaSX1
Cria AjustaSX1
@author Luiz Ferreira -> 7Consulting
@since 03/03/2025
@version 1.0
@return ${return}, ${return_description}
@type function
/*/
Static Function AjustaSX1(cPerg)

 	Local aHelpPor := {} 

 	AADD(aHelpPor,"Informe: ")

    zPutSX1(cPerg, "01", "Dt Emissão De (Faturamento) : "   , "MV_PAR01", "MV_CH1", "D", 8,0,"G", "", "", "", "", "", "", "", "", "")
    zPutSX1(cPerg, "02", "Dt Emissão Até (Faturamento): "	, "MV_PAR02", "MV_CH2", "D", 8,0,"G", "", "", "", "", "", "", "", "", "")
    zPutSX1(cPerg, "03", "Cliente:"	                		, "MV_PAR03", "MV_CH3", "C", 6,0,"G", "", "SA1", "", "", "", "", "", "", "")
    zPutSX1(cPerg, "04", "Loja:"		                    , "MV_PAR04", "MV_CH4", "C", 4,0,"G", "", "", "", "", "", "", "", "", "")
  	zPutSX1(cPerg, "05", "Num. NF:"	                        , "MV_PAR05", "MV_CH5", "C", 9,0,"G", "", "VV0", "", "", "", "", "", "", "")
    zPutSX1(cPerg, "06", "Serie NF:"	                    , "MV_PAR06", "MV_CH6", "C", 3,0,"G", "", "", "", "", "", "", "", "", "")
    zPutSX1(cPerg, "07", "Nr. Chassi:"	                    , "MV_PAR07", "MV_CH7", "C", 20,0,"G", "", "", "", "", "", "", "", "", "")
    zPutSX1(cPerg, "08", "Nome Loja:"	                    , "MV_PAR08", "MV_CH8", "C", 20,0,"G", "", "", "", "", "", "", "", "", "")
    zPutSX1(cPerg, "09", "Raiz CNPJ:"	                    , "MV_PAR09", "MV_CH9", "C", 14,0,"G", "", "SA1CGC", "", "", "", "", "", "", "")

Return()
