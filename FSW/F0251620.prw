#Include "TOTVS.CH"
#Include "FwMVCDef.ch"


/*/{Protheus.doc} F0251620()
GAP 516 - Estorno do Reembolso do Titulo a Pagar
@type function
@version  
@author     Plinio Ribeiro
@since      19/01/2026
@history    27/02/2026, Plinio Ribeiro, Baixa parcial dos Titulos a Receber
/*/
User Function F0251620()

    Local aParm 	:= {}
    Local aPerg 	:= {}
    Local aList     := {"Sim","Não"}
    Local aSize	 	:= FWGetDialogSize( oMainWnd ) 	// Array com tamanho da janela.
    Local oDialog 	:= MSDialog():New(aSize[1],aSize[2],aSize[3],aSize[4],,,,,nOr(WS_VISIBLE,WS_POPUP),CLR_BLACK,CLR_WHITE,,,.T.,,,,.F.)
    Local lRet      := .F.

    Local aHeader   As Array
    Local aFields   As Array
    Local aOption   As Array
    Local cOption   As Character
    Local nI        As Numeric

	Private oBrowse As Object
	Private oTable  As Object

	Private aLeg516	:= {}	//PE: F040URET
    
    Private aSelFil := {}
    Private aSelCli := {"","","",0}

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

    While !lRet
        If ParamBox(aPerg,"Titulos a Pagar",@aParm,,,,,,,.F.,.F.)
            MV_PAR01:= IIf(ValType(MV_PAR01)<>"N",aScan(aList,MV_PAR01),MV_PAR01)
            aSelFil := IIf(MV_PAR01==1,FwListBranches(.T.,.F.,.T.,{"SM0_CODFIL"}),{})
            FWMsgRun(,{||lRet:=CriaTemp(@aHeader)}, "Selecionando registros para exibição", "Aguarde...")
        Else
            Exit
        EndIf
    End

    If !lRet
        Return
    EndIf 

    oBrowse:=FWMBrowse():New()
    oBrowse:SetOwner(oDialog)
    oBrowse:SetDescription("Estorno Reembolso - Titulos a Pagar")
    oBrowse:SetAlias(oTable:oStruct:cAlias)
    oBrowse:SetFields(aHeader)
    oBrowse:SetSeek(.T.,CriaSeek(aHeader))
    oBrowse:SetSeeAll(.T.)
    oBrowse:SetTemporary(.T.)
    oBrowse:SetUseFilter(.T.)
    oBrowse:SetIgnoreARotina(.T.)
    oBrowse:SetMenuDef("")
    oBrowse:SetMainProc("F0251620")
    oBrowse:SetLocate()
    oBrowse:ForceQuitButton()

	//Regras da Legenda Contas a Pagar
	aRegras	:= Fa040Legenda("SE2")
	For nI := 1 To Len(aRegras)
		oBrowse:AddLegend(aRegras[nI][01],aRegras[nI][02],"",,.F.)
	Next

	//Legenda customizada Contas a Pagar
	If !Empty(aLeg516) .And. ExistBlock("FINALEG")
		aLeg516 := ExecBlock("FINALEG",.F.,.F.,{0,"SE2",{},aLeg516})
	EndIf

    oBrowse:AddButton("Estorna Reembolso"   ,{||fEstorna()},,3)
    oBrowse:AddButton("Visualizar Título"   ,{||fViewSE2()},,2) 

    If !Empty(aLeg516)
        oBrowse:AddButton("Legenda"         ,{||BrwLegenda("Legenda","",aLeg516)})
    EndIf

    oBrowse:Activate()

    //Opcoes dos campos X3_CBOX no Browse
    For nI := 1 To Len(aHeader)
        If FWSX3Util():GetFieldType(aHeader[nI][2]) == aHeader[nI][3]
            cOption := Trim(GetSX3Cache(aHeader[nI][2],"X3_CBOX"))
            If !Empty(cOption)
                oBrowse:aColumns[nI]:aOptions := StrToKarr(cOption,";")
            EndIf
        EndIf
    Next
    
    oBrowse:Refresh()

    //Cutomizacao dos Campos para o Filtro do Browse
    aFields := {}
    For nI :=1 To Len(oBrowse:aFields)
        cOption := IIf(Empty(FWSX3Util():GetFieldType(aHeader[nI][2])),"",Trim(GetSX3Cache(oBrowse:aFields[nI][02], "X3_CBOX")))
        aOption := IIf(Empty(cOption),{},StrToKarr(cOption,";"))
        aAdd(aFields,   {   oBrowse:aFields[nI][02],;
                            oBrowse:aFields[nI][01],;
                            oBrowse:aFields[nI][03],;
                            oBrowse:aFields[nI][04],;
                            oBrowse:aFields[nI][05],;
                            oBrowse:aFields[nI][06],;
                            aOption,                ;
                            "",                     ;
                        }   )
    Next 
    oBrowse:oData:aFieldsFilter         := aFields
    oBrowse:oBrowseui:oFWFilter:aFields := aFields

    oDialog:Activate()

    If Select(oTable:oStruct:cAlias) > 0
        (oTable:oStruct:cAlias)->(DbCloseArea())
    EndIf

    oTable:Delete()

