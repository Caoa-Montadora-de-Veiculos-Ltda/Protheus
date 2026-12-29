#Include "TOTVS.CH"
#Include "FwMVCDef.ch"


/*/{Protheus.doc} F0229910()
GAP 299 - Transferencia NCC/RA - Compensacao
@type function
@version  
@author Plinio Ribeiro
@since  29/01/2026
/*/
User Function F0229910()

    Local aParm 	:= {}
    Local aPerg 	:= {}
    Local lRet      := .F.

    Local aDialog   As Array
    Local aHeader   As Array
    Local cPnlSE1   As Character
    Local cPnlNCC   As Character
    Local cFunBkp   As Character

    Local oDialog   As Object
    Local oScreen   As Object
    Local oPlnSE1   As Object
    Local oPlnNCC   As Object

	Private oBrwSE1 As Object
	Private oBrwNCC As Object
	Private oTabSE1 As Object
	Private oTabNCC As Object

    Private aMV_PAR As Array

    aAdd(aParm, Space(GetSX3Cache("A1_COD" ,"X3_TAMANHO")))
    aAdd(aParm, Space(GetSX3Cache("A1_LOJA","X3_TAMANHO")))
    aAdd(aParm, Space(GetSX3Cache("A1_COD" ,"X3_TAMANHO")))
    aAdd(aParm, Space(GetSX3Cache("A1_LOJA","X3_TAMANHO")))
    aAdd(aParm, CTOD("//"))
    aAdd(aParm, CTOD("//"))

    aAdd(aPerg,{1,"Cliente a Compensar" , aParm[01] ,"" ,"" ,"SA1"  ,"" , 0 ,.T.})  //MV_PAR01
    aAdd(aPerg,{1,"Loja a Compensar"    , aParm[02] ,"" ,"" ,""     ,"" , 0 ,.T.})  //MV_PAR02
    aAdd(aPerg,{1,"Cliente NCC/RA"      , aParm[03] ,"" ,"" ,"SA1"  ,"" , 0 ,.T.})  //MV_PAR03
    aAdd(aPerg,{1,"Loja NCC/RA"         , aParm[04] ,"" ,"" ,""     ,"" , 0 ,.F.})  //MV_PAR04
    aAdd(aPerg,{1,"Emissão De"          , aParm[05] ,"" ,"" ,""     ,"" ,50 ,.F.})  //MV_PAR05
    aAdd(aPerg,{1,"Emissão Até"         , aParm[06] ,"" ,"" ,""     ,"" ,50 ,.F.})  //MV_PAR06

    While !lRet
        If ParamBox(aPerg,"Filtros",@aParm,,,,,,,.F.,.F.)
            FWMsgRun(,{||lRet:=CriaTemp(@aHeader)}, "Selecionando registros para exibição", "Aguarde...")
        Else
            Exit
        EndIf
    End

    If !lRet
        Return
    EndIf

    aMV_PAR := {MV_PAR01,MV_PAR02,MV_PAR03,MV_PAR04,MV_PAR05,MV_PAR06}
    cFunBkp := FunName()

    SetFunName("FINA740")

    aDialog := FWGetDialogSize(oMainWnd) // Array com tamanho da janela.
    oDialog := MSDialog():New(aDialog[1],aDialog[2],aDialog[3],aDialog[4],,,,,nOr(WS_VISIBLE,WS_POPUP),CLR_BLACK,CLR_WHITE,,,.T.,,,,.T.)

    //Divide a tela em dois containers
    oScreen := FWFormContainer():New(oDialog)
    cPnlSE1 := oScreen:CreateHorizontalBox(50)
    cPnlNCC := oScreen:CreateHorizontalBox(50)
    oScreen:Activate(oDialog,.F.)

    //Cria os painéis
    oPlnSE1 := oScreen:GetPanel(cPnlSE1)
    oPlnNCC := oScreen:GetPanel(cPnlNCC)

    //Criacao dos Browses
    CriaBrow(@oBrwSE1,oPlnSE1,oTabSE1,aHeader,"Contas a Receber",.T.)
    CriaBrow(@oBrwNCC,oPlnNCC,oTabNCC,aHeader,"Titulos NCC/RA",.F.)

    oDialog:Activate()

    SetFunName(cFunBkp)

    If Select(oTabSE1:oStruct:cAlias) > 0
        (oTabSE1:oStruct:cAlias)->(DbCloseArea())
    EndIf
    oTabSE1:Delete()

    If Select(oTabNCC:oStruct:cAlias) > 0
        (oTabNCC:oStruct:cAlias)->(DbCloseArea())
    EndIf
    oTabNCC:Delete()

Return


