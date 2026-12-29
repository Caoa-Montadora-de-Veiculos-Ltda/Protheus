#Include "TOTVS.CH"
#Include "FwMVCDef.ch"


/*/{Protheus.doc} F0251610()
GAP 516 - Reembolso dos Titulos a Receber convertendo em Titulo a Pagar
@type function
@version  
@author     Plinio Ribeiro
@since      12/01/2026
@history    27/02/2026, Plinio Ribeiro, Baixa parcial dos Titulos a Receber
/*/
User Function F0251610()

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
    Local oFilter   As Object
    Local nI        As Numeric
    Local nX        As Numeric

	Private oBrowse As Object
	Private oTable  As Object

    Private aSelFil := {}
    Private aSelCli := {"","","",0}

    aAdd(aParm, Space(GetSX3Cache("A1_COD" ,"X3_TAMANHO")))
    aAdd(aParm, Space(GetSX3Cache("A1_LOJA","X3_TAMANHO")))
    aAdd(aParm, Space(GetSX3Cache("A1_COD" ,"X3_TAMANHO")))
    aAdd(aParm, Space(GetSX3Cache("A1_LOJA","X3_TAMANHO")))
    aAdd(aParm, CTOD("//"))
    aAdd(aParm, CTOD("//"))

    aAdd(aPerg,{2,"Seleciona Filiais"   , 2 , aList ,35 ,""                 ,.F.})  //MV_PAR01
    aAdd(aPerg,{1,"Cliente De"          , aParm[01] ,"" ,"" ,"SA1"  ,"" , 0 ,.F.})  //MV_PAR02
    aAdd(aPerg,{1,"Loja De"             , aParm[02] ,"" ,"" ,""     ,"" , 0 ,.F.})  //MV_PAR03
    aAdd(aPerg,{1,"Cliente Até"         , aParm[03] ,"" ,"" ,"SA1"  ,"" , 0 ,.F.})  //MV_PAR04
    aAdd(aPerg,{1,"Loja Até"            , aParm[04] ,"" ,"" ,""     ,"" , 0 ,.F.})  //MV_PAR05
    aAdd(aPerg,{1,"Emissão De"          , aParm[05] ,"" ,"" ,""     ,"" ,50 ,.F.})  //MV_PAR06
    aAdd(aPerg,{1,"Emissão Até"         , aParm[06] ,"" ,"" ,""     ,"" ,50 ,.F.})  //MV_PAR07

    While !lRet
        If ParamBox(aPerg,"Titulos a Receber",@aParm,,,,,,,.F.,.F.)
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

    oBrowse:=FWMarkBrowse():New()
    oBrowse:SetOwner(oDialog)
    oBrowse:SetDescription("Reembolso - Titulos a Receber")
    oBrowse:SetAlias(oTable:oStruct:cAlias)
    oBrowse:SetFields(aHeader)
    oBrowse:SetSeek(.T.,CriaSeek(aHeader))
    oBrowse:SetSeeAll(.T.)
    oBrowse:SetTemporary(.T.)
    oBrowse:SetUseFilter(.T.)
    oBrowse:SetSemaphore(.T.)
    oBrowse:SetIgnoreARotina(.T.)
    oBrowse:SetMenuDef("")
    oBrowse:SetMainProc("F0251610")
    oBrowse:SetFieldMark("E1_OK")
    oBrowse:SetAfterMark({||ValidCGC()})
    oBrowse:SetLocate()
    oBrowse:ForceQuitButton()

    oBrowse:AddFilter("Marcados","E1_OK<>'  '",.F.,.F.)
    
    oBrowse:AddButton("Gerar Reembolso"     ,{||ReembTit()},,3)
    oBrowse:AddButton("Visualizar Título"   ,{||fViewSE1()},,2) 
    oBrowse:AddButton("Marcar CPF/CNPJ"     ,{||MarcaCGC()},,2) 
    oBrowse:AddButton("Desmarcar todos"     ,{||Desmarca()},,2) 

    oBrowse:Activate()

    //Incremental da coluna se FieldMark não existir no Header do Browse
    nX := IIf(!Empty(oBrowse:cFieldMark) .And. aScan(aHeader,{|x| x[1] == oBrowse:cFieldMark}) == 0, 1, 0)

    //Opcoes dos campos X3_CBOX no Browse
    For nI := 1 To Len(aHeader)
        If FWSX3Util():GetFieldType(aHeader[nI][2]) == aHeader[nI][3]
            cOption := Trim(GetSX3Cache(aHeader[nI][2],"X3_CBOX"))
            If !Empty(cOption)
                oBrowse:oBrowse:aColumns[nI+nX]:aOptions := StrToKarr(cOption,";")
            EndIf
        EndIf
    Next
    
    oBrowse:Refresh()

    //Cutomizacao dos Campos para o Filtro do Browse
    oFilter := oBrowse:oBrowse
    aFields := {}
    For nI :=1 To Len(oFilter:aFields)
        cOption := IIf(Empty(FWSX3Util():GetFieldType(aHeader[nI][2])),"",Trim(GetSX3Cache(oFilter:aFields[nI][02], "X3_CBOX")))
        aOption := IIf(Empty(cOption),{},StrToKarr(cOption,";"))
        aAdd(aFields,   {   oFilter:aFields[nI][02],;
                            oFilter:aFields[nI][01],;
                            oFilter:aFields[nI][03],;
                            oFilter:aFields[nI][04],;
                            oFilter:aFields[nI][05],;
                            oFilter:aFields[nI][06],;
                            aOption,                ;
                            "",                     ;
                        }   )
    Next 
    oFilter:oData:aFieldsFilter         := aFields
    oFilter:oBrowseui:oFWFilter:aFields := aFields

    oDialog:Activate()

    If Select(oTable:oStruct:cAlias) > 0
        (oTable:oStruct:cAlias)->(DbCloseArea())
    EndIf

    oTable:Delete()

Return