Return


/*/{Protheus.doc} CriaSeek
Cria o array para utilizar no SofSeek do Browse
@type  	Static Function
@author	Plinio Ribeiro
@since 	20/01/2026
@params aHeader ,Array  ,Detalhes do Campos do Browse
@return aSeek   ,Array  ,Estrutura dos Indices para pesquisa no Browse
/*/
Static Function CriaSeek(aHeader)

    Local aSeek     As Array
    Local cTitulo   As Character
    Local cTipDad   As Character
    Local cPictur   As Character
    Local nTamTit   As Numeric
    Local nTamDec   As Numeric
    Local nI        As Numeric
    Local nX        As Numeric
    Local nY        As Numeric

    aSeek   := {}

    For nI := 1 To Len(oTable:oStruct:aIndexes)

        cTitulo := ""
        cTipDad := "C"
        cPictur := "@!"
        nTamTit := 0
        nTamDec := 0

        For nX := 1 To Len(oTable:oStruct:aIndexes[nI][02])

            If (nY := aScan(aHeader,{|x| x[2] == oTable:oStruct:aIndexes[nI][02][nX]})) > 0

                cTitulo += aHeader[nY][01] + " + "
                nTamTit += aHeader[nY][04]

                If Len(oTable:oStruct:aIndexes[nI][02]) == 1
                    cTipDad := aHeader[nY][03]
                    cPictur := aHeader[nY][06]
                    nTamDec := aHeader[nY][05]
                EndIf

            EndIf

        Next

        cTitulo := Left(cTitulo,Len(cTitulo)-3)

        If !Empty(cTitulo)
            aAdd(aSeek,{cTitulo,{{"",cTipDad,nTamTit,nTamDec,"",cPictur}},nI,.T.})
        EndIf

    Next

Return aSeek