/*/{Protheus.doc} CriaTemp
Cria Tabelas Temporarias
@type  	Static Function
@author	Plinio Ribeiro
@since 	29/01/2026
@params aHeader ,Array      ,Campos da Tabela Temporaria
@return lRet    ,Logical    ,TRUE/FALSE
/*/
Static Function CriaTemp(aHeader)

    Local aAreas    As Array
	Local aStruct  	As Array
	Local aStrFld	As Array
    Local cQuery    As Character
    Local cWhere    As Character
    Local cTable    As Character
	Local cTitulo	As Character
	Local cPictur	As Character
    Local cInsert   As Character
	Local lRet		As Logical
    Local nTab      As Numeric
	Local nI		As Numeric

    Local oTable    As Object

    aAreas  := {SA1->(FwGetArea()),FwGetArea()}

    cWhere  := AllTrim(SuperGetMV("ES_TIPOSCR",.F.,""))

    //Formata os parametros para utilizar na instrução SQL
    If Right(cWhere, 1) $ "|/;,-#"
        cWhere := Left(cWhere,Len(cWhere)-1)
    EndIf
    If !Empty(cWhere)
        For nI := 1 To Len(cWhere)
            If SubStr(cWhere, nI, 1) $ "|/;,-#"
                Exit
            EndIf
        Next
        cWhere  := FormatIn(cWhere, SubStr(cWhere, nI, 1))
    EndIf

    For nTab := 1 To 2

        //Executa a Query da Tabela Temporária
        cQuery  := "SELECT SE1.E1_FILIAL, SE1.E1_PREFIXO, SE1.E1_NUM, SE1.E1_PARCELA, SE1.E1_TIPO, "
        cQuery  += "SE1.E1_CLIENTE, SE1.E1_LOJA, SA1.A1_NOME, SE1.E1_EMISSAO, SE1.E1_VENCREA, "
        cQuery  += "SE1.E1_VALOR, SE1.E1_SALDO, SE1.E1_XCODRAZ, SE1.E1_XTPSAP, SE1.E1_XFORMA, "
        cQuery  += "SE1.E1_XNUMATR, SE1.E1_XREFER, SE1.E1_NUMBOR, SE1.R_E_C_N_O_ AS E1_RECNO, '  ' AS E1_OK "
        cQuery  += "FROM " + RetSqlName("SE1") + " SE1 "
        cQuery  += "INNER JOIN " + RetSqlName("SA1") + " SA1 "
        cQuery  += "ON SA1.D_E_L_E_T_ = ' ' AND SA1.A1_FILIAL = '" + xFilial("SA1") + "' "
        cQuery  += "AND SA1.A1_COD = SE1.E1_CLIENTE AND SA1.A1_LOJA = SE1.E1_LOJA "
        cQuery  += "WHERE SE1.D_E_L_E_T_ = ' ' AND SE1.E1_FILIAL = '" + xFilial("SE1") + "' "
        cQuery  += "AND SE1.E1_SALDO > 0"
        //Filtros selecionados pelo usuario
        If nTab == 1 
            cQuery  += " AND SE1.E1_CLIENTE = '" + MV_PAR01 + "' AND SE1.E1_LOJA = '" + MV_PAR02 + "'"
            cQuery  += " AND SE1.E1_TIPO NOT IN ('NCC','RA') AND (SE1.E1_TIPO = 'NF' OR SE1.E1_XCODRAZ = 'F')"
        Else
            SA1->(DbSetOrder(1)) //A1_FILIAL+A1_COD+A1_LOJA
            If Empty(MV_PAR04) .And. SA1->(DbSeek(xFilial("SA1")+MV_PAR03)) .And. SA1->A1_PESSOA == "J"
                cQuery  += "AND SA1.A1_CGC LIKE '" + Left(AllTrim(SA1->A1_CGC),8) + "%' "
            Else
                cQuery  += " AND SE1.E1_CLIENTE = '" + MV_PAR03 + "'"
                If !Empty(MV_PAR04)
                    cQuery  += " AND SE1.E1_LOJA = '" + MV_PAR04 + "'"
                EndIf
            EndIf
            cQuery  += " AND SE1.E1_TIPO IN ('NCC','RA')"
        EndIf
        If !Empty(MV_PAR05) .Or. !Empty(MV_PAR06)
            cQuery  += " AND SE1.E1_EMISSAO BETWEEN '" + DTOS(MV_PAR05) + "' AND '" + DTOS(MV_PAR06) + "'"
        EndIf
        If !Empty(cWhere)
            cQuery  += " AND SE1.E1_XFORMA NOT IN " + cWhere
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
            oTable:AddIndex("1", {"E1_PREFIXO","E1_NUM","E1_PARCELA","E1_TIPO"})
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

        If !lRet
            Exit
        EndIf

        If nTab =1
            oTabSE1 := oTable
        Else
            oTabNCC := oTable
        EndIf

    Next

    aEval(aAreas, {|x| FwRestArea(x)})

Return lRet


/*/{Protheus.doc} CriaBrow
Criacao dos Browses da rotina
@type  	Static Function
@author	Plinio Ribeiro
@since 	29/01/2026
@params oBrowse ,Object     ,Browse    
        oPanel  ,Object     ,Painel do Browse
        oTable  ,Object     ,Tabela Temporaria
        aHeader ,Array      ,Campos da Tabela Temporaria
        cTitle  ,Character  ,Descricao do Browse
        lButton ,Logical    ,TRUE = Adiciona botao no Browse
/*/
Static Function CriaBrow(oBrowse,oPanel,oTable,aHeader,cTitle,lButton)

    Local aFields   As Array
    Local aOption   As Array
    Local cOption   As Character
    Local oFilter   As Object
    Local nI        As Numeric

    oBrowse:=FWMarkBrowse():New()
    oBrowse:SetOwner(oPanel)
    oBrowse:SetDescription(cTitle)
    oBrowse:SetAlias(oTable:oStruct:cAlias)
    oBrowse:SetFields(aHeader)
    oBrowse:SetSeek(.T.,CriaSeek(oTable,aHeader))
    oBrowse:SetSeeAll(.T.)
    oBrowse:SetTemporary(.T.)
    oBrowse:SetSemaphore(.T.)
    oBrowse:SetIgnoreARotina(.T.)
    oBrowse:SetMenuDef("")
    oBrowse:SetMainProc("F0229910")
    oBrowse:SetFieldMark("E1_OK")
    oBrowse:SetLocate()
    oBrowse:DisableConfig()
    oBrowse:DisableSaveConfig() 
    oBrowse:DisableReport()
    oBrowse:DisableDetails()
    oBrowse:ForceQuitButton()

    oBrowse:SetAfterMark({||ValidMrk(oBrowse)})

    If lButton
        oBrowse:AddButton("Transf. NCC/RA"  ,{||Transfer()},,3)
        oBrowse:AddButton("Compensar"       ,{||Compensa()},,4) 
    EndIf

    oBrowse:AddLegend("E1_SALDO = E1_VALOR" ,"BR_VERDE"     ,"Titulo em aberto")
    oBrowse:AddLegend("E1_SALDO = 0"        ,"BR_VERMELHO"  ,"Titulo baixado")
    oBrowse:AddLegend("E1_SALDO < E1_VALOR" ,"BR_LARANJA"   ,"Titulo baixado parcialmente")

    oBrowse:oBrowse:nFontBody  := 09
    oBrowse:oBrowse:nRowHeight := 20

    oBrowse:Activate()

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

Return


