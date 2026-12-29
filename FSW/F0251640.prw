#Include 'TOTVS.ch'


/*/{Protheus.doc} F0251640()
GAP 516 - Relatorio de Rastreabilidade dos Titulos Reembolso
@type function
@version  
@author     Plinio Ribeiro
@since      26/01/2026
@history    27/02/2026, Plinio Ribeiro, Relacionamento das Tabelas SE2 x SE5
/*/
User Function F0251640()

    Local aParm 	:= {}
    Local aPerg 	:= {}
    Local aList     := {"Sim","Não"}

    Local oReport   := Nil

	Private aSelFil	:= {}

    aAdd(aParm, Space(GetSX3Cache("A1_COD" ,"X3_TAMANHO")))
    aAdd(aParm, Space(GetSX3Cache("A1_LOJA","X3_TAMANHO")))
    aAdd(aParm, Space(GetSX3Cache("A1_COD" ,"X3_TAMANHO")))
    aAdd(aParm, Space(GetSX3Cache("A1_LOJA","X3_TAMANHO")))
    aAdd(aParm, CTOD("//"))
    aAdd(aParm, CTOD("//"))

    aAdd(aPerg,{2,"Seleciona Filiais"   , 2 , aList ,35 ,""                 ,.F.})  //MV_PAR01
    aAdd(aPerg,{1,"Fornecedor De"       , aParm[01] ,"" ,"" ,"SA2"  ,"" , 0 ,.F.})  //MV_PAR02
    aAdd(aPerg,{1,"Loja De"             , aParm[02] ,"" ,"" ,""     ,"" , 0 ,.F.})  //MV_PAR03
    aAdd(aPerg,{1,"Fornecedor Até"      , aParm[03] ,"" ,"" ,"SA2"  ,"" , 0 ,.F.})  //MV_PAR04
    aAdd(aPerg,{1,"Loja Até"            , aParm[04] ,"" ,"" ,""     ,"" , 0 ,.F.})  //MV_PAR05
    aAdd(aPerg,{1,"Emissão De"          , aParm[05] ,"" ,"" ,""     ,"" ,50 ,.F.})  //MV_PAR06
    aAdd(aPerg,{1,"Emissão Até"         , aParm[06] ,"" ,"" ,""     ,"" ,50 ,.F.})  //MV_PAR07

    If ParamBox(aPerg,"Parametros",@aParm,,,,,,,.F.,.F.)
        
        MV_PAR01:= IIf(ValType(MV_PAR01)<>"N",aScan(aList,MV_PAR01),MV_PAR01)
        aSelFil := IIf(MV_PAR01==1,FwListBranches(.T.,.F.,.T.,{"SM0_CODFIL","SM0_NOMRED"}),{})

   		oReport:=ReportDef()
		oReport:PrintDialog()

    EndIf

Return