/*/{Protheus.doc} CriaTemp
Cria Tabela Temporaria
@type  	Static Function
@author	Plinio Ribeiro
@since 	20/01/2026
@params aHeader ,Array      ,Campos da Tabela Temporaria
@return lRet    ,Logical    ,TRUE/FALSE
/*/
Static Function CriaTemp(aHeader)

    Local aArea     As Array
	Local aStruct  	As Array
	Local aStrFld	As Array
    Local cQuery    As Character
    Local cTable    As Character
	Local cTitulo	As Character
	Local cPictur	As Character
    Local cInsert   As Character
	Local lRet		As Logical
	Local nI		As Numeric

    aArea   := FwGetArea()

    //Executa a Query da Tabela Temporária
    cQuery  := "SELECT SE2.E2_FILIAL, SE2.E2_FILORIG, SE2.E2_PREFIXO, SE2.E2_NUM, "
    cQuery  += "SE2.E2_PARCELA, SE2.E2_TIPO, SE2.E2_NATUREZ, SE2.E2_FORNECE, SE2.E2_LOJA, "
    cQuery  += "SA2.A2_NOME, SA2.A2_TIPO, SA2.A2_CGC, SE2.E2_EMISSAO, SE2.E2_VENCREA, "
    cQuery  += "SE2.E2_VALOR, SE2.E2_SALDO, SE2.R_E_C_N_O_ AS E2_RECNO, "
    //Campos utilizados na Legenda do Contas a Pagar
    cQuery  += "SE2.E2_NUMBOR, SE2.E2_BAIXA, SE2.E2_ORIGEM, SE2.E2_MOEDA, SE2.E2_TXMOEDA, "
    cQuery  += "SE2.E2_ACRESC, SE2.E2_SDACRES, SE2.E2_XSTAPRO, SE2.E2_XBLOCKP "
    cQuery  += "FROM " + RetSqlName("SE2") + " SE2 "
    cQuery  += "INNER JOIN " + RetSqlName("SA2") + " SA2 "
    cQuery  += "ON SA2.D_E_L_E_T_ = ' ' AND SA2.A2_FILIAL = '" + xFilial("SA2") + "' "
    cQuery  += "AND SA2.A2_COD = SE2.E2_FORNECE AND SA2.A2_LOJA = SE2.E2_LOJA "
    cQuery  += "WHERE SE2.D_E_L_E_T_ = ' ' AND SE2.E2_FILIAL = '" + xFilial("SE2") + "' "
    cQuery  += "AND SE2.E2_XIDREE = '1' AND SE2.E2_XREEMB <> ' ' AND SE2.E2_NUMBOR = ' ' " 
    cQuery  += "AND SE2.E2_VALOR = SE2.E2_SALDO AND SE2.E2_XSTAPRO IN (' ','A') "
    //Filtros selecionados pelo usuario
   	If MV_PAR01 == 1
        If Empty(aSelFil)
            aSelFil := {{cFilAnt}}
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

    cQuery  := ChangeQuery(cQuery)

    cTable  := MPSysOpenQuery(cQuery)

	//Armazena a Estrutura da Tabela Temporária
	If (lRet := (cTable)->(!Eof()))
	    aStruct := (cTable)->(DBStruct())
    EndIf

	//Fecha a Consulta SQL
	(cTable)->(DbCloseArea())

	If lRet

		//Criacao do HEADER para o Browse
        aHeader := {}
        cInsert := ""
		For nI := 1 To Len(aStruct)
            aStruct[nI,1] := AllTrim(aStruct[nI,1])
		    cInsert += aStruct[nI,1] + ", "
            aStrFld := FWSX3Util():GetFieldStruct(aStruct[nI,1])
            If !Empty(aStrFld)
                cTitulo := AllTrim(GetSX3Cache(aStruct[nI,1], "X3_TITULO"))
                cPictur := AllTrim(GetSX3Cache(aStruct[nI,1], "X3_PICTURE"))
                aStruct[nI] := {aStruct[nI,1],aStrFld[2],aStrFld[3],aStrFld[4]}
            Else
                cTitulo := AllTrim(Capital(aStruct[nI,1]))
                cPictur	:= IIf(aStruct[nI,2]=="N","@E "+Right("999,999,999,999,999",aStruct[nI,3]+Int(aStruct[nI,3]/3)-aStruct[nI,4]-2)+"."+Replicate("9",aStruct[nI,4]),"")
            EndIf
            If !("|"+aStruct[nI,1]+"|" $ "|E2_FILIAL|E2_RECNO|E2_NUMBOR|E2_BAIXA|E2_ORIGEM|E2_MOEDA|E2_TXMOEDA|E2_ACRESC|E2_SDACRES|E2_XSTAPRO|E2_XBLOCKP|")
                aAdd(aHeader,{cTitulo,aStruct[nI,1],aStruct[nI,2],aStruct[nI,3],aStruct[nI,4],cPictur})
            EndIf
		Next

        //Ajusta dados do HEADER
        If (nI := aScan(aHeader,{|x| x[2] == "A2_TIPO"})) > 0
            aHeader[nI][01] := AllTrim(GetSX3Cache("A1_PESSOA","X3_TITULO"))
        EndIf

		//Cria a Tabela Temporaria do Browse
		oTable:=FWTemporaryTable():New(cTable, aStruct)
        oTable:AddIndex("1", {"E2_FILORIG","E2_PREFIXO","E2_NUM","E2_PARCELA"})
        oTable:AddIndex("2", {"A2_NOME"})
        oTable:AddIndex("3", {"A2_CGC"})
		oTable:Create()

		//Insere registros na Tabela Temporaria
		If (lRet := !Empty(cInsert))
            cInsert := "INSERT INTO " + oTable:GetRealName() + " (" + Left(cInsert,Len(cInsert)-2) + ") " + cQuery
			lRet := TcSqlExec(cInsert) >= 0
		EndIf

        //Deleta Tabela Temporaria se ocorreu erro na inclusao dos registros
        If !lRet
			MsgStop("Erro na inclusão dos registros no Browse")
			oTable:Delete()
        EndIf

    Else

        MsgInfo("Não existem informações nos filtros informados!")

	EndIf

    FwRestArea(aArea)