/*/{Protheus.doc} ValidCGC
Validacao do CNPJ/CPF na marcacao do Browse
@type  	Static Function
@author	Plinio Ribeiro
@since 	13/01/2026
/*/
Static Function ValidCGC()

    Local cTable    := oTable:oStruct:cAlias 
    Local cMarca    := oBrowse:Mark()

    If Empty(aSelCli[1])
        aSelCli:= {(cTable)->A1_NOME,(cTable)->A1_CGC,(cTable)->A1_PESSOA,0}
    EndIf 

    If (aSelCli[2] == (cTable)->A1_CGC .And. aSelCli[3] == "F") .Or. (Left(aSelCli[2],8) == Left((cTable)->A1_CGC,8) .And. aSelCli[3] == "J")

        If (cTable)->E1_OK == cMarca
            aSelCli[4] ++
        Else
            aSelCli[4] --
        EndIf

        If aSelCli[4] == 0
            aSelCli := {"","","",0}
        EndIf

    ElseIf (cTable)->E1_OK == cMarca

        MsgAlert("Já existe(m) " + cValToChar(aSelCli[4]) + " Título(s) marcado(s)" + CRLF + CRLF + ;
                "Cliente: <b>" + aSelCli[1] + "</b>" + CRLF + IIf(aSelCli[3]=="F","CPF","CNPJ") + ": <b>" + aSelCli[2] + "</b>", ;
                "ATENÇÃO")
    
        RecLock(cTable,.F.)
        (cTable)->E1_OK := "  "
        (cTable)->(MsUnLock())
    
    EndIf

Return