/*/{Protheus.doc} CriaSeek
Cria o array para utilizar no SofSeek do Browse
@type  	Static Function
@author	Plinio Ribeiro
@since 	05/02/2026
@params oTable  ,Object ,Tabela Temporaria
        aHeader ,Array  ,Detalhes do Campos do Browse
@return aSeek   ,Array  ,Estrutura dos Indices para pesquisa no Browse
/*/
Static Function CriaSeek(oTable,aHeader)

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


/*/{Protheus.doc} ValidMrk
Validacao da marcacao do Browse
@type  	Static Function
@author	Plinio Ribeiro
@since 	03/02/2026
/*/
Static Function ValidMrk(oBrowse)

    Local cTable    := oBrowse:Alias()
    Local cMarca    := oBrowse:Mark()

    If (cTable)->E1_SALDO == 0 .And. (cTable)->E1_OK == cMarca
        RecLock(cTable,.F.)
        (cTable)->E1_OK := "  "
        (cTable)->(MsUnLock())
        MsgAlert("Titulo baixado não pode ser selecionado.")
    EndIf

Return


/*/{Protheus.doc} Transfer
Transferencia de NCC/RA
@type  	Static Function
@author	Plinio Ribeiro
@since 	29/01/2026
/*/
Static Function Transfer()

    Local aAreas    As Array
    Local aRecNCC   As Array
    Local aTabNCC   As Array
    Local aTitulo   As Array

    Local cAlias    As Character
    Local cQuery    As Character
    Local cCliCGC   As Character
    Local cPrefix   As Character
    Local cNumero   As Character
    Local cTipTit   As Character
    Local cParcel   As Character
    Local cNature   As Character
    Local cNroBco   As Character
    Local cNroAge   As Character
    Local cNroCta   As Character
    Local cCodRaz   As Character
    Local cTipSap   As Character
    Local cNumAtr   As Character
    Local cRefere   As Character
    Local cHistor   As Character
    Local cHistBx   As Character
    Local cObserv   As Character
    Local cError    As Character

    Local lInclui   As Logical

    Local nTotNCC   As Numeric
    Local nBaixa    As Numeric
    Local nI        As Numeric

    Local oDialog   As Object
    Local oPainel   As Object
    Local oTFonte   As Object

    Local lRet      := .F.

	//Variáveis de controle do ExecAuto
	Private lMsErroAuto    	:= .F.
	Private lMSHelpAuto    	:= .T.
	Private lAutoErrNoFile 	:= .T.

    aAreas  := {SA1->(FwGetArea()),SA6->(FwGetArea()),SE1->(FwGetArea()),FwGetArea()}

    SA1->(DbSetOrder(1)) //A1_FILIAL+A1_COD+A1_LOJA
    SA6->(DbSetOrder(1)) //A6_FILIAL+A6_COD+A6_AGENCIA+A6_NUMCON

    cCliCGC := ""
    lInclui := aMV_PAR[03]+"|"+AllTrim(aMV_PAR[04]) $ aMV_PAR[01]+"|"+aMV_PAR[02]

    If !lInclui .And. Empty(aMV_PAR[04])
        If SA1->(DbSeek(xFilial("SA1")+aMV_PAR[03])) .And. SA1->A1_PESSOA == "J"
            cCliCGC := Left(AllTrim(SA1->A1_CGC),8)
        EndIf
    EndIf

    If SA1->(DbSeek(xFilial("SA1")+aMV_PAR[01]+aMV_PAR[02]))

        If !lInclui .And. !Empty(cCliCGC)
            lInclui := Left(AllTrim(SA1->A1_CGC),8) == cCliCGC
        EndIf

        cPrefix := Space(GetSX3Cache("E1_PREFIXO","X3_TAMANHO"))
        cTipTit := Space(GetSX3Cache("E1_TIPO"   ,"X3_TAMANHO"))
        cNature := Space(GetSX3Cache("E1_NATUREZ","X3_TAMANHO"))
        cNroBco := Space(GetSX3Cache("E1_PORTADO","X3_TAMANHO"))
        cNroAge := Space(GetSX3Cache("E1_AGEDEP" ,"X3_TAMANHO"))
        cNroCta := Space(GetSX3Cache("E1_CONTA"  ,"X3_TAMANHO"))
        cHistor := Space(GetSX3Cache("E1_HIST"   ,"X3_TAMANHO"))
        cCodRaz := Space(GetSX3Cache("E1_XCODRAZ","X3_TAMANHO"))
        cTipSap := Space(GetSX3Cache("E1_XTPSAP" ,"X3_TAMANHO"))
        cNumAtr := Space(GetSX3Cache("E1_XNUMATR","X3_TAMANHO"))
        cRefere := Space(GetSX3Cache("E1_XREFER" ,"X3_TAMANHO"))

        aRecNCC := {}
        aTabNCC := {}
        nTotNCC := 0
        cError  := ""

        cAlias  := oTabNCC:oStruct:cAlias
        nI      := (cAlias)->(RecNo())

        (cAlias)->(DbGoTop())
        While (cAlias)->(!Eof())

            If !Empty((cAlias)->E1_OK)

                SE1->(DbGoTo((cAlias)->E1_RECNO))

                If SE1->(!Eof()) .And. SE1->(!Deleted()) .And. SE1->E1_SALDO > 0 //.And. (Empty(cTitTip) .Or. cTipTit == SE1->E1_TIPO)

                    If Empty(SE1->E1_NUMBOR)

                        If Empty(cTipTit)
                            cTipTit := SE1->E1_TIPO
                        EndIf

                        If AllTrim(cTipTit) == "RA" .And. Empty(cNroBco+cNroAge+cNroCta)
                            cNroBco := SE1->E1_PORTADO
                            cNroAge := SE1->E1_AGEDEP
                            cNroCta := SE1->E1_CONTA
                        EndIf

                        If SE1->E1_TIPO <> cTipTit
                            cError += AllTrim(SE1->E1_NUM) + "-[" + AllTrim(SE1->E1_TIPO) + "], "
                        ElseIf AllTrim(cTipTit) == "RA" .And. SE1->(E1_PORTADO+E1_AGEDEP+E1_CONTA) <> cNroBco+cNroAge+cNroCta
                            cError += AllTrim(SE1->E1_NUM) + "-[Banco], "
                        Else
                            aAdd(aRecNCC,(cAlias)->E1_RECNO)
                            aAdd(aTabNCC,(cAlias)->(RecNo()))
                            cPrefix := SE1->E1_PREFIXO
                            cNature := SE1->E1_NATUREZ
                            cHistor := SE1->E1_HIST
                            cCodRaz := SE1->E1_XCODRAZ
                            cTipSap := SE1->E1_XTPSAP
                            cNumAtr := SE1->E1_XNUMATR
                            cRefere := SE1->E1_XREFER
                            nTotNCC += SE1->E1_SALDO
                        EndIf

                    Else

                        cError += AllTrim(SE1->E1_NUM) + "-[Bordero], "

                    EndIf

                EndIf

            EndIf

            (cAlias)->(DbSkip())

        End
        (cAlias)->(DbGoTo(nI))

        If !Empty(cError)
            cError  := "<b>Titulo(s) invalido(s):</b>"+CRLF+CRLF+Left(cError,Len(cError)-2)
        ElseIf nTotNCC = 0 .Or. Empty(cTipTit)
            cError  := "Selecione o(s) titulo(s) para Transferencia." 
        EndIf
    
    Else
        cError  := "Código: " + aMV_PAR[01] + " - Loja: " + aMV_PAR[02] + ", cliente não encontrado!"
    EndIf

    If !Empty(cError)
        MsgAlert(cError)
        aEval(aAreas, {|x| FwRestArea(x)})
        Return
    EndIf

    //Geracao do proximo numero do titulo
    aTitulo := {xFilial("SE1"),aMV_PAR[01],aMV_PAR[02],cTipTit}    
    cQuery  := "SELECT NVL(MAX(E1_NUM), '" + StrZero(0,GetSX3Cache("E1_NUM","X3_TAMANHO")) + "') AS NUMERO "
    cQuery  += "FROM " + RetSqlName("SE1") + " WHERE E1_FILIAL = ? AND E1_CLIENTE = ? AND E1_LOJA = ? AND E1_TIPO = ?"
    cAlias  := MPSysOpenQuery(ChangeQuery(cQuery),,,,aTitulo)
    cNumero := PadR(Soma1(AllTrim((cAlias)->NUMERO)),GetSX3Cache("E1_NUM","X3_TAMANHO"))
    (cAlias)->(DbCloseArea())  

    //Parcela do titulo
    cParcel	:= AllTrim(SuperGetMV("MV_1DUP",.F.,"1"))
    If !("A" $ cParcel)
        cParcel := StrZero(1,GetSX3Cache("E1_PARCELA","X3_TAMANHO"))
    EndIf

    oDialog:=FWDialogModal():New()

    oDialog:SetTitle("Transferencia de Titulos a Receber")
    oDialog:SetSubTitle("Informe os dados para inclusão do Titulo")
    oDialog:SetSize(160,320)
    oDialog:CreateDialog()

    oDialog:addButtons({{,"Confirmar"   ,{||lRet:=.T.,oDialog:DeActivate()},,,.T.,.T.}}) 
    oDialog:addButtons({{,"Cancelar"    ,{||lRet:=.F.,oDialog:DeActivate()},,,.T.,.T.}}) 

    oPainel:=oDialog:GetPanelMain()

    oTFonte:=TFont():New('Arial',,-12,,.F.)

    @ 002, 010 SAY "Codigo"         SIZE 050, 007 OF oPainel PIXEL FONT oTFonte 
    @ 000, 050 MSGET SA1->A1_COD    SIZE 040, 009 OF oPainel PIXEL FONT oTFonte WHEN .F.

    @ 002, 120 SAY "Loja"           SIZE 050, 007 OF oPainel PIXEL FONT oTFonte 
    @ 000, 140 MSGET SA1->A1_LOJA   SIZE 020, 009 OF oPainel PIXEL FONT oTFonte WHEN .F.

    @ 002, 205 SAY "Valor Titulo"   SIZE 050, 007 OF oPainel PIXEL FONT oTFonte 
    @ 000, 240 MSGET nTotNCC        SIZE 065, 009 OF oPainel PIXEL FONT oTFonte WHEN .F. PICTURE GetSX3Cache("E1_SALDO","X3_PICTURE")

    @ 019, 010 SAY "Cliente"        SIZE 050, 007 OF oPainel PIXEL FONT oTFonte 
    @ 017, 050 MSGET SA1->A1_NOME   SIZE 250, 009 OF oPainel PIXEL FONT oTFonte WHEN .F.

    @ 036, 010 SAY "Prefixo"        SIZE 050, 007 OF oPainel PIXEL FONT oTFonte 
    @ 034, 050 MSGET cPrefix        SIZE 015, 009 OF oPainel PIXEL FONT oTFonte

    @ 036, 095 SAY "Numero"         SIZE 050, 007 OF oPainel PIXEL FONT oTFonte 
    @ 034, 125 MSGET cNumero        SIZE 050, 009 OF oPainel PIXEL FONT oTFonte

    @ 036, 190 SAY "Parcela"        SIZE 050, 007 OF oPainel PIXEL FONT oTFonte 
    @ 034, 220 MSGET cParcel        SIZE 015, 009 OF oPainel PIXEL FONT oTFonte

    @ 036, 255 SAY "Tipo"           SIZE 050, 007 OF oPainel PIXEL FONT oTFonte 
    @ 034, 275 MSGET cTipTit        SIZE 015, 009 OF oPainel PIXEL FONT oTFonte WHEN .F. //HASBUTTON F3 "05"

    @ 053, 010 SAY "Natureza"       SIZE 050, 007 OF oPainel PIXEL FONT oTFonte 
    @ 051, 050 MSGET cNature        SIZE 060, 009 OF oPainel PIXEL FONT oTFonte VALID EXISTCPO("SED",cNature) HASBUTTON F3 "SED"

    @ 053, 135 SAY "Razão Esp."     SIZE 050, 007 OF oPainel PIXEL FONT oTFonte 
    @ 051, 180 MSGET cCodRaz        SIZE 030, 009 OF oPainel PIXEL FONT oTFonte VALID EXISTCPO("ZZU",cCodRaz) HASBUTTON F3 "ZZU"

    @ 053, 225 SAY "Tip Doc CAOA"   SIZE 050, 007 OF oPainel PIXEL FONT oTFonte 
    @ 051, 275 MSGET cTipSap        SIZE 030, 009 OF oPainel PIXEL FONT oTFonte VALID EXISTCPO("ZE8",cTipSap) HASBUTTON F3 "ZE8"

    @ 070, 010 SAY "Num. atrib."    SIZE 050, 007 OF oPainel PIXEL FONT oTFonte 
    @ 068, 050 MSGET cNumAtr        SIZE 080, 009 OF oPainel PIXEL FONT oTFonte 

    @ 070, 180 SAY "Referencia"     SIZE 050, 007 OF oPainel PIXEL FONT oTFonte 
    @ 068, 220 MSGET cRefere        SIZE 080, 009 OF oPainel PIXEL FONT oTFonte 

    @ 087, 010 SAY "Historico"      SIZE 050, 007 OF oPainel PIXEL FONT oTFonte 
    @ 085, 050 MSGET cHistor        SIZE 250, 009 OF oPainel PIXEL FONT oTFonte 

    oDialog:Activate()                

    If lRet .And. AllTrim(cTipTit) == "RA"
        If !(lRet := SA6->(DbSeek(xFilial("SA6")+cNroBco+cNroAge+cNroCta)))
            MsgAlert("Dados báncarios inválidos!"+CRFL+CRLF+"Verifique as informações no(s) titulo(s) RA.")
        EndIf
    EndIf

    If lRet 

        cAlias  := oTabNCC:oStruct:cAlias
        cError  := ""
        nBaixa  := 0

        BEGIN TRANSACTION

            //Baixa dos Titulos NCC/RA
            cHistBx := "TRANSF. TIT. : "+xFilial("SE1")+"|"+cPrefix+"|"+cNumero+"|"+cParcel+"|"+cTipTit+"|"+SA1->(A1_COD+"|"+A1_LOJA)
            cObserv := "TITULOS TRANSFERIDOS:" + CRLF
            nTotNCC := 0

            For nI := 1 To Len(aRecNCC)

                SE1->(DbGoTo(aRecNCC[nI]))

                If SE1->(!Eof()) .And. SE1->(!Deleted()) .And. SE1->E1_SALDO > 0

                    cObserv += SE1->(E1_FILIAL+"|"+E1_PREFIXO+"|"+E1_NUM+"|"+E1_PARCELA+"|"+E1_TIPO+"|"+E1_CLIENTE+"|"+E1_LOJA) + CRLF
                    nTotNCC += SE1->E1_SALDO

                    aTitulo :=  {   {"E1_FILIAL"    ,SE1->E1_FILIAL     ,Nil    },;
                                    {"E1_PREFIXO"   ,SE1->E1_PREFIXO    ,Nil    },;
                                    {"E1_NUM"       ,SE1->E1_NUM        ,Nil    },;
                                    {"E1_PARCELA"   ,SE1->E1_PARCELA    ,Nil    },;
                                    {"E1_TIPO"      ,SE1->E1_TIPO       ,Nil    },;
                                    {"AUTMOTBX"     ,"DAC"              ,Nil    },;
                                    {"AUTDTBAIXA"   ,dDataBase          ,Nil    },;
                                    {"AUTDTCREDITO" ,dDataBase          ,Nil    },;
                                    {"AUTHIST"      ,cHistBx            ,Nil    },;
                                    {"AUTJUROS"     ,0                  ,Nil,.T.},;
                                    {"AUTVALREC"    ,SE1->E1_SALDO      ,Nil    }   }

                    lMsErroAuto		:= .F.
                    lMSHelpAuto    	:= .T.
                    lAutoErrNoFile 	:= .T.
                    
                    MSExecAuto({|x,y|FINA070(x,y)},aTitulo,3)

                    If !(lRet := !lMsErroAuto)
                        aTitulo := GetAutoGRLog()
                        cError  += "Erro na baixa do Titulo - FINA070" + CRLF
                        For nI := 1 To Len(aTitulo)
                            cError += aTitulo[nI] + CRLF
                        Next			
                        fErase(NomeAutoLog())
                        Exit
                    Else
                        (cAlias)->(DbGoTo(aTabNCC[nI]))
                        RecLock(cAlias,.F.)
                        (cAlias)->E1_OK     := ""
                        (cAlias)->E1_SALDO  := 0
                        (cAlias)->(MsUnLock())
                        nBaixa ++
                    EndIf

                EndIf

            Next

            If nTotNCC = 0
                cError  += "Nenhum Titulo " + AllTrim(cTipTit) + " foi baixado." + CRLF
                lRet    := .F.
            EndIf

            // Inclusao do Titulo no Contas a Receber
            If lRet

                // Gera Titulo a Receber
                aTitulo :=  {   {"E1_FILIAL"    ,xFilial("SE1")             ,Nil},;
                                {"E1_PREFIXO"   ,cPrefix                    ,Nil},;
                                {"E1_NUM"       ,cNumero                    ,Nil},;
                                {"E1_TIPO"      ,cTipTit                    ,Nil},;
                                {"E1_PARCELA"   ,cParcel                    ,Nil},;
                                {"E1_NATUREZ"   ,cNature                    ,Nil},;
                                {"E1_CLIENTE"   ,aMV_PAR[01]                ,Nil},;
                                {"E1_LOJA"      ,aMV_PAR[02]                ,Nil},;
                                {"E1_EMISSAO"   ,dDataBase                  ,Nil},;
                                {"E1_VENCTO"    ,dDataBase                  ,Nil},;
                                {"E1_VENCREA"   ,DataValida(dDataBase,.T.)  ,Nil},;
                                {"E1_VALOR"     ,nTotNCC                    ,Nil},;             
                                {"E1_HIST"      ,cHistor                    ,Nil},;
                                {"E1_XOBSJUT"   ,cObserv                    ,Nil},;
                                {"E1_XTPSAP"    ,cTipSap                    ,Nil},;
                                {"E1_XCODRAZ"   ,cCodRaz                    ,Nil},;
                                {"E1_XREFER"    ,cRefere                    ,Nil},;
                                {"E1_XNUMATR"   ,cNumAtr                    ,Nil}   }

                If AllTrim(cTipTit) == "RA"
                    aAdd(aTitulo, {"CBCOAUTO"   ,cNroBco    ,Nil})
                    aAdd(aTitulo, {"CAGEAUTO"   ,cNroAge    ,Nil})
                    aAdd(aTitulo, {"CCTAAUTO"   ,cNroCta    ,Nil})
                EndIf

                aTitulo := FWVetByDic(aTitulo,"SE1",.F.)

                lMsErroAuto		:= .F.
                lMSHelpAuto    	:= .T.
                lAutoErrNoFile 	:= .T.
                    
                MSExecAuto({|x,y|FINA040(x,y)},aTitulo,3)

                If !(lRet := !lMsErroAuto)
                    aTitulo := GetAutoGRLog()
                    cError  += "Erro na inclusao do titulo - FINA040" + CRLF
                    For nI := 1 To Len(aTitulo)
                        cError += aTitulo[nI] + CRLF
                    Next			
                    fErase(NomeAutoLog())
                ElseIf lInclui
                    aTitulo := (cAlias)->(DBStruct())
                    RecLock(cAlias,.T.)
                    For nI := 1 To Len(aTitulo)
                        If !("|"+aTitulo[nI][01]+"|" $ "|E1_RECNO|E1_OK|") .And. Left(aTitulo[nI][01],3) == "E1_"
                            (cAlias)->&(aTitulo[nI][01]) := SE1->&(aTitulo[nI][01])
                        EndIf 
                    Next
                    (cAlias)->A1_NOME       := SA1->A1_NOME
                    (cAlias)->E1_RECNO      := SE1->(RecNo())
                    (cAlias)->E1_OK         := ""
                    (cAlias)->(MsUnLock())
                EndIf

            EndIf

            If !lRet
                DisarmTransaction()
            EndIf

        END TRANSACTION

        If lRet
            MsgInfo("Transferencia realizada com Sucesso!" + CRLF + CRLF + "Titulo(s) Baixado(s): " + cValToChar(nBaixa))
        Else
            MsgStop("Falha na transferencia do(s) titulo(s)." + CRLF + CRLF + cError, "ERRO") 
        EndIf

        oBrwNCC:Refresh(.T.)

    EndIf 

    aEval(aAreas, {|x| FwRestArea(x)})