Return lRet


/*/{Protheus.doc} fEstorna
Estorna Reembolso do Titulo selecionado
@type  	Static Function
@author	Plinio Ribeiro
@since 	20/01/2026
/*/
Static Function fEstorna()

    Local aAreas    As Array
    Local cTable    As Character
    Local cAlias    As Character
    Local cQuery    As Character
    Local cJustif   As Character
    Local nTotSE5   As Numeric
    Local nSeqBx    As Numeric
    Local nI        As Numeric
    Local lRet      As Logical

    Local aStruct   As Array
    Local aFields   As Array
    Local aGDData   As Array
    Local aGDHead   As Array
    Local aGDCols   As Array

    Local oFonte    As Object
    Local oDialog   As Object
    Local oPainel   As Object
    Local oGDData   As Object

    //Variável alimentada na Funcao Sel070Baixa()
    Private aBaixaSE5   := {}

    aAreas  := {SE1->(FwGetArea()),SE2->(FwGetArea()),SE5->(FwGetArea()),FwGetArea()}

    cTable  := oTable:oStruct:cAlias

    SE2->(DbGoTo((cTable)->E2_RECNO))

    If !(lRet := SE2->(Deleted()))

        nTotSE5 := 0

        cQuery  := "SELECT "
        cQuery  += "SE5.E5_FILORIG, SE5.E5_PREFIXO, SE5.E5_NUMERO, SE5.E5_PARCELA, "
        cQuery  += "SE5.E5_TIPO, SE5.E5_DATA, SE5.E5_VALOR, SA1.A1_NOME, "
        cQuery  += "SE1.R_E_C_N_O_ AS E1_RECNO, SE5.R_E_C_N_O_ AS E5_RECNO "
        cQuery  += "FROM " + RetSqlName("SE5") + " SE5 "
        cQuery  += "INNER JOIN " + RetSqlName("SE1") + " SE1 "
        cQuery  += " ON SE1.D_E_L_E_T_ = ? AND SE1.E1_FILIAL = SE5.E5_FILIAL "
        cQuery  += "AND SE1.E1_CLIENTE = SE5.E5_CLIFOR  AND SE1.E1_LOJA = SE5.E5_LOJA "
        cQuery  += "AND SE1.E1_PREFIXO = SE5.E5_PREFIXO AND SE1.E1_NUM  = SE5.E5_NUMERO "
        cQuery  += "AND SE1.E1_PARCELA = SE5.E5_PARCELA AND SE1.E1_TIPO = SE5.E5_TIPO "
        cQuery  += "INNER JOIN " + RetSqlName("SA1") + " SA1 "
        cQuery  += " ON SA1.D_E_L_E_T_ = ? AND SA1.A1_FILIAL = ? "
        cQuery  += "AND SA1.A1_COD = SE5.E5_CLIFOR AND SA1.A1_LOJA = SE5.E5_LOJA "
        cQuery  += "WHERE SE5.D_E_L_E_T_ = ? AND SE5.E5_FILIAL = ? AND SE5.E5_XREEMB = ? "
        cQuery  += "ORDER BY SE5.E5_FILORIG, SE5.E5_PREFIXO, SE5.E5_NUMERO, SE5.E5_PARCELA, SE5.E5_TIPO"

        cAlias  := MPSysOpenQuery(ChangeQuery(cQuery),,,,{' ',' ',xFilial('SA1'),' ',xFilial('SE5'),SE2->E2_XREEMB})

        If (cAlias)->(!Eof())

   	        TCSetField(cAlias,"E5_DATA","D",8,0)

            aGDData := {}
            aGDHead	:= {} 
            aGDCols	:= {}

            //Estrutura da Query
            aStruct := (cAlias)->(DBStruct())

            //Criacao do HEADER para o MsNewGetDados
            For nI := 1 To Len(aStruct)
                If !("|"+AllTrim(aStruct[nI,1])+"|" $ "|E1_RECNO|E5_RECNO|")
                    aFields := FWSX3Util():GetFieldStruct(aStruct[nI,1])
                    If !Empty(aFields)	
                        //Atualiza o HEADER conforme o Dicionario de Dados
                        cTitulo := GetSx3Cache(aStruct[nI,1], "X3_TITULO")
                        cPictur := GetSx3Cache(aStruct[nI,1], "X3_PICTURE")
                    Else
                        //Atualiza o HEADER conforme Estrutura da Query
                        cTitulo := Capital(StrTran(aStruct[nI,1],"_"," "))
                        cPictur	:= IIf(aStruct[nI,2]=="N","@E "+Right("999,999,999,999,999",aStruct[nI,3]+Int(aStruct[nI,3]/3)-aStruct[nI,4]-2)+IIf(aStruct[nI][4]>0,"."+Replicate("9",aStruct[nI,4]),""),"")
                    EndIf
                    aAdd(aGDHead,{cTitulo,AllTrim(aStruct[nI,1]),cPictur,aStruct[nI,3],aStruct[nI,4],".T.",".T.",aStruct[nI,2],"",""})
                EndIf
            Next

            //Ajusta o Campo E5_VALOR
            If (nI := aScan(aGDHead,{|x| x[2] == "E5_VALOR"})) > 0
                aGDHead[nI][03] := "@E 999,999,999.99"  //Formato
                aGDHead[nI][04] := 14                   //Tamanho
                aGDHead[nI][05] := 02                   //Decimais
            EndIf

            While (cAlias)->(!Eof())
            
                SE1->(DbGoTo((cAlias)->E1_RECNO))
    
                // SEL070BAIXA - Seleciona as baixas a cancelar
                // Parametros: (cTipoDoc,cPrefixo,cNum,cParcela,cTipo,[nTotAdto],[lBaixaAbat],cCliente,cLoja,[nVlrBaixa],[lTransf],[lBxCec],[lBxLiq],[lSigaloja],[lTipBxCP],[cSeq],[nTotComp]) 
                // Retorno : aBaixas(array_of_record). Contem os registros de baixas ja realizadas para serem canceladas.
                // Cada registro corresponde a uma baixa com informações do título em String: Prefixo, Numero, Parcela, Tipo, Cliente, Loja, Data, Valor e Sequencia de baixa.

                Sel070Baixa("VL /V2 /BA /RA /CP /LJ /"+MV_CRNEG	,SE1->E1_PREFIXO	,SE1->E1_NUM    ,SE1->E1_PARCELA            ;
                                                                ,SE1->E1_TIPO		,/*nTotAdto*/	,/*lBaixaAbat*/             ;
                                                                ,SE1->E1_CLIENTE    ,SE1->E1_LOJA   ,/*nVlrBaixa*/	            ;
                                                                ,/*lTransf*/	    ,/*lBxCec*/     ,/*lBxLiq*/                 ;
                                                                ,/*lSigaloja*/	    ,/*lTipBxCP*/   ,/*cSeq*/   ,/*nTotComp*/   )
            
                If !Empty(aBaixaSE5)

                    SE5->(DbGoTo((cAlias)->E5_RECNO))

                    aSort(aBaixaSE5,,,{|x,y|x[9]<y[9]}) //Ordena pela Sequencia da Baixa

                    If (nSeqBx := aScan(aBaixaSE5, {|x|x[7]==SE5->E5_DATA .And. x[8]==SE5->E5_VALOR .And. AllTrim(x[9])==AllTrim(SE5->E5_SEQ)})) > 0

                        aAdd(aGDData,{(cAlias)->E5_RECNO,nSeqBx})
                        nTotSE5 += SE5->E5_VALOR

                        //Colunas do MsGetDados
                        aFields	:= {}
                        For nI := 1 To Len(aGDHead)
                            aAdd(aFields,(cAlias)->&(aGDHead[nI][2]))
                        Next
                        aAdd(aFields,.F.)
                        aAdd(aGDCols,aFields)

                    EndIf

                EndIf

                aBaixaSE5 := {}
            
                (cAlias)->(DbSkip())

            End

        EndIf

        (cAlias)->(DbCloseArea())

        If SE2->E2_VALOR <> nTotSE5
            MsgStop("Reembolso com saldo divergente!"+CRLF+CRLF+"Verifique a(s) baixa(s) no Contas a Receber.","ERRO")
            Return 
        EndIf

        cJustif := ""

        While Empty(cJustif)

            oFonte  := TFont():New('Arial',,-12,,.F.)

            oDialog:=FWDialogModal():New()

            oDialog:SetTitle("Estorno do Reembolso")
            oDialog:SetSubTitle("Títulos baixados no Contas a Receber - Total R$ "+AllTrim(TransForm(SE2->E2_VALOR,PesqPict("SE2","E2_VALOR"))))
            oDialog:SetSize(155,310)
            oDialog:SetCloseBlock({||lRet:=.F.,oDialog:DeActivate()})
            oDialog:CreateDialog()

            oDialog:addButtons({{,"Confirmar"   ,{||lRet:=.T.,oDialog:DeActivate()},,,.T.,.T.}})
            oDialog:addButtons({{,"Cancelar"    ,{||lRet:=.F.,oDialog:DeActivate()},,,.T.,.T.}})

            oPainel:=oDialog:GetPanelMain()
            
            oGDData:=MsNewGetDados():New(  	0,							;	//nTop
                                            10,							;	//nLeft
                                            56,	                        ;   //nBottom
                                            300,	                    ;   //nRight
                                            Nil,					    ;	//nStyle
                                            "AllwaysTrue",				;	//cLinhaOk
                                            "AllwaysTrue",				;	//cTudoOk
                                            "AllwaysTrue",				;	//cIniCpos
                                            Nil,        				;	//aAlter
                                            0,							;	//nFreeze
                                            999,						;	//nMax
                                            "AllwaysTrue",				;	//cFieldOK
                                            "",							;	//cSuperDel
                                            "AllwaysTrue",				;	//cDelOk
                                            oPainel,    				;	//oWnd
                                            aGDHead,					;	//aGDHead
                                            aGDCols,					;	//aCols   
                                            Nil,					    ;	//bChange
                                            Nil,						;	//cTela
                                            Nil                         ;	//aColSize
                                        )

            oGDData:SetEditLine(.F.)
            oGDData:SetArray(aGDCols)
            oGDData:oBrowse:Refresh()
            
            @ 061, 010 SAY "Justificativa"  SIZE 035, 007 OF oPainel PIXEL FONT oFonte
            @ 061, 050 GET cJustif          SIZE 250, 035 OF oPainel PIXEL FONT oFonte MULTILINE HSCROLL

            oDialog:Activate()
            
            If lRet
                If !Empty(cJustif)
                    If (lRet := MsgYesNo("Confirma estorno do Reembolso?"+CRLF+CRLF+cValToChar(Len(aGDData))+" Baixa(s) vinculadas(s)"))
                        FwMsgRun(,{|oSay|lRet:=CancelBX(aGDData,cJustif,SE2->(RecNo()),oSay)},"Estornando Reembolso","Aguarde...")
                    EndIf
                Else
                    MsgAlert("Preencha a Justificativa")
                EndIf
            Else
                cJustif := "*"
            EndIf

        End

        If lRet
            SE2->(DbGoTo((cTable)->E2_RECNO))
            If SE2->(Deleted())
                RecLock(cTable,.F.)
                (cTable)->(DbDelete())
                (cTable)->(MsUnLock())
                (cTable)->(DbGoTop())
                oBrowse:GoTop(.T.)
                oBrowse:Refresh(.T.)
            EndIf
        EndIf

    EndIf

    aEval(aAreas, {|x| FwRestArea(x)})