/*/{Protheus.doc} CriaSeek
Cria o array para utilizar no SofSeek do Browse
@type  	Static Function
@author	Plinio Ribeiro
@since 	12/01/2026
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
@type  	    Static Function
@author	    Plinio Ribeiro
@since 	    12/01/2026
@history    20/05/2026  ,Plinio Ribeiro ,Validacao na Natureza Financeira
@params     aHeader     ,Array          ,Campos da Tabela Temporaria
@return     lRet        ,Logical        ,TRUE/FALSE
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
    Local cTipTit   As Character
	Local lRet		As Logical
	Local nI		As Numeric

    aArea   := FwGetArea()

    cTipTit := AllTrim(SuperGetMV("FS_C025161",.F.,"NCC/RA"))

    //Formata os parametros para utilizar na instrução SQL
    If Right(cTipTit, 1) $ "|/;,-#"
        cTipTit := Left(cTipTit,Len(cTipTit)-1)
    EndIf
    If !Empty(cTipTit)
        For nI := 1 To Len(cTipTit)
            If SubStr(cTipTit, nI, 1) $ "|/;,-#"
                Exit
            EndIf
        Next
        cTipTit  := FormatIn(cTipTit, SubStr(cTipTit, nI, 1))
    Else
        cTipTit  := "('NCC','RA')"
    EndIf

    //Executa a Query da Tabela Temporária
    cQuery  := "SELECT SE1.E1_FILIAL, SE1.E1_FILORIG, SE1.E1_PREFIXO, SE1.E1_NUM, "
    cQuery  += "SE1.E1_PARCELA, SE1.E1_TIPO, SE1.E1_NATUREZ, SE1.E1_CLIENTE, SE1.E1_LOJA, "
    cQuery  += "SA1.A1_NOME, SA1.A1_PESSOA, SA1.A1_CGC, SE1.E1_EMISSAO, SE1.E1_VENCREA, "
    cQuery  += "SE1.E1_VALOR, SE1.E1_SALDO, SE1.R_E_C_N_O_ AS E1_RECNO, '  ' AS E1_OK "
    cQuery  += "FROM " + RetSqlName("SE1") + " SE1 "
    cQuery  += "INNER JOIN " + RetSqlName("SA1") + " SA1 "
    cQuery  += "ON SA1.D_E_L_E_T_ = ' ' AND SA1.A1_FILIAL = '" + xFilial("SA1") + "' "
    cQuery  += "AND SA1.A1_COD = SE1.E1_CLIENTE AND SA1.A1_LOJA = SE1.E1_LOJA AND SA1.A1_CGC <> ' '"
    cQuery  += "INNER JOIN " + RetSqlName("SED") + " SED "
    cQuery  += "ON SED.D_E_L_E_T_ = ' ' AND SED.ED_FILIAL = '" + xFilial("SED") + "' "
    cQuery  += "AND SED.ED_CODIGO = SE1.E1_NATUREZ "
    cQuery  += "AND SED.ED_CALCIRF = 'N' AND SED.ED_CALCISS = 'N' AND SED.ED_CALCINS = 'N' "
    cQuery  += "AND SED.ED_CALCCSL = 'N' AND SED.ED_CALCCOF = 'N' AND SED.ED_CALCPIS = 'N' "
    cQuery  += "WHERE SE1.D_E_L_E_T_ = ' ' AND SE1.E1_FILIAL = '" + xFilial("SE1") + "' " 
    cQuery  += "AND SE1.E1_TIPO IN " + cTipTit + " AND E1_XSTAPRO IN (' ','A') "
    cQuery  += "AND SE1.E1_SALDO > 0 AND SE1.E1_NUMBOR = '' "
    //Filtros selecionados pelo usuario
   	If MV_PAR01 == 1
        If Empty(aSelFil)
            aSelFil := {{cFilAnt}}
        EndIf
		cQuery += " AND SE1.E1_FILORIG IN (" 
		For nI := 1 To Len(aSelFil)
			cQuery += "'" + aSelFil[nI][1] + "',"
		Next 
		cQuery := Left(cQuery,Len(cQuery)-1) + ")" 
    EndIf
    If !Empty(MV_PAR02) .Or. !Empty(MV_PAR04)
        cQuery  += " AND SE1.E1_CLIENTE BETWEEN '"  + MV_PAR02 + "' AND '" + MV_PAR04 + "'"
        If !Empty(MV_PAR03) .Or. !Empty(MV_PAR05)
            cQuery  += " AND SE1.E1_LOJA BETWEEN '" + MV_PAR03 + "' AND '" + MV_PAR05 + "'"
        EndIf 
    EndIf 
    If !Empty(MV_PAR06) .Or. !Empty(MV_PAR07)
        cQuery  += " AND SE1.E1_EMISSAO BETWEEN '"  + DTOS(MV_PAR06) + "' AND '" + DTOS(MV_PAR07) + "'"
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
            If !("|"+aStruct[nI,1]+"|" $ "|E1_FILIAL|E1_RECNO|E1_OK|")
                aAdd(aHeader,{cTitulo,aStruct[nI,1],aStruct[nI,2],aStruct[nI,3],aStruct[nI,4],cPictur})
            EndIf
		Next
        
		//Cria a Tabela Temporaria do Browse
		oTable:=FWTemporaryTable():New(cTable, aStruct)
        oTable:AddIndex("1", {"E1_FILORIG","E1_PREFIXO","E1_NUM","E1_PARCELA"})
        oTable:AddIndex("2", {"A1_NOME"})
        oTable:AddIndex("3", {"A1_CGC"})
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


/*/{Protheus.doc} ReembTit
Gera Reembolso dos Titulos selecionados
@type  	Static Function
@author	Plinio Ribeiro
@since 	12/01/2026
/*/
Static Function ReembTit()

    Local aAreas    As Array
    Local cAlias    As Character
    Local cQuery    As Character
    Local lReemb    As Logical

    Local oFonte    As Object
    Local oDialog   As Object
    Local oPainel   As Object

    Local aStruct   As Array
    Local aFields   As Array
	Local aGDHead 	As Array
	Local aGDCols	As Array

    Local aFilOri   As Array
    Local aFornec   As Array
    Local cFilOri   As Character
    Local cFornec   As Character
    Local dDatVen   As Date

    Local nI        As Numeric

    Private aGDData As Array
    Private oGDData As Object
    Private oTotSE1 As Object
    Private nTotSE1 As Numeric
    Private nColVal As Numeric
    Private nColSal As Numeric

    aAreas  := {SA2->(FwGetArea()),FwGetArea()}

    cQuery  := "SELECT "
    cQuery  += "SE1.E1_FILORIG, SE1.E1_PREFIXO, SE1.E1_NUM, SE1.E1_PARCELA, "
    cQuery  += "SE1.E1_TIPO, SE1.E1_SALDO AS E1_REEMB, SE1.E1_SALDO, "
    cQuery  += "TMP.A1_NOME, TMP.A1_CGC, TMP.E1_RECNO, TMP.R_E_C_N_O_ "
    cQuery  += "FROM " + oTable:GetRealName() + " TMP "
    cQuery  += "INNER JOIN " + RetSqlName("SE1") + " SE1 "
    cQuery  += "ON SE1.D_E_L_E_T_ = ? AND SE1.R_E_C_N_O_ = TMP.E1_RECNO AND SE1.E1_SALDO > ? "
    cQuery  += "WHERE TMP.D_E_L_E_T_ = ? AND TMP.E1_OK <> ? "
    cQuery  += "ORDER BY SE1.E1_FILORIG, SE1.E1_PREFIXO, SE1.E1_NUM, SE1.E1_PARCELA, SE1.E1_TIPO"

    cAlias  := MPSysOpenQuery(ChangeQuery(cQuery),,,,{' ','0',' ','  '})

    If (lReemb := (cAlias)->(!Eof()))

        aGDData := {}
        aGDHead	:= {} 
        aGDCols	:= {}
        aFilOri := {}
        aFornec := {}
        nTotSE1 := 0

        //Estrutura da Query
        aStruct := (cAlias)->(DBStruct())

        //Criacao do HEADER para o MsNewGDDataos
        For nI := 1 To Len(aStruct)
            If !("|"+AllTrim(aStruct[nI,1])+"|" $ "|A1_CGC|E1_RECNO|R_E_C_N_O_|")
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

        //Ajusta o Campo E1_REEMB
        If (nColVal := aScan(aGDHead,{|x| x[2] == "E1_REEMB"})) > 0
            aGDHead[nColVal][01] := "Valor"             //Descricao
            aGDHead[nColVal][03] := "@E 999,999,999.99" //Formato
            aGDHead[nColVal][04] := 14                  //Tamanho
            aGDHead[nColVal][05] := 02                  //Decimais
            aGDHead[nColVal][06] := "U_F0251611()"      //Validacao
        EndIf

        //Ajusta o Campo E1_SALDO
        If (nColSal := aScan(aGDHead,{|x| x[2] == "E1_SALDO"})) > 0
            aGDHead[nColSal][03] := "@E 999,999,999.99" //Formato
            aGDHead[nColSal][04] := 14                  //Tamanho
            aGDHead[nColSal][05] := 02                  //Decimais
        EndIf

        SA2->(DbSetOrder(3)) //A2_FILIAL+A2_CGC
        
        While (cAlias)->(!Eof())

            SE1->(DbGoTo((cAlias)->E1_RECNO))

            //Filiais Orgigem
            If aScan(aFilOri,SE1->E1_FILORIG) == 0
                aAdd(aFilOri,SE1->E1_FILORIG)
            EndIf

            //Lista de Fornecedor(es)
            cFornec := (cAlias)->(AllTrim(A1_CGC) + " - " + A1_NOME) + " " +  IIf(SA2->(DbSeek(xFilial("SA2")+(cAlias)->A1_CGC)),"(Sim)","(Não)")
            If aScan(aFornec,cFornec) == 0
                aAdd(aFornec,cFornec)
            EndIf

            //Colunas do MsGDDataos
            aFields	:= {}
            For nI := 1 To Len(aGDHead)
                aAdd(aFields,(cAlias)->&(aGDHead[nI][2]))
            Next
            aAdd(aFields,.F.)
            aAdd(aGDCols,aFields)

            //Registros das Tabelas SE1 e Temporaria
            aAdd(aGDData,{(cAlias)->E1_RECNO,(cAlias)->R_E_C_N_O_,0,"","",""})

            //Total do Reembolso
            nTotSE1 += SE1->E1_SALDO

            (cAlias)->(DbSkip())

        End

    EndIf

    (cAlias)->(DbCloseArea())

    If !lReemb

        MsgAlert("Não existem Títulos marcados para Reembolso")

    Else

        oFonte  := TFont():New('Arial',,-12,,.F.)

        aFilOri := aSort(aFilOri)
        aFornec := aSort(aFornec)

        dDatVen := IIf(Left(Time(),5) <= "12:00", Date()+1, Date()+2)
        cFilOri := aFilOri[1]
        cFornec := aFornec[1]

        While lReemb

            oDialog:=FWDialogModal():New()

            oDialog:SetTitle("Geração do Reembolso")
            oDialog:SetSubTitle("Títulos selecionados no Contas a Receber")
            oDialog:SetSize(155,310) 
            
            oDialog:SetCloseBlock({||lReemb:=.F.,oDialog:DeActivate()})
            oDialog:CreateDialog()

            oDialog:addButtons({{,"Confirmar"   ,{||lReemb:=.T.,oDialog:DeActivate()},,,.T.,.T.}})
            oDialog:addButtons({{,"Cancelar"    ,{||lReemb:=.F.,oDialog:DeActivate()},,,.T.,.T.}})

            oPainel:=oDialog:GetPanelMain()

            oGDData:=MsNewGetDados():New(  	0,							;	//nTop
                                            10,							;	//nLeft
                                            56,	                        ;   //nBottom
                                            300,	                    ;   //nRight
                                            GD_UPDATE,					;	//nStyle
                                            "AllwaysTrue",				;	//cLinhaOk
                                            "AllwaysTrue",				;	//cTudoOk
                                            "AllwaysTrue",				;	//cIniCpos
                                            {"E1_REEMB"},				;	//aAlter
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

            oGDData:SetEditLine(.T.)
            oGDData:SetArray(aGDCols)
            oGDData:oBrowse:Refresh()

            @ 063, 010 SAY "Filial Origem"          SIZE 035, 007 OF oPainel PIXEL FONT oFonte
            @ 061, 050 COMBOBOX cFilOri             SIZE 055, 012 OF oPainel PIXEL FONT oFonte ITEMS aFilOri

            @ 063, 115 SAY "Vencimento"             SIZE 035, 007 OF oPainel PIXEL FONT oFonte 
            @ 061, 155 MSGET dDatVen                SIZE 055, 009 OF oPainel PIXEL FONT oFonte HASBUTTON VALID dDatVen >= IIf(Left(Time(),5) <= "12:00", Date()+1, Date()+2)

            @ 063, 225 SAY "Total"                  SIZE 035, 007 OF oPainel PIXEL FONT oFonte 
            @ 061, 245 MSGET oTotSE1 VAR nTotSE1    SIZE 055, 009 OF oPainel PIXEL FONT oFonte WHEN .F. PICTURE GetSX3Cache("L1_VLRTOT", "X3_PICTURE")

            @ 080, 010 SAY "Fornecedor"             SIZE 035, 007 OF oPainel PIXEL FONT oFonte
            @ 078, 050 COMBOBOX cFornec             SIZE 250, 012 OF oPainel PIXEL FONT oFonte ITEMS aFornec
            @ 090, 055 SAY "Cadastrado (Sim/Não)"   SIZE 060, 007 OF oPainel PIXEL FONT oFonte COLOR CLR_BLUE

            oDialog:Activate()
            
            If lReemb
                If !(lReemb := !MsgYesNo("Confirma geração do Reembolso?"+CRLF+CRLF+cValToChar(Len(aGDData))+" Título(s) selecionado(s)"))
                    For nI := 1 To Len(aGDData)
                        aGDData[nI][03] := oGDData:aCols[nI][nColVal]   //Valor
                        aGDData[nI][04] := oGDData:aCols[nI][02]        //Prefixo
                        aGDData[nI][05] := oGDData:aCols[nI][03]        //Numero
                        aGDData[nI][06] := oGDData:aCols[nI][04]        //Parcela
                    Next
                    FwMsgRun(,{|oSay|Confirma(oSay,cFilOri,cFornec,dDatVen)},"Processando Reembolso","Aguarde...")
                EndIf
            EndIf

        End

    EndIf
    
    aEval(aAreas, {|x| FwRestArea(x)})

Return


/*/{Protheus.doc} Confirma
Confirmacao para Geracao do Reembolso
@type  	Static Function
@author	Plinio Ribeiro
@since 	15/01/2026
@params cFilOri ,Character  ,Filial Origem
        cFornec ,Character  ,Fornecedor
        dDatVen ,Date       ,Data de Vencimento