Return


/*/{Protheus.doc} Compensa
Compensacao dos Titulos selecionados
@type  	Static Function
@author	Plinio Ribeiro
@since 	29/01/2026
/*/
Static Function Compensa()

    Local aAreas    As Array
    Local aBrowse   As Array
    Local aBrwAux   As Array
    Local aRecSE1   As Array
    Local aRecNCC   As Array
    Local aTabSE1   As Array
    Local aTabNCC   As Array
    Local cAlias    As Character
    Local cMsgErr   As Character
    Local lRet      As Logical
    Local nTotSE1   As Numeric
    Local nTotNCC   As Numeric
    Local nSaldo    As Numeric
    Local nI        As Numeric
    Local nX        As Numeric

    Local oDialog   As Object
    Local oPainel   As Object
    Local oPnlBrw   As Object
    Local oBrowse   As Object
    Local oTFonte   As Object

    Private cHistE5 As Character    //PE: F330SE5 - Historico da Compensacao (INATIVO)

    aAreas  := {SE1->(FwGetArea()),FwGetArea()}

    aRecSE1 := {}
    aRecNCC := {}
    aTabSE1 := {}
    aTabNCC := {}
    nTotSE1 := 0
    nTotNCC := 0

    cMsgErr := ""

    //Titulos para Compensar
    cAlias  := oTabSE1:oStruct:cAlias
    nI      := (cAlias)->(RecNo())

    (cAlias)->(DbGoTop())
    While (cAlias)->(!Eof())
        If !Empty((cAlias)->E1_OK)
            SE1->(DbGoTo((cAlias)->E1_RECNO))
            If SE1->(!Eof()) .And. SE1->(!Deleted()) .And. SE1->E1_SALDO > 0
                aAdd(aRecSE1,(cAlias)->E1_RECNO)
                aAdd(aTabSE1,(cAlias)->(RecNo()))
                nTotSE1 += SE1->E1_SALDO
            EndIf
        EndIf
        (cAlias)->(DbSkip())
    End
    (cAlias)->(DbGoTo(nI))

    If nTotSE1 > 0

        //Titulos NCC/RA
        cAlias  := oTabNCC:oStruct:cAlias
        nI      := (cAlias)->(RecNo())

        (cAlias)->(DbGoTop())
        While (cAlias)->(!Eof())
            If !Empty((cAlias)->E1_OK)
                SE1->(DbGoTo((cAlias)->E1_RECNO))
                If SE1->(!Eof()) .And. SE1->(!Deleted()) .And. SE1->E1_SALDO > 0
                    If nTotNCC < nTotSE1
                        aAdd(aRecNCC,(cAlias)->E1_RECNO)
                        aAdd(aTabNCC,(cAlias)->(RecNo()))
                        nTotNCC += SE1->E1_SALDO
                    Else
                        Exit
                    EndIf
                EndIf
            EndIf
            (cAlias)->(DbSkip())
        End
        (cAlias)->(DbGoTo(nI))

        If nTotNCC = 0
            cMsgErr := "Selecione os Titulos NCC/RA."
        ElseIf nTotSE1 > nTotNCC
            cMsgErr := "Valor do(s) titulo(s) a Compensar superior ao(s) titulo(s) NCC/RA."
        EndIf

    Else
        cMsgErr := "Selecione os Titulos para compensar."
    EndIf

    If !Empty(cMsgErr)
        MsgAlert(cMsgErr)
        aEval(aAreas, {|x| FwRestArea(x)})
        Return
    EndIf

    aBrowse := {}
    cHistE5 := Space(GetSX3Cache("E5_HISTOR","X3_TAMANHO"))
    nSaldo  := nTotNCC - nTotSE1

    For nI := 1 To Len(aRecNCC)

        SE1->(DbGoTo(aRecNCC[nI]))
    
        aAdd(aBrowse,{  IIf(nI=1,.T.,.F.),  ;       //01
                        SE1->E1_CLIENTE,    ;       //02
                        SE1->E1_LOJA,       ;       //03
                        SE1->E1_PREFIXO,    ;       //04
                        SE1->E1_NUM,        ;       //05
                        SE1->E1_PARCELA,    ;       //06
                        SE1->E1_TIPO,       ;       //07
                        SE1->E1_VENCREA,    ;       //08
                        SE1->E1_VALOR,      ;       //09
                        SE1->E1_SALDO,      ;       //10
                        SE1->(RecNo())      }   )   //11
    
    Next

    //Marca o Titulo com maior Saldo
    If Len(aBrowse) > 1 .And. nSaldo > 0
        nX := 1
        For nI := 2 To Len(aRecNCC)
            If aBrowse[nI][10] > aBrowse[nX][10]
                aBrowse[nI][01] := .T.
                aBrowse[nX][01] := .F.
                nX := nI
            EndIf
        Next
    EndIf

    oDialog:=FWDialogModal():New()

    oDialog:SetTitle("Compensacao de Titulos a Receber")
    oDialog:SetSize(185,448)
    oDialog:CreateDialog()

    oDialog:addButtons({{,"Confirmar"   ,{||lRet:=.T.,oDialog:DeActivate()},,,.T.,.T.}}) 
    oDialog:addButtons({{,"Cancelar"    ,{||lRet:=.F.,oDialog:DeActivate()},,,.T.,.T.}}) 

    oPainel:=oDialog:GetPanelMain()

    oTFonte:=TFont():New('Arial',,-12,,.F.)

    @ 010, 010 SAY "Total a Compensar"  SIZE 050, 007 OF oPainel PIXEL FONT oTFonte 
    @ 008, 070 MSGET nTotSE1            SIZE 065, 009 OF oPainel PIXEL FONT oTFonte WHEN .F. PICTURE GetSX3Cache("E1_SALDO","X3_PICTURE")

    @ 010, 182 SAY "Total NCC/RA"       SIZE 050, 007 OF oPainel PIXEL FONT oTFonte 
    @ 008, 230 MSGET nTotNCC            SIZE 065, 009 OF oPainel PIXEL FONT oTFonte WHEN .F. PICTURE GetSX3Cache("E1_SALDO","X3_PICTURE")

    @ 010, 348 SAY "Saldo"              SIZE 050, 007 OF oPainel PIXEL FONT oTFonte 
    @ 008, 373 MSGET nSaldo             SIZE 065, 009 OF oPainel PIXEL FONT oTFonte WHEN .F. PICTURE GetSX3Cache("E1_SALDO","X3_PICTURE")

    @ 027, 034 SAY "Historico"          SIZE 050, 007 OF oPainel PIXEL FONT TFont():New('Arial',,-12,,.T.) //COLOR CLR_BLUE
    @ 025, 070 MSGET cHistE5            SIZE 368, 009 OF oPainel PIXEL FONT oTFonte
    
    If Len(aBrowse) > 1 .And. nSaldo > 0
        @ 044, 002 SAY "Selecione o titulo para Saldo" ;
                                        SIZE 250, 007 OF oPainel PIXEL FONT TFont():New('Arial',,-12,,.T.) COLOR CLR_BLUE
        nI := 52
    Else
        nI := 44
    EndIf

    oPnlBrw:=TPanel():New(nI,000,"Titulos para Saldo",oPainel,,.T.,,,,448,085,.F.,.F.)

    oBrowse:=FWBrowse():New()
    oBrowse:SetOwner(oPnlBrw)
    oBrowse:DisableReport()	
    oBrowse:SetDataArray()
    oBrowse:SetArray(aBrowse)

    If Len(aBrowse) > 1 .And. nSaldo > 0
        oBrowse:AddMarkColumns({||If(aBrowse[oBrowse:nAt,01],"LBOK","LBNO")})
        oBrowse:bLDblClick := {||MrkSaldo(oBrowse,@aBrowse,nSaldo)}
    EndIf

    oBrowse:AddColumn({"Cliente", {||aBrowse[oBrowse:nAt,02]}, "C", /*cMasc*/           , 0, 06, 0,.F.,/*bEdicao*/,.F.,/*DblClick*/,,,.F.,.T.,,,.F.})
    oBrowse:AddColumn({"Loja"   , {||aBrowse[oBrowse:nAt,03]}, "C", /*cMasc*/           , 0, 04, 0,.F.,/*bEdicao*/,.F.,/*DblClick*/,,,.F.,.T.,,,.F.})
    oBrowse:AddColumn({"Pref."  , {||aBrowse[oBrowse:nAt,04]}, "C",/*cMasc*/            , 1, 04, 0,.F.,/*bEdicao*/,.F.,/*DblClick*/,,,.F.,.T.,,,.F.})
    oBrowse:AddColumn({"Numero"	, {||aBrowse[oBrowse:nAt,05]}, "C",/*cMasc*/            , 1, 08, 0,.F.,/*bEdicao*/,.F.,/*DblClick*/,,,.F.,.T.,,,.F.})
    oBrowse:AddColumn({"Parc."  , {||aBrowse[oBrowse:nAt,06]}, "C", /*cMasc*/           , 1, 04, 0,.F.,/*bEdicao*/,.F.,/*DblClick*/,,,.F.,.T.,,,.F.})
    oBrowse:AddColumn({"Tipo"   , {||aBrowse[oBrowse:nAt,07]}, "C", /*cMasc*/           , 1, 04, 0,.F.,/*bEdicao*/,.F.,/*DblClick*/,,,.F.,.T.,,,.F.})
    oBrowse:AddColumn({"Vencto" , {||aBrowse[oBrowse:nAt,08]}, "D", /*cMasc*/           , 0, 08, 0,.F.,/*bEdicao*/,.F.,/*DblClick*/,,,.F.,.T.,,,.F.})
    oBrowse:AddColumn({"Valor"  , {||aBrowse[oBrowse:nAt,09]}, "N", "@E 999,999,999.99" , 2, 10, 2,.F.,/*bEdicao*/,.F.,/*DblClick*/,,,.F.,.T.,,,.F.})
    oBrowse:AddColumn({"Saldo"  , {||aBrowse[oBrowse:nAt,10]}, "N", "@E 999,999,999.99" , 2, 10, 2,.F.,/*bEdicao*/,.F.,/*DblClick*/,,,.F.,.T.,,,.F.})

    oBrowse:oConfig:nFontBody  := 10
    oBrowse:oConfig:nRowHeight := 20

    oBrowse:Activate()

    oDialog:Activate()                

    If lRet .And. Len(aBrowse) > 1 .And. nSaldo > 0

        nX := 0
        aBrwAux := {}
        For nI := 1 To Len(aBrowse)
            If aBrowse[nI][01]
                nX := nI
            Else
                aAdd(aBrwAux,aBrowse[nI][11])
            EndIf
        Next

        If (lRet := nX > 0)
            aAdd(aBrwAux,aBrowse[nX][11])
            aRecNCC := aBrwAux
        Else
            MsgAlert("Nenhum titulo foi selecionado para Saldo.")
        EndIf

    EndIf

    If lRet

        Pergunte("FIN330",.F.)

        aBrowse := {MV_PAR01,MV_PAR01,MV_PAR03,MV_PAR04}
        
        SetMVValue("FIN330","MV_PAR01",2)           //Considera Loja ?      1=Sim;2=Nao
        SetMVValue("FIN330","MV_PAR02",2)           //Considera Cliente ?   1=Sim;2=Nao
        SetMVValue("FIN330","MV_PAR03",aMV_PAR[03]) //Do Cliente ?
        SetMVValue("FIN330","MV_PAR04",aMV_PAR[03]) //Ate o Cliente ?

        BEGIN TRANSACTION

            //Compensacao automatica
            For nI := 1 To Len(aRecSE1)
                SE1->(DbGoTo(aRecSE1[nI]))
                If SE1->(!Eof()) .And. SE1->(!Deleted()) .And. SE1->E1_SALDO > 0
                    nTotSE1 := SE1->E1_SALDO
                    For nX := 1 To Len(aRecNCC)
                        SE1->(DbGoTo(aRecNCC[nX]))
                        If SE1->(!Eof()) .And. SE1->(!Deleted()) .And. SE1->E1_SALDO > 0
                            If SE1->E1_SALDO > nTotSE1
                                nTotNCC := nTotSE1
                            Else 
                                nTotNCC := SE1->E1_SALDO
                            EndIf
                            If (lRet := MaIntBxCR(3,{aRecSE1[nI]},,{aRecNCC[nX]},,{.T.,.F.,.F.,.F.,.F.,.F.},,,,,nTotNCC))
                                nTotSE1 -= nTotNCC
                            Else
                                Exit
                            EndIf
                        EndIf
                    Next
                    If !lRet
                        Exit
                    EndIf
                EndIf
            Next

            If lRet

                //Atualiza Tabelas Temporarias - Compensar e NCC/RA
                For nI := 1 To 2

                    If nI = 1
                        cAlias  := oTabSE1:oStruct:cAlias
                        aBrwAux := aTabSE1
                    Else
                        cAlias  := oTabNCC:oStruct:cAlias
                        aBrwAux := aTabNCC
                    EndIf

                    For nX := 1 To Len(aBrwAux)
                        (cAlias)->(DbGoTo(aBrwAux[nX]))
                        If (cAlias)->(!Eof()) .And. (cAlias)->(!Deleted())
                            SE1->(DbGoTo((cAlias)->E1_RECNO))
                            RecLock(cAlias,.F.)
                            If SE1->(Eof()) .Or. SE1->(Deleted())
                                (cAlias)->E1_SALDO := 0
                            Else
                                (cAlias)->E1_SALDO := SE1->E1_SALDO
                            EndIf
                            (cAlias)->E1_OK := ""
                            (cAlias)->(MsUnLock())
                        EndIf'
                    Next

                Next

                MsgInfo("Compensação realizada com sucesso!")

            Else

                MsgStop("Falha na compensação do(s) titulo(s).", "ERRO")
                DisarmTransaction()

            EndIf

        END TRANSACTION

        SetMVValue("FIN330","MV_PAR01",aBrowse[01])
        SetMVValue("FIN330","MV_PAR02",aBrowse[02])
        SetMVValue("FIN330","MV_PAR03",aBrowse[03])
        SetMVValue("FIN330","MV_PAR04",aBrowse[04])

        oBrwSE1:Refresh(.T.)
        oBrwNCC:Refresh(.T.)

    EndIf

    aEval(aAreas, {|x| FwRestArea(x)})

Return


/*/{Protheus.doc} MrkSaldo
Marcacao do Titulo para Saldo
@type  	Static Function
@author	Plinio Ribeiro
@since 	29/01/2026
/*/
Static Function MrkSaldo(oBrowse,aBrowse,nSaldo)

    Local lMark As Logical
    Local nI    As Numeric

    If aBrowse[oBrowse:nAt][10] > nSaldo
        For nI := 1 To Len(aBrowse)
            If (lMark := aBrowse[nI][01])
                Exit
            EndIf
        Next
        aBrowse[oBrowse:nAt][01] := !lMark
        If lMark .And. nI <= Len(aBrowse) .And. oBrowse:nAt <> nI
            MsgAlert("Já existe Titulo marcado para Saldo.")
        EndIf
    Else
        MsgAlert("Titulo inválido para ficar com Saldo.")
    EndIf

Return