/*/{Protheus.doc} ReportDef
@type function
@version P12.1.27 
@author Plinio Filho
@since 26/01/2026
@param cPerg, character, param_description
@return return_type, return_description
/*/
Static Function ReportDef()

	Local oReport   As Object
	Local oSection0 As Object
	Local oSection1 As Object
	Local oSection2 As Object

	oReport := TReport():New("REL0251640","Rastreabilidade de Reembolso",,{|oReport|PrintReport(oReport)},"Impressão do Relatório Rastreabilidade de Reembolso",.F.)

	oReport:SetEdit(.F.)          	// F=Bloqueia personalizar
	oReport:NoUserFilter()          // Nao permite criar Filtro de usuario
	oReport:DisableOrientation()    // Nao permite alterar a orientacao da pagina
	oReport:nFontBody        := 6   // Define o tamanho da fonte.
	oReport:nLineHeight      := 30  // Define a altura da linha.
	oReport:oPage:nPaperSize := 9   // 9 = A4
	oReport:SetPortrait()           // SetLandScape()

	oSection0 := TRSection():New(oReport,"Parametros")
	If MV_PAR01 == 2 .And. Empty(MV_PAR02) .And. Empty(MV_PAR04) .And. Empty(MV_PAR06) .And. Empty(MV_PAR07)
		oSection0:Hide()
	EndIf

	TRCell():New(oSection0,"COL1","","Pergunta","",20,.F.,/*bc*/,"LEFT",.T.,"LEFT",,,.T.,,,.F.)    
	TRCell():New(oSection0,"COL2","","Resposta","",70,.F.,/*bc*/,"LEFT",.T.,"LEFT",,,.T.,,,.F.)    

	oSection1:=TRSection():New(oReport,"Rastreabilidade Reembolso")
	oSection1:SetHeaderSection(.T.) 
	oSection1:SetHeaderPage(.F.) 
	oSection1:SetLineBreak(.F.)

    TRCell():New(oSection1,"E2_FILORIG","","Fil.Orig."      ,"",12,.F.,/*bc*/,"LEFT",.T.,"LEFT",,,.T.,,,.F.)
    TRCell():New(oSection1,"E2_PREFIXO","","Pref."          ,"",06,.F.,/*bc*/,"LEFT",.T.,"LEFT",,,.T.,,,.F.)
    TRCell():New(oSection1,"E2_NUM"    ,"","Nro.Tit."       ,"",10,.F.,/*bc*/,"LEFT",.T.,"LEFT",,,.T.,,,.F.)
    TRCell():New(oSection1,"E2_PARCELA","","Parc."          ,"",06,.F.,/*bc*/,"LEFT",.T.,"LEFT",,,.T.,,,.F.)
    TRCell():New(oSection1,"E2_NATUREZ","","Natureza"       ,"",10,.F.,/*bc*/,"LEFT",.T.,"LEFT",,,.T.,,,.F.)
    TRCell():New(oSection1,"E2_FORNECE","","Codigo"         ,"",07,.F.,/*bc*/,"LEFT",.T.,"LEFT",,,.T.,,,.F.)
    TRCell():New(oSection1,"E2_LOJA"   ,"","Loja"           ,"",05,.F.,/*bc*/,"LEFT",.T.,"LEFT",,,.T.,,,.F.)
    TRCell():New(oSection1,"A2_NOME"   ,"","Razao Social"   ,"",40,.F.,/*bc*/,"LEFT",.T.,"LEFT",,,.T.,,,.F.)
    TRCell():New(oSection1,"E2_EMISSAO","","Dt.Emissao"     ,"",12,.F.,/*bc*/,"CENTER",.T.,"CENTER",,,.T.,,,.F.)
    TRCell():New(oSection1,"E2_VENCREA","","Dt.Vencto"      ,"",12,.F.,/*bc*/,"CENTER",.T.,"CENTER",,,.T.,,,.F.)
    TRCell():New(oSection1,"E2_BAIXA"  ,"","Dt.Baixa"       ,"",12,.F.,/*bc*/,"CENTER",.T.,"CENTER",,,.T.,,,.F.)
    TRCell():New(oSection1,"E2_VALOR"  ,"","Vlr.Titulo"     ,"@E 9,999,999,999,999.99",20,.F.,/*bc*/,"RIGHT",.T.,"RIGHT",,,.T.,,,.F.)
    TRCell():New(oSection1,"E2_SALDO"  ,"","Saldo"          ,"@E 9,999,999,999,999.99",20,.F.,/*bc*/,"RIGHT",.T.,"RIGHT",,,.T.,,,.F.)

	oSection2:=TRSection():New(oSection1,"Rastreabilidade Reembolso")
	oSection2:SetHeaderSection(.F.)
	oSection2:SetHeaderPage(.F.) 
	oSection2:SetLineBreak(.F.)
    oSection2:SetLinesBefore(0)

    TRCell():New(oSection2,"E5_FILORIG","","Fil.Orig."      ,"",12,.F.,/*bc*/,"LEFT",.T.,"LEFT",,,.T.,,,.F.)
    TRCell():New(oSection2,"E5_PREFIXO","","Pref."          ,"",06,.F.,/*bc*/,"LEFT",.T.,"LEFT",,,.T.,,,.F.)
    TRCell():New(oSection2,"E5_NUMERO" ,"","Nro.Tit."       ,"",10,.F.,/*bc*/,"LEFT",.T.,"LEFT",,,.T.,,,.F.)
    TRCell():New(oSection2,"E5_PARCELA","","Parc."          ,"",06,.F.,/*bc*/,"LEFT",.T.,"LEFT",,,.T.,,,.F.)
    TRCell():New(oSection2,"E5_NATUREZ","","Natureza"       ,"",10,.F.,/*bc*/,"LEFT",.T.,"LEFT",,,.T.,,,.F.)
    TRCell():New(oSection2,"E5_CLIFOR" ,"","Codigo"         ,"",07,.F.,/*bc*/,"LEFT",.T.,"LEFT",,,.T.,,,.F.)
    TRCell():New(oSection2,"E5_LOJA"   ,"","Loja"           ,"",05,.F.,/*bc*/,"LEFT",.T.,"LEFT",,,.T.,,,.F.)
    TRCell():New(oSection2,"A1_NOME"   ,"","Razao Social"   ,"",40,.F.,/*bc*/,"LEFT",.T.,"LEFT",,,.T.,,,.F.)
    TRCell():New(oSection2,"E1_EMISSAO","","Dt.Emissao"     ,"",12,.F.,/*bc*/,"CENTER",.T.,"CENTER",,,.T.,,,.F.)
    TRCell():New(oSection2,"E1_VENCREA","","Dt.Vencto"      ,"",12,.F.,/*bc*/,"CENTER",.T.,"CENTER",,,.T.,,,.F.)
    TRCell():New(oSection2,"E5_DATA"   ,"","Dt.Baixa"       ,"",12,.F.,/*bc*/,"CENTER",.T.,"CENTER",,,.T.,,,.F.)
    TRCell():New(oSection2,"E5_VALOR"  ,"","Vlr.Baixa"      ,"@E 9,999,999,999,999.99",20,.F.,/*bc*/,"RIGHT",.T.,"RIGHT",,,.T.,,,.F.)
    TRCell():New(oSection2,"E1_SALDO"  ,"","Saldo"          ,"@E 9,999,999,999,999.99",20,.F.,/*bc*/,"RIGHT",.T.,"RIGHT",,,.T.,,,.F.)

    TRFunction():New(oSection1:Cell("E2_VALOR"),"","SUM",/*oBreak*/,"Valor Reembolso","@E 9,999,999,999,999.99",/*uFormula*/,.F.,.T.,.F.,oSection1)
    TRFunction():New(oSection1:Cell("E2_SALDO"),"","SUM",/*oBreak*/,"Saldo Reembolso","@E 9,999,999,999,999.99",/*uFormula*/,.F.,.T.,.F.,oSection1)