Return


/*/{Protheus.doc} CancelBX
Cancelamento das Baixas no Contas a Receber
@type  	Static Function
@author	Plinio Ribeiro
@since 	19/01/2026
@params aGDData ,Array      ,{E5_RECNO,E5_SEQ}
        cJustif ,Character  ,Justificativa do Estorno
        nRecSE2 ,Numeric    ,R_E_C_N_O_ da Tabela SE2
        oSay    ,Object     ,Mensagem de Processamento em Tela
@return lRet    ,Logical    ,TRUE/FALSE        
/*/
Static Function CancelBX(aGDData,cJustif,nRecSE2,oSay)

    Local aBaixa    As Array
    Local cReemb    As Character
    Local cError    As Character
    Local cMotivo   As Character
    Local cHistor   As Character
    Local lRet      As Logical
    Local nSaldo    As Numeric
    Local nI        As Numeric
    Local nX        As Numeric

    Default oSay    := Nil

	//Variáveis de controle do ExecAuto
	Private lMSHelpAuto    	:= .T.
	Private lAutoErrNoFile 	:= .T.
	Private lMsErroAuto    	:= .F.

    cMotivo := PadR(AllTrim(SuperGetMV("FS_C025162",.F.,"REB")),GetSX3Cache("F7G_SIGLA","X3_TAMANHO"))
    cHistor := "BAIXA REEMBOLSO - TITULO: " + SE2->E2_NUM
    cJustif := "MOTIVO DO ESTORNO:" + CRLF + cJustif
    cReemb  := SE2->E2_NUM
    cError  := ""
    nSaldo  := 0

    BEGIN TRANSACTION

        // 1.CANCELAMENTO DA BAIXA DO(S) TITULOS(S) A RECEBER

        For nI := 1 To Len(aGDData)

            oSay:cCaption := "Cancelando Baixas: " + cValToChar(nI) + "/" + cValToChar(Len(aGDData))
            ProcessMessages()

            SE5->(DbGoTo(aGDData[nI][01]))

            aBaixa  :=  {   {"E1_FILIAL"    ,SE5->E5_FILIAL     ,Nil    },;
                            {"E1_PREFIXO"   ,SE5->E5_PREFIXO    ,Nil    },;
                            {"E1_NUM"       ,SE5->E5_NUMERO     ,Nil    },;
                            {"E1_PARCELA"   ,SE5->E5_PARCELA    ,Nil    },;
                            {"E1_TIPO"      ,SE5->E5_TIPO       ,Nil    },;
                            {"AUTMOTBX"     ,cMotivo            ,Nil    },;
                            {"AUTDTBAIXA"   ,dDataBase          ,Nil    },;
                            {"AUTDTCREDITO" ,dDataBase          ,Nil    },;
                            {"AUTHIST"      ,cHistor            ,Nil    },;
                            {"AUTJUROS"     ,0                  ,Nil,.T.},;
                            {"AUTVALREC"    ,SE5->E5_VALOR      ,Nil    }   }

            lMSHelpAuto    	:= .T.
            lAutoErrNoFile 	:= .T.
            lMsErroAuto		:= .F.
            
            MSExecAuto({|x,y,z,w|Fina070(x,y,z,w)},aBaixa,5,.F.,aGDData[nI][02])

            If lMsErroAuto
                aBaixa := GetAutoGRLog()
                For nX := 1 To Len(aBaixa)
                    cError += aBaixa[nX] + CRLF
                Next			
                fErase(NomeAutoLog())
                If Empty(cError)
                    cError += "Falha no Cancelamento da Baixa do Titulo - PREF:"+SE5->(E5_PREFIXO+" NUM:"+E5_NUMERO+" PARC:"+E5_PARCELA) + CRLF
                EndIf
                Exit
            Else
                SE5->(DbGoTo(aGDData[nI][01]))
                RecLock("SE5",.F.)
                SE5->E5_XREEMB  := ""
                SE5->(MsUnLock())
                nSaldo += SE5->E5_VALOR
            EndIf

        Next

        // 2.GRAVA A JUSTIFICATIVA DO REEMBOLSO NO TITULO A PAGAR

        If Empty(cError)
            SE2->(DbGoTo(nRecSE2))
            If !Empty(aGDData) .And. SE2->E2_SALDO <> nSaldo
                cError := "Reembolso com saldo divergente."
            Else
                RecLock("SE2",.F.)
                SE2->E2_XOBSJUT := IIf(Empty(SE2->E2_XOBSJUT),"",AllTrim(SE2->E2_XOBSJUT)+CRLF+CRLF) + cJustif
                SE2->(MsUnLock())
            EndIf
        EndIf

        // 3.EXCLUSAO DO REEMBOLSO NO CONTAS A PAGAR

        If Empty(cError)

            SE2->(DbGoTo(nRecSE2))

            oSay:cCaption := "Estornando Reembolso Titulo: " + AllTrim(SE2->E2_PREFIXO)+"-"+AllTrim(SE2->E2_NUM)+"/"+AllTrim(SE2->E2_PARCELA)
            ProcessMessages()

            aBaixa  :=  {   {"E2_FILIAL"    ,SE2->E2_FILIAL     ,Nil    },;
                            {"E2_PREFIXO"   ,SE2->E2_PREFIXO    ,Nil    },;
                            {"E2_NUM"       ,SE2->E2_NUM        ,Nil    },;
                            {"E2_PARCELA"   ,SE2->E2_PARCELA    ,Nil    },;
                            {"E2_TIPO"      ,SE2->E2_TIPO       ,Nil    },;
                            {"E2_FORNECE"   ,SE2->E2_FORNECE    ,Nil    },;
                            {"E2_LOJA"      ,SE2->E2_LOJA       ,Nil    }   }

            aBaixa  :=  FWVetByDic(aBaixa,"SE2")

            lMSHelpAuto    	:= .T.
            lAutoErrNoFile 	:= .T.
            lMsErroAuto		:= .F.
            
            MSExecAuto({|x,y,z|Fina050(x,y,z)},aBaixa,,5)

            If lMsErroAuto
                aBaixa := GetAutoGRLog()
                For nX := 1 To Len(aBaixa)
                    cError += aBaixa[nX] + CRLF
                Next			
                fErase(NomeAutoLog())
                If Empty(cError)
                    cError += "Falha no Estorno do Titulo de Reembolso - PREF:"+SE2->(E2_PREFIXO+" NUM:"+E2_NUM+" PARC:"+E2_PARCELA) + CRLF
                EndIf
            EndIf

        EndIf

        If !(lRet:=Empty(cError))
            DisarmTransaction()
        EndIf
 
    END TRANSACTION

    If lRet
        MsgInfo("Reembolso Nro: <b>" + cReemb + "</b> estornado com Sucesso!" + CRLF + CRLF + "Título(s) Baixado(s): " + cValToChar(Len(aGDData)))
    Else
        MsgStop(cError,"ERRO")
    EndIf

Return lRet


/*/{Protheus.doc} fViewSE2
Visualizacao do Titulo a Receber
@type  	Static Function
@author	Plinio Ribeiro
@since 	20/01/2026
/*/
Static Function fViewSE2()

    Local aArea     := SE2->(FwGetArea())
    Local cTable    := oTable:oStruct:cAlias

    SE2->(DbGoTo((cTable)->E2_RECNO))

    If SE2->(!Eof()) .And. SE2->(!Deleted())
        FWExecView("VISUALIZAR","F0251630", MODEL_OPERATION_VIEW)
    EndIf

    FwRestArea(aArea)

Return