/*/
Static Function Confirma(oSay,cFilOri,cFornec,dDatVen)

    Local aAreas    As Array
    Local aDados    As Array
    Local aRegA2    As Array
    Local cAlias    As Character
    Local cTable    As Character
    Local cQuery    As Character
    Local cError    As Character

    Local cCdFor    As Character
    Local cLjFor    As Character
    Local cChave    As Character
    Local cReemb    As Character
    Local cMotBx    As Character
    Local cNrPar    As Character
    Local cNatur    As Character
    Local cPrefi    As Character
    Local cTpTit    As Character
    Local cHist1    As Character
    Local cHist2    As Character
    
    Local lAtivo    As Logical
    Local nBaixa    As Numeric
    Local nI        As Numeric

	//Variáveis de controle do ExecAuto
	Private lMSHelpAuto    	:= .T.
	Private lAutoErrNoFile 	:= .T.
	Private lMsErroAuto    	:= .F.

    aAreas  := {F7G->(FwGetArea()),SA2->(FwGetArea()),SA1->(FwGetArea()),SE1->(FwGetArea()),SE5->(FwGetArea()),FwGetArea()}

    cError  := ""

    F7G->(DbSetOrder(1)) //F7G_FILIAL+F7G_SIGLA
    If Empty(cMotBx := PadR(AllTrim(SuperGetMV("FS_C025162",.F.,"REB")),GetSX3Cache("F7G_SIGLA",  "X3_TAMANHO")))
        cError  += "Motivo da Baixa invalido, verifique o parametro <b>FS_C025162</b>." + CRLF
    ElseIf F7G->(!DbSeek(xFilial("FG7")+cMotBx))
        cError  += "Motivo da Baixa <b>"+cMotBx+"</b> não encontrado, verifique o parametro <b>FS_C025162</b>." + CRLF
    EndIf

    If Empty(cPrefi := PadR(AllTrim(SuperGetMV("FS_C025163",.F.,"REE")),GetSX3Cache("E2_PREFIXO", "X3_TAMANHO")))
        cError  += "Prefixo inválido, verifique o parametro <b>FS_C025163</b>." + CRLF
    EndIf

    If Empty(cTpTit := PadR(AllTrim(SuperGetMV("FS_C025164",.F.,"DP")),GetSX3Cache("E2_TIPO",    "X3_TAMANHO")))
        cError  += "Tipo do Título inválido, verifique o parametro <b>FS_C025164</b>." + CRLF
    EndIf

    If Empty(cNatur := PadR(AllTrim(SuperGetMV("FS_C025165",.F.,"20105")),GetSX3Cache("E2_NATUREZ", "X3_TAMANHO")))
        cError  += "Natureza Financeira inválida, verifique o parametro <b>FS_C025165</b>." + CRLF
    EndIf

    nBaixa := 0
    For nI := 1 To Len(aGDData)
        nBaixa  += aGDData[nI][03]
    Next

    If nBaixa <> nTotSE1 .Or. nTotSE1 <= 0
        cError  += "Valor total do Reembolso invalido." + CRLF
    EndIf

    If !Empty(cError)
        MsgStop(cError + CRLF + "Entre em contato com o Administrador do Sistema!")
        aEval(aAreas, {|x| FwRestArea(x)})
        Return
    EndIf

    cTable  := oTable:oStruct:cAlias
    cFornec := PadR(Left(cFornec,AT(" - ",cFornec)-1),GetSX3Cache("A1_CGC","X3_TAMANHO"))
    cChave  := ""
    nBaixa  := 0
    lAtivo  := .T.

    BEGIN TRANSACTION

        // 1.INCLUSAO DO FORNECEDOR
        
        SA2->(DbSetOrder(3)) //A2_FILIAL+A2_CGC
        If SA2->(!DbSeek(xFilial("SA2")+cFornec))

            SA1->(DbSetOrder(3)) //A1_FILIAL+A1_CGC
            If SA1->(DbSeek(xFilial("SA1")+cFornec))

                oSay:cCaption := "Incluindo Fornecedor " + IIf(aSelCli[3]=="F","CPF","CNPJ") + ": " + cFornec
                ProcessMessages()

                aDados  :=  {	{"A2_TIPO"	    ,SA1->A1_PESSOA ,Nil},  ;
                                {"A2_CGC"	    ,SA1->A1_CGC    ,Nil},  ;
                                {"A2_NOME"	    ,SA1->A1_NOME   ,Nil},  ;
                                {"A2_NREDUZ"    ,SA1->A1_NREDUZ ,Nil},  ;
                                {"A2_DDD"	    ,SA1->A1_DDD    ,Nil},  ;
                                {"A2_TEL"	    ,SA1->A1_TEL    ,Nil},  ;
                                {"A2_END"	    ,SA1->A1_END    ,Nil},  ;
                                {"A2_BAIRRO"    ,SA1->A1_BAIRRO ,Nil},  ;
                                {"A2_EST"	    ,SA1->A1_EST    ,Nil},  ;
                                {"A2_COD_MUN"   ,SA1->A1_COD_MUN,Nil},  ;
                                {"A2_MUN"	    ,SA1->A1_MUN    ,Nil},  ;
                                {"A2_CEP"	    ,SA1->A1_CEP    ,Nil},  ;
                                {"A2_EMAIL"	    ,SA1->A1_EMAIL  ,Nil},  ;
                                {"A2_INSCR"	    ,SA1->A1_INSCR  ,Nil},  ;
                                {"A2_PAIS"	    ,SA1->A1_PAIS   ,Nil},  ;
                                {"A2_CODPAIS"   ,SA1->A1_CODPAIS,Nil},  ;
                                {"A2_CONTRIB"   ,SA1->A1_CONTRIB,Nil},  ;
                                {"A2_INSCRM"    ,SA1->A1_INSCR  ,Nil},  ;
                                {"A2_MSBLQL"    ,"1"            ,Nil}   }

                //Codigo e Loja do Fornecedor
                cLjFor  := "00"
                If aSelCli[3] == "J" .And. SA2->(DbSeek(xFilial("SA2")+Left(cFornec,8)))
                    cCdFor  := SA2->A2_COD
                    SA2->(DbSetOrder(1)) //A2_FILIAL+A2_COD+A2_LOJA
                    SA2->(DbSeek(xFilial("SA2")+cCdFor))
                    While SA2->(!Eof()) .And. SA2->(A2_FILIAL+A2_COD) == xFilial("SA2")+cCdFor
                        cLjFor  := SA2->A2_LOJA
                        SA2->(DbSkip())
                    End
                Else
                    cCdFor  := U_F0113410("SA2")
                EndIf

                aAdd(aDados ,{"A2_COD"  ,cCdFor         ,Nil})
                aAdd(aDados ,{"A2_LOJA" ,Soma1(cLjFor)  ,Nil})

                //Ajusta o tamanho dos campos originados na SA1
                For nI := 1 To Len(aDados)
                    If GetSX3Cache(aDados[nI][01],"X3_TIPO") == "C"
                        aDados[nI][02] := PadR(aDados[nI][02],GetSX3Cache(aDados[nI][01],"X3_TAMANHO"))
                    EndIf
                Next

                //Fornecedor Modelo para preenchimento dos demais campos
                If !Empty(cChave := SuperGetMV("FS_C025166",.F.,""))
                    For nI := 1 To Len(cChave)
                        If SubStr(cChave, nI, 1) $ "|/;,-#"
                            Exit
                        EndIf
                    Next
                    aRegA2 := StrToKarr(cChave,SubStr(cChave,nI,1))
                    If Len(aRegA2) > 1
                        aRegA2[1] := PadR(aRegA2[1],GetSX3Cache("A2_COD","X3_TAMANHO"))
                        aRegA2[2] := PadR(aRegA2[2],GetSX3Cache("A2_LOJA","X3_TAMANHO"))
                        SA2->(DbSetOrder(1)) //A2_FILIAL+A2_COD+A2_LOJA
                        If SA2->(DbSeek(xFilial("SA2")+aRegA2[1]+aRegA2[2]))
                            aRegA2 := FWSX3Util():GetAllFields("SA2",.F.)
                            For nI := 1 To Len(aRegA2)
                                aRegA2[nI] := AllTrim(aRegA2[nI])
                                If !("|"+aRegA2[nI]+"|" $ "|A2_FILIAL|A2_COD|A2_LOJA|A2_CGC|A2_USERLGI|A2_USERLGA|A2_BLQCSC|A2_BLQFIN|A2_BLQFIS|A2_BLQCMP|")
                                    If !Empty(SA2->&(aRegA2[nI])) .And. aScan(aDados,{|x| x[01] == aRegA2[nI]}) == 0
                                        aAdd(aDados,{aRegA2[nI],SA2->&(aRegA2[nI]),"Nil"})
                                    EndIf
                                EndIf
                            Next
                        EndIf
                    EndIf
                EndIf

                //Codigo da Conta Contabil
                If !Empty(cChave := SuperGetMV("ZZ_CONFORN",.F.,""))
                    If (nI := aScan(aDados,{|x| x[01] == "A2_CONTA"})) == 0
                        aAdd(aDados,{"A2_CONTA",cChave,"Nil"})
                    ElseIf Empty(aDados[nI][02])
                        aDados[nI][02] := cChave
                    EndIf
                EndIf

                //Codigo Natureza Financeira
                If !Empty(cChave := SuperGetMV("ZZ_NATFORN",.F.,""))
                    If (nI := aScan(aDados,{|x| x[01] == "A2_NATUREZ"})) == 0
                        aAdd(aDados,{"A2_NATUREZ",cChave,"Nil"})
                    ElseIf Empty(aDados[nI][02])
                        aDados[nI][02] := cChave
                    EndIf
                EndIf

                cChave  := ""

                aDados  := FWVetByDic(aDados,"SA2")

                lMSHelpAuto    	:= .T.
                lAutoErrNoFile 	:= .T.
                lMsErroAuto		:= .F.

                MSExecAuto({|x,y|Mata020(x,y)},aDados,3)

                If lMsErroAuto
                    aDados := GetAutoGRLog()
                    For nI := 1 To Len(aDados)
                        cError += aDados[nI] + CRLF
                    Next			
                    fErase(NomeAutoLog())
                EndIf
            
            Else
                
                cError += "Cliente não encontrado, falha inclusão do Fornecedor " + IIf(aSelCli[3]=="F","CPF","CNPJ") + ": " + cFornec + CRLF
            
            EndIf

        EndIf

        // 2.GERACAO DO REEMBOLSO NO CONTAS A PAGAR

        If Empty(cError) 

            SA2->(DbSetOrder(3)) //A2_FILIAL+A2_CGC
            If SA2->(DbSeek(xFilial("SA2")+cFornec))

                If !(lAtivo := SA2->A2_MSBLQL <> "1")
                    RecLock("SA2",.F.)
                    SA2->A2_MSBLQL  := "2"
                    SA2->(MsUnLock())
                EndIf

                cHist1  := ""

                For nI := 1 To Len(aGDData)

                    SE1->(DbGoTo(aGDData[nI][01]))

                    If SE1->(Eof()) .Or. SE1->(Deleted()) .Or. SE1->E1_SALDO <= 0
                        cError += "Título inválido - PREF:"+aGDData[nI][04]+" NUM:"+aGDData[nI][05]+" PARC:"+aGDData[nI][06] + CRLF
                    Else
                        (cTable)->(DbGoTo(aGDData[nI][02]))
                        If (cTable)->(Eof()) .Or. (cTable)->(Deleted())
                            cError += "Título inválido - PREF:"+aGDData[nI][04]+" NUM:"+aGDData[nI][05]+" PARC:"+aGDData[nI][06] + CRLF
                        EndIf
                    EndIf

                    If Empty(cError)
                        cHist1 += SE1->(E1_CLIENTE+"/"+E1_LOJA+"-"+E1_NUM+"/"+E1_PARCELA)+";"
                    EndIf 

                Next

                If Empty(cError)

                    aDados  := {xFilial("SE2"),SA2->A2_COD,SA2->A2_LOJA,'1'}
                    
                	cQuery  := "SELECT NVL(MAX(E2_NUM), '" + StrZero(0,GetSX3Cache("E2_NUM","X3_TAMANHO")) + "') AS NUMERO "
			        cQuery  += "FROM " + RetSqlName("SE2") + " WHERE E2_FILIAL = ? AND E2_FORNECE = ? AND E2_LOJA = ? AND E2_XIDREE = ?"

                    cAlias  := MPSysOpenQuery(ChangeQuery(cQuery),,,,aDados)

			        cReemb  := StrZero(Val(Soma1(AllTrim((cAlias)->NUMERO))),GetSX3Cache("E2_NUM","X3_TAMANHO"))

			        (cAlias)->(DbCloseArea())

                    oSay:cCaption := "Gerando Rembolso - Título Nro: " + cReemb
                    ProcessMessages()

                    cNrPar	:= AllTrim(SuperGetMV("MV_1DUP",.F.,"1"))
                    If !("A" $ cNrPar)
                        cNrPar  := StrZero(1,GetSX3Cache("E2_PARCELA","X3_TAMANHO"))
                    EndIf

                    cPrefi  := PadR(AllTrim(SuperGetMV("FS_C025163",.F.,"REE")  ),GetSX3Cache("E2_PREFIXO", "X3_TAMANHO"))
                    cTpTit  := PadR(AllTrim(SuperGetMV("FS_C025164",.F.,"DP")   ),GetSX3Cache("E2_TIPO",    "X3_TAMANHO"))
                    cNatur  := PadR(AllTrim(SuperGetMV("FS_C025165",.F.,"20105")),GetSX3Cache("E2_NATUREZ", "X3_TAMANHO"))

                    cChave  := xFilial("SE2")+"|"+cPrefi+"|"+cReemb+"|"+cNrPar+"|"+cTpTit+"|"+SA2->A2_COD+"|"+SA2->A2_LOJA

                    If !Empty(cHist1)
                        cHist1  := "DEV.CLIENTE:" + Left(cHist1,Len(cHist1)-1)
                    EndIf

                    cHist2  := SubStr(cHist1,81)
                    If !Empty(cHist2)
                        If Left(cHist2,1) == ";"
                            cHist2  := SubStr(cHist2,2)
                        EndIf
                        cHist2  := "COMPLEMENTO HISTORICO - DEV.CLIENTE:" + CRLF + cHist2 + CRLF
                    EndIf

                    aDados  :=  {   {"E2_FILIAL"    ,xFilial("SE2")     ,Nil},;
                                    {"E2_PREFIXO"   ,cPrefi             ,Nil},;
                                    {"E2_NUM"       ,cReemb             ,Nil},;
                                    {"E2_PARCELA"   ,cNrPar             ,Nil},;
                                    {"E2_TIPO"      ,cTpTit             ,Nil},;
                                    {"E2_FORNECE"   ,SA2->A2_COD        ,Nil},;
                                    {"E2_LOJA"      ,SA2->A2_LOJA       ,Nil},;
                                    {"E2_NOMFOR"    ,SA2->A2_NREDUZ     ,Nil},;
                                    {"E2_NATUREZ"   ,cNatur             ,Nil},;
                                    {"E2_EMISSAO"   ,Date()             ,Nil},;
                                    {"E2_VENCTO"    ,dDatVen            ,Nil},;
                                    {"E2_VENCREA"   ,DataValida(dDatVen),Nil},;
                                    {"E2_VALOR"     ,nTotSE1            ,Nil},;
                                    {"E2_HIST"      ,cHist1             ,Nil},;
                                    {"E2_XOBSJUT"   ,cHist2             ,Nil},;
                                    {"E2_XREEMB"    ,cChave             ,Nil},;
                                    {"E2_XIDREE"    ,"1"                ,Nil}   }

                    aDados  :=  FWVetByDic(aDados,"SE2")

                    lMSHelpAuto    	:= .T.
                    lAutoErrNoFile 	:= .T.
                    lMsErroAuto		:= .F.

                    MSExecAuto({|x,y|Fina050(x,y)},aDados,3)

                    If lMsErroAuto
                        aDados := GetAutoGRLog()
                        For nI := 1 To Len(aDados)
                            cError += aDados[nI] + CRLF
                        Next			
                        fErase(NomeAutoLog())
                    EndIf

                EndIf
            
            Else

                cError += "Fornecedor não encontrado - " + IIf(aSelCli[3]=="F","CPF","CNPJ") + ": " + cFornec + CRLF
            
            EndIf

        EndIf

        // 3.BAIXA DO(S) TITULOS(S) A RECEBER

        If Empty(cError)

            For nI := 1 To Len(aGDData)

                oSay:cCaption := "Baixando Título(s): " + cValToChar(nI) + "/" + cValToChar(Len(aGDData))
                ProcessMessages()

                SE1->(DbGoTo(aGDData[nI][01]))
                
                If SE1->(Eof()) .Or. SE1->(Deleted()) .Or. SE1->E1_SALDO <= 0
                    cError += "Título inválido - PREF:"+aGDData[nI][04]+" NUM:"+aGDData[nI][05]+" PARC:"+aGDData[nI][06] + CRLF
                Else
                    (cTable)->(DbGoTo(aGDData[nI][02]))
                    If (cTable)->(Eof()) .Or. (cTable)->(Deleted())
                        cError += "Título inválido - PREF:"+aGDData[nI][04]+" NUM:"+aGDData[nI][04]+" PARC:"+aGDData[nI][06] + CRLF
                    EndIf
                EndIf

                If Empty(cError)

                    cHist1  := "BAIXA REEMBOLSO - TITULO: " + cReemb

                    aDados  :=  {   {"E1_FILIAL"    ,SE1->E1_FILIAL     ,Nil    },;
                                    {"E1_PREFIXO"   ,SE1->E1_PREFIXO    ,Nil    },;
                                    {"E1_NUM"       ,SE1->E1_NUM        ,Nil    },;
                                    {"E1_PARCELA"   ,SE1->E1_PARCELA    ,Nil    },;
                                    {"E1_TIPO"      ,SE1->E1_TIPO       ,Nil    },;
                                    {"AUTMOTBX"     ,cMotBx             ,Nil    },;
                                    {"AUTDTBAIXA"   ,dDataBase          ,Nil    },;
                                    {"AUTDTCREDITO" ,dDataBase          ,Nil    },;
                                    {"AUTHIST"      ,cHist1             ,Nil    },;
                                    {"AUTJUROS"     ,0                  ,Nil,.T.},;
                                    {"AUTVALREC"    ,aGDData[nI][03]    ,Nil    }   }

                    lMSHelpAuto    	:= .T.
                    lAutoErrNoFile 	:= .T.
                    lMsErroAuto		:= .F.
                    
                    MSExecAuto({|x,y|Fina070(x,y)},aDados,3)

                    If lMsErroAuto
                        aDados := GetAutoGRLog()
                        For nI := 1 To Len(aDados)
                            cError += aDados[nI] + CRLF
                        Next			
                        fErase(NomeAutoLog())
                    ElseIf !Empty(cChave)
                        SE1->(DbGoTo(aGDData[nI][01]))
                        If  SE5->(E5_FILIAL+E5_PREFIXO+E5_NUMERO+E5_PARCELA+E5_TIPO+E5_CLIFOR+E5_LOJA) == SE1->(E1_FILIAL+E1_PREFIXO+E1_NUM+E1_PARCELA+E1_TIPO+E1_CLIENTE+E1_LOJA) .And. ;
                            SE5->E5_RECPAG == "P" .And. Empty(SE5->E5_SITUACA) .And. AllTrim(SE5->E5_HISTOR) == "BAIXA REEMBOLSO - TITULO: " + AllTrim(cReemb)
                            RecLock("SE5",.F.)
                            SE5->E5_XREEMB  := cChave
                            SE5->(MsUnLock())
                        Else
                            cError += "Baixa não vinculada - Titulo: " + cPrefi + "-" + cReemb + "/" + cNrPar + CRLF
                        EndIf
                        //Atualiza a Tabela Temporaria
                        (cTable)->(DbGoTo(aGDData[nI][02]))
                        RecLock(cTable,.F.)
                        (cTable)->E1_OK := "  "
                        If SE1->E1_SALDO > 0
                            (cTable)->E1_SALDO  := SE1->E1_SALDO
                        Else
                            (cTable)->(DbDelete())
                        EndIf
                        (cTable)->(MsUnLock())
                        nBaixa ++
                    Else
                        cError += "Reembolso não vinculado - Titulo: " + cPrefi + "-" + cReemb + "/" + cNrPar + CRLF
                    EndIf

                EndIf

                If !Empty(cError)
                    Exit
                EndIf

            Next

        EndIf

        If !lAtivo .And. Empty(cError)
            SA2->(DbSetOrder(3)) //A2_FILIAL+A2_CGC
            If SA2->(DbSeek(xFilial("SA2")+cFornec))
                RecLock("SA2",.F.)
                SA2->A2_MSBLQL  := "1"
                SA2->(MsUnLock())
            Else
                cError += "Fornecedor não bloqueado - " + IIf(aSelCli[3]=="F","CPF","CNPJ") + ": " + cFornec + CRLF
            EndIf
        EndIf

        If !Empty(cError)
            DisarmTransaction()
        EndIf

    END TRANSACTION

    aEval(aAreas, {|x| FwRestArea(x)})

    If Empty(cError)
        MsgInfo("Reembolso Nro: <b>" + cReemb + "</b> gerado com Sucesso!" + CRLF + CRLF + "Título(s) Baixado(s): " + cValToChar(nBaixa))
        aSelCli := {"","","",0}
        (cTable)->(DbGoTop())
        oBrowse:GoTop(.T.)
        oBrowse:Refresh(.T.)
    Else
        MsgStop(cError,"ERRO")
    EndIf

Return


/*/{Protheus.doc} fViewSE1
Visualizacao do Titulo a Receber
@type  	Static Function
@author	Plinio Ribeiro
@since 	12/01/2026
/*/
Static Function fViewSE1()

    Local aArea     := SE1->(FwGetArea())
    Local cTable    := oTable:oStruct:cAlias

    Private cCadastro   := "Título a Receber - VISUALIZAR"

    SE1->(DbGoTo((cTable)->E1_RECNO))

    If SE1->(!Eof()) .And. SE1->(!Deleted())
        AxVisual("SE1",(cTable)->E1_RECNO,2)
    EndIf

    FwRestArea(aArea)

Return


/*/{Protheus.doc} F0251611
Valida a edicao do Saldo no MsGDDataos
@type  	User Function
@author	Plinio Ribeiro
@since 	13/02/2026
@return Logical ,TRUE / FALSE 
/*/
User Function F0251611()

    Local lRet  As Logical
    Local nI    As Numeric

    If (lRet := &(ReadVar()) > 0 .And. &(ReadVar()) <= oGDData:aCols[oGDData:nAt][nColSal])
        nTotSE1 := 0
        For nI := 1 To Len(oGDData:aCols)
            nTotSE1 += IIf(nI=oGDData:nAt,&(ReadVar()),oGDData:aCols[nI][nColVal])
        Next
        oTotSE1:Refresh()
    EndIf

Return lRet


/*/{Protheus.doc} MarcaCGC
Marca todos dos registros do mesmo CNPJ/CPF no Browse
@type  	Static Function
@author	Plinio Ribeiro
@since 	07/03/2026
/*/
Static Function MarcaCGC()

    Local cTable    := oTable:oStruct:cAlias 
    Local cMarca    := oBrowse:Mark()
    Local nError    := 0

    If Empty(aSelCli[1])
        aSelCli:= {(cTable)->A1_NOME,(cTable)->A1_CGC,(cTable)->A1_PESSOA,0}
    EndIf 

    If aSelCli[3] == "F"
	    nError := TcSqlExec("UPDATE " + oTable:GetRealName() + " SET E1_OK = '" + cMarca + "' WHERE A1_CGC = '" + aSelCli[2] + "'")
    Else
	    nError := TcSqlExec("UPDATE " + oTable:GetRealName() + " SET E1_OK = '" + cMarca + "' WHERE SUBSTR(A1_CGC,1,8) = '" + SubStr(aSelCli[2],1,8) + "' AND A1_PESSOA = 'J'")
    EndIf

    If nError >= 0
        aSelCli[4] := MpSysExecScalar("SELECT COUNT(E1_OK) NQTDREG FROM " + oTable:GetRealName() + " WHERE D_E_L_E_T_ = ? AND E1_OK = ?", "NQTDREG",{' ',cMarca})
    EndIf

    If aSelCli[4] = 0
        aSelCli:= {"","","",0}
    EndIf

    oBrowse:Goto(oBrowse:At(),.T.)
    oBrowse:Refresh()

Return


/*/{Protheus.doc} Desmarca
Desmarca todos dos registros no Browse
@type  	Static Function
@author	Plinio Ribeiro
@since 	07/03/2026
/*/
Static Function Desmarca()

    If !Empty(aSelCli[1])
	    If TcSqlExec("UPDATE " + oTable:GetRealName() + " SET E1_OK = '  ' WHERE E1_OK = '" + oBrowse:Mark() + "'") >= 0
            aSelCli:= {"","","",0}
            oBrowse:Goto(oBrowse:At(),.T.)
            oBrowse:Refresh()
        EndIf
    EndIf

Return