//  TRFunction():New(oSection2:Cell("E5_VALOR"),"","SUM",/*oBreak*/,"Baixa Tit. Rec.","@E 9,999,999,999,999.99",/*uFormula*/,.F.,.T.,.F.,oSection1)

Return(oReport)


/*/{Protheus.doc} PrintReport
@type function
@version P12.1.27 
@author Plinio Filho
@since 26/01/2026
@param oReport, object, param_description
@return return_type, return_description
/*/
Static Function PrintReport(oReport)

	Local oSection0 := oReport:Section(1) 
	Local oSection1 := oReport:Section(2)
	Local oSection2 := oReport:Section(2):Section(1)

    Local aAreas    As Array
	Local cAlias    As Character
	Local cQuery    As Character
    Local cChave    As Character
	Local nI		As Numeric

    aAreas  := {SA1->(FwGetArea()),SE1->(FwGetArea()),SE5->(FwGetArea()),FwGetArea()}
    
    //Executa a Query da Tabela Temporária
    cQuery  := "SELECT SE2.E2_XREEMB, SE2.E2_FILORIG, SE2.E2_PREFIXO, SE2.E2_NUM, SE2.E2_PARCELA, "
    cQuery  += "SE2.E2_TIPO, SE2.E2_NATUREZ, SE2.E2_FORNECE, SE2.E2_LOJA, SA2.A2_NOME,"
    cQuery  += "SE2.E2_EMISSAO, SE2.E2_VENCREA, SE2.E2_VALOR, SE2.E2_BAIXA, SE2.E2_SALDO"
    cQuery  += "FROM " + RetSqlName("SE2") + " SE2 "
    cQuery  += "INNER JOIN " + RetSqlName("SA2") + " SA2 "
    cQuery  += "ON SA2.D_E_L_E_T_ = ' ' AND SA2.A2_FILIAL = '" + xFilial("SA2") + "' "
    cQuery  += "AND SA2.A2_COD = SE2.E2_FORNECE AND SA2.A2_LOJA = SE2.E2_LOJA "
    cQuery  += "WHERE SE2.D_E_L_E_T_ = ' ' AND SE2.E2_FILIAL = '" + xFilial("SE2") + "' "
    cQuery  += "AND SE2.E2_XIDREE = '1' AND SE2.E2_XREEMB <> ' '" 
    //Filtros selecionados pelo usuario
   	If MV_PAR01 == 1
        If Empty(aSelFil)
            aSelFil := {{cFilAnt,FWFilialName()}}
        EndIf
		cQuery += " AND SE2.E2_FILORIG IN (" 
		For nI := 1 To Len(aSelFil)
			cQuery += "'" + aSelFil[nI][1] + "',"
		Next 
		cQuery := Left(cQuery,Len(cQuery)-1) + ")" 
    EndIf
    If !Empty(MV_PAR02) .Or. !Empty(MV_PAR04)
        cQuery  += " AND SE2.E2_FORNECE BETWEEN '"  + MV_PAR02 + "' AND '" + MV_PAR04 + "'"
        If !Empty(MV_PAR03) .Or. !Empty(MV_PAR05)
            cQuery  += " AND SE2.E2_LOJA BETWEEN '" + MV_PAR03 + "' AND '" + MV_PAR05 + "'"
        EndIf
    EndIf 
    If !Empty(MV_PAR06) .Or. !Empty(MV_PAR07)
        cQuery  += " AND SE2.E2_EMISSAO BETWEEN '"  + DTOS(MV_PAR06) + "' AND '" + DTOS(MV_PAR07) + "'"
    EndIf
    cQuery  += " ORDER BY SE2.E2_FILORIG, SE2.E2_EMISSAO, SE2.E2_PREFIXO, SE2.E2_NUM, SE2.E2_PARCELA"

    cAlias  := MPSysOpenQuery(ChangeQuery(cQuery))

   	TCSetField(cAlias,"E2_EMISSAO"  ,"D",8,0)
   	TCSetField(cAlias,"E2_VENCREA"  ,"D",8,0)
   	TCSetField(cAlias,"E2_BAIXA"    ,"D",8,0)
		
	(cAlias)->(DbGoTop())	

	If (cAlias)->(Eof()) .Or. (cAlias)->(Bof()) 
		Help(,,"ATENÇÃO",,"Nenhum registro foi encontrado.",1,0,,,,,,{"Preencha os filtros com informações válidas."})	
        aEval(aAreas, {|x| FwRestArea(x)})
		(cAlias)->(DbCloseArea())
		Return(.F.)
	EndIf

	//Título do Relatório
	oReport:SetTitle("Rastreabilidade Reembolso - Titulos a Pagar")

	//Imprime os parametros se foram preenchidos
	If oSection0:Visible()

		oReport:SetPageNumber(0)
	    oReport:PrintText(" ")
	    oReport:SkipLine()

		oSection0:Init()

        If MV_PAR01 == 1
            For nI := 1 To Len(aSelFil)
                oSection0:Cell("COL1"):SetValue(IIf(nI==1,"Filiais:","")) 
                oSection0:Cell("COL2"):SetValue(aSelFil[nI][1]+"-"+aSelFil[nI][2]) 
                oSection0:PrintLine()
            Next
        EndIf

        If !Empty(MV_PAR02) .Or. !Empty(MV_PAR04)
    		oSection0:Cell("COL1"):SetValue("Fornecedor De:") 
	    	oSection0:Cell("COL2"):SetValue(MV_PAR02) 
		    oSection0:PrintLine()
            If !Empty(MV_PAR03) .Or. !Empty(MV_PAR05)
                oSection0:Cell("COL1"):SetValue("Loja De:") 
                oSection0:Cell("COL2"):SetValue(MV_PAR03) 
		        oSection0:PrintLine()
            EndIf 
		    oSection0:Cell("COL1"):SetValue("Fornecedor Ate:") 
		    oSection0:Cell("COL2"):SetValue(MV_PAR04) 
		    oSection0:PrintLine()
            If !Empty(MV_PAR03) .Or. !Empty(MV_PAR05)
                oSection0:Cell("COL1"):SetValue("Loja Ate:") 
                oSection0:Cell("COL2"):SetValue(MV_PAR05)
                oSection0:PrintLine()
            EndIf 
        EndIf 
        
        If !Empty(MV_PAR06) .Or. !Empty(MV_PAR07)
    		oSection0:Cell("COL1"):SetValue("Emissao De:") 
	    	oSection0:Cell("COL2"):SetValue(MV_PAR06) 
		    oSection0:PrintLine()
    		oSection0:Cell("COL1"):SetValue("Emissao Ate:") 
	    	oSection0:Cell("COL2"):SetValue(MV_PAR07) 
		    oSection0:PrintLine()
        EndIf
		
        oSection0:Finish()

		oReport:SkipLine()
		oReport:ThinLine()
		oReport:EndPage(.F.)
		oReport:SetPageNumber(1)

    Else

        oSection0:Hide()

	EndIf

    SA1->(DbSetOrder(1))                //A1_FILIAL+A1_COD+A1_LOJA
    SE1->(DbSetOrder(2))                //E1_FILIAL+E1_CLIENTE+E1_LOJA+E1_PREFIXO+E1_NUM+E1_PARCELA+E1_TIPO
    SE5->(DbOrderNickName("XREEMB"))    //E5_FILIAL+E5_XREEMB

	// Executa Relatório
	oReport:PrintText(" ")
	oReport:SkipLine()
	oReport:SetMeter((cAlias)->(LastRec())) 

	While (cAlias)->(!Eof()) .And. !oReport:Cancel() 

		oReport:IncMeter()

        //Titulos a Pagar - Reembolso 
	    oSection1:Init()

        For nI := 1 To Len(oSection1:aCellsName)
		    oSection1:Cell(oSection1:aCellsName[nI]):SetValue((cAlias)->&(oSection1:aCellsName[nI]))
        Next

		oSection1:PrintLine()

        cChave  := PadR((cAlias)->E2_XREEMB,GetSX3Cache("E5_XREEMB","X3_TAMANHO"))

        //Titulos a Receber - Baixados
        If SE5->(DbSeek(xFilial("SE5")+cChave))

            oSection2:Init()

	        oReport:SkipLine()
	        oReport:PrintText("Titulos baixados no Contas a Receber:")
            oReport:ThinLine()

            While SE5->(!Eof()) .And. SE5->(E5_FILIAL+E5_XREEMB) == xFilial("SE5")+cChave

                SA1->(DbSeek(xFilial("SA1")+SE5->(E5_CLIFOR+E5_LOJA)))
                SE1->(DbSeek(SE5->(E5_FILIAL+E5_CLIFOR+E5_LOJA+E5_PREFIXO+E5_NUMERO+E5_PARCELA+E5_TIPO)))

                For nI := 1 To Len(oSection2:aCellsName)
                    cQuery := "S"+Left(oSection2:aCellsName[nI],2)
                    oSection2:Cell(oSection2:aCellsName[nI]):SetValue((cQuery)->&(oSection2:aCellsName[nI]))
                Next

                oSection2:PrintLine()

                SE5->(DbSkip())

            End

	        oSection2:Finish()

        EndIf

	    oSection1:Finish()

   		oReport:SkipLine()

		(cAlias)->(DbSkip())

	End

	(cAlias)->(DbCloseArea())

    If oReport:nDevice <> 4 //Planilha Excel
        oReport:Finish()
    EndIf

	oReport:EndPage(.T.)

    aEval(aAreas, {|x| FwRestArea(x)})

Return .T.
