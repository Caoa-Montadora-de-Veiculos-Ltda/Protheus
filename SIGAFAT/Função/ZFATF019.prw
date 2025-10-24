#INCLUDE "TOTVS.CH"
#Include 'Protheus.Ch'
#Include 'RwMake.Ch'
#Include 'Font.Ch'
#Include 'Colors.Ch'
#Include "TopConn.Ch"
#Include "TbiConn.CH"
#Include "FWMVCDEF.CH"
#Include "parmtype.ch"
#include "tryexception.ch"

Static cMarca 	 := GetMark()
Static CrLf      := (Chr(13)+Chr(10))
Static lDebug    :=  .F.
/*
=======================================================================================
Programa.:              ZFATF019 
Autor....:              Leonardo Miranda
Data.....:              03/03/2022
Descricao / Objetivo:   Portal Comercial   
=======================================================================================
*/

User Function ZFATF019()

Private oSay    As Object
Private oDlg01  As Dialog
Private oGrp01  As Dialog
Private oBtn01  As Dialog
Private oBtn03  As Dialog
Private oBtn04  As Dialog
Private aRotina As Array

aRotina:= {}
oDlg01 := MSDialog():New( 080,0-4,639,1274,"Portal Comercial",,,.F.,,,,,,.T.,,,.T. )
oGrp01 := TGroup():New( 008,008,268,628,"",oDlg01,CLR_BLACK,CLR_WHITE,.T.,.F. )
oBtn01 := TButton():New( 020,016,"Faturamento Atacado"   ,oGrp01,{|| FWMsgRun(, {|oSay| fLibPed( oSay )  }, "Faturamento"  , "Processando pedidos"     )} ,068,032,,,,.T.,,"",,,,.F. )
oBtn03 := TButton():New( 020,094,"Cancelar Notas Fiscais",oGrp01,{|| FWMsgRun(, {|oSay| fCanNotas( oSay )}, "Cancelando NF", "Processando Cancelamento")} ,068,032,,,,.T.,,"",,,,.F. )
oBtn04 := TButton():New( 020,171,"Devolver Notas Fiscais",oGrp01,{|| fDevNotas()}                                                                         ,068,032,,,,.T.,,"",,,,.F. )
oBtn04 := TButton():New( 020,248,"Transmissao de Notas"  ,oGrp01,{|| SPEDNFe()}                                                                           ,068,032,,,,.T.,,"",,,,.F. )
//oBtn04 := TButton():New( 020,325,"Incluir Pedido Venda"  ,oGrp01,{|| fVisuPed("SC5",aRotina,3,Nil,Nil,Nil)}                                               ,068,032,,,,.T.,,"",,,,.F. )
oBtn04 := TButton():New( 020,325,"Pedidos Venda"         ,oGrp01,{|| MATA410()}                                                                           ,068,032,,,,.T.,,"",,,,.F. )
//GAP167  Previsao de Faturamento
oBtn06 := TButton():New( 020,405,"Previsao Venda"        ,oGrp01,{|| FWMsgRun(, {|oSay| U_ZFATF025( oSay )  }, "Previsao Faturamento"  , "Selecionando Previsao"     )} ,068,032,,,,.T.,,"",,,,.F. )  
oDlg01:Activate(,,,.T.)

StartJob("U_CMVAUT04", GetEnvServer(), .F.)//, cEmpAnt, cFilAnt)

Return(Nil)

/*
=======================================================================================
Programa.:              fLibPed()
Autor....:              
Data.....:              
Descricao / Objetivo:   Faz a Liberacao do Pedidos para o Faturamento
=======================================================================================
*/
Static Function fLibPed(oSay, _aParam, _cWhere, _cJoin, cOrderTab)
Local bRet          As Logical
Local lOk           As Logical
Local aRet          As Array
Local cQryAlias     As Character
Local nLinha        As Numeric
Local nColuna       As Numeric

Local oFWL          As Object
Local oSize1        As Object
Local oSize2        As Object
Local cCabTable     As Character
Local cTipCpo       As Character
Local cIteTable     As Character
Local aCabStru      As Array
Local aCabCol       As Array
Local aCords        As Array

Local cPictAlias    As Character
Local cQuery        As Character
Local nY            As Numeric
Local nStatus       As Numeric
Local aTamSx3       As Array
Local aValidCmp     As Array
Local oError        As Object
Local bError        := { |e| oError := e , Break(e) }
Local bErrorBlock   := ErrorBlock( bError )

Local _lAvalia      As Logical
Local _cInsert      As Character
//GAP167  Previsao de Faturamento
Local _lPrevFat    := FWIsInCallStack("U_XZFT19FT") 

Default _cWhere     := ""
Default _cJoin      := ""
Default cOrderTab   := "SC6.C6_FILIAL,SC6.C6_PEDCLI,SC6.C6_ITEM,SC5.C5_CLIENTE,SC5.C5_LOJACLI,SC6.C6_PRODUTO"

Private cCabAlias   As Character
Private cIteAlias   As Character
Private nLimChassi  As Numeric

Private aParamBox   As Array
Private aBrwCli     As Array
Private aBrwPrd     As Array
Private aBrwTot     As Array
Private aHeaderAux  As Array
Private aCols       As Array

Private oNwFat001   As Object
Private oPnlWnd1    As Object
Private oPnlWnd2    As Object
Private oPnlWnd3    As Object
Private oPnlWnd4    As Object
Private oModel      As Object
Private oBrwCab     As Object
Private oCabTable   As Object
Private oTBrwsCli   As Object
Private oTBrwsPrd   As Object
Private oTBrwsTot   As Object
Private aCabCampos  As Array
Private aCamBkp     As Array
Private bRefresh   := {||.t.} //Bloco de Codigo para previnir erro de Gatilho nas chamadas das rotina padrao do sistema 
Private cFiltroVX5 := "068"

    bRet        := .F.
    lOk         := .T.
    aRet        := {}
    aParamBox   := {}
    aRotina     := {}
    aCords      := FWGetDialogSize( oMainWnd )
    nColuna     := 1
    nLinha      := 1
    aCamBkp     := {}

    //GAP167  Previsao de Faturamento
    // ABRIR PARAMETROS PARA PESQUISA
    // CASO A CHAMADA VENHA DE PREVIsao nao CHAMAR PARAMETROS
    If !_lPrevFat .And. !U_XZFT19PA(@aRet)
        Return(.F.)
    Endif 

TRY EXCEPTION 

    /*********************************************************************************************************************************************/
    //Cabecalho

    // GAP167  Previsao de Faturamento 
    // SELECIONA CAMPOS QUE SERÃƒO INCLUIDOS NO SELECT
    aCabCampos  := U_XZFT19CP()

    aValidCmp   := {{ "C5_CONDPAG" , "{ || fVldCampo( cCabAlias , oSay , cCabTable , oCabTable)}" },;
                    { "C5_NATUREZ" , "{ || fVldCampo( cCabAlias , oSay , cCabTable , oCabTable)}" },;
                    { "C5_XMENSER" , "{ || fVldCampo( cCabAlias , oSay , cCabTable , oCabTable)}" },;
                    { "C6_NUMSERI" , "{ || fVldCampo( cCabAlias , oSay , cCabTable , oCabTable)}" },;
                    { "C6_OPER"    , "{ || fVldCampo( cCabAlias , oSay , cCabTable , oCabTable)}" },;
                    { "C6_TES"     , "{ || fVldCampo( cCabAlias , oSay , cCabTable , oCabTable)}" },;
                    { "C6_LOCALIZ" , "{ || fVldCampo( cCabAlias , oSay , cCabTable , oCabTable)}" },;
                    { "C6_XVLRPRD" , "{ || fVldCampo( cCabAlias , oSay , cCabTable , oCabTable)}" },; 
                    { "C6_XVLRMVT" , "{ || fVldCampo( cCabAlias , oSay , cCabTable , oCabTable)}" }} 

    aCabStru    := {}

    For nY := 1 To Len(aCabCampos)
        aTamSx3 := TamSX3(aCabCampos[nY])
        Aadd(aCabStru, {aCabCampos[nY] ,aTamSx3[03] ,aTamSx3[01] ,aTamSx3[02] })
    Next nY

    Aadd(aCabStru, {"LUPD"  ,"C" ,1 ,0 })
    Aadd(aCabStru, {"LINHA" ,"N" ,5 ,0 })
    aCabCol := {}

    For nY := 02 To Len(aCabStru)
        //Columas Cabecalho
        If !aCabStru[nY][1] $ "C6_FILIAL|CC_STATUS|C9_SEQUEN|C9_NFISCAL|C9_SERIENF|C6_PRUNIT|C6_XGRPMOD|C6_XDGRMOD|VRK_CORINT|VRK_COREXT|C5_XTIPVEN|C6_NUMSERI|C5_XMENSER|VRJ_PEDIDO|VRJ_STATUS|LUPD|LINHA|VRK_VALTAB|VRK_VALPRE|VRK_VALMOV|VRK_XBASST|VRK_VALVDA"
            cTipCpo    := GetSx3Cache(aCabStru[nY][1], "X3_TIPO" )
            If SubsTr(aCabStru[nY][1],3) <> "_" 
                cPictAlias := Left(aCabStru[nY][1],3)
            Else 
                cPictAlias := "S"+Left(aCabStru[nY][1],2)
            Endif
            Aadd(aCabCol,FWBrwColumn():New())

            aCabCol[Len(aCabCol)]:SetData( &("{||"+aCabStru[nY][1]+"}") )
            aCabCol[Len(aCabCol)]:SetTitle(RetTitle(aCabStru[nY][1]))
            aCabCol[Len(aCabCol)]:SetSize(aCabStru[nY][3])
            aCabCol[Len(aCabCol)]:SetAlign( IIf( cTipCpo == "N", CONTROL_ALIGN_RIGHT, CONTROL_ALIGN_LEFT ) )
            aCabCol[Len(aCabCol)]:SetDecimal(aCabStru[nY][4])
            aCabCol[Len(aCabCol)]:SetPicture(PesqPict(cPictAlias,aCabStru[nY][1]))

            If "C6_NUM"   <> Substr(Alltrim(aCabStru[nY][1]),1,Len(Alltrim(aCabStru[nY][1]))) .And. ;
               "C6_LOCAL" <> Substr(Alltrim(aCabStru[nY][1]),1,Len(Alltrim(aCabStru[nY][1]))) .And. ;
                aCabStru[nY][1] $ "C5_CONDPAG|C5_NATUREZ|C5_XMENSER|C6_NUMSERI|C6_LOCALIZ|C6_TES|C6_XVLRPRD|C6_OPER|C6_XVLRMVT"

                If Substr(Alltrim(aCabStru[nY][1]),1,Len(Alltrim(aCabStru[nY][1]))) <> "C6_NUMSERI"
                    aCabCol[Len(aCabCol)]:SetEdit(.T.)
                Endif

                aCabCol[Len(aCabCol)]:SetReadVar(aCabStru[nY][1])
                aCabCol[Len(aCabCol)]:SetValid((&(aValidCmp[aScan(aValidCmp,{|x| Alltrim(x[1]) == aCabStru[nY][1] }),2])))

            EndIf
        EndIf
    Next nY

    oCabTable := FWTemporaryTable():New()
    oCabTable:SetFields(aCabStru)
    oCabTable:AddIndex("INDEX1", {"C6_FILIAL","C6_PEDCLI","C6_ITEM","C5_CLIENTE", "C5_LOJACLI", "C6_PRODUTO"} )
    oCabTable:Create()

    aHeaderAux := aClone(oCabTable:oStruct:aFields)

    cCabAlias := oCabTable:GetAlias()

    cCabTable := oCabTable:GetRealName()
    //cOrderTab := "SC6.C6_FILIAL,SC6.C6_PEDCLI,SC6.C6_ITEM,SC5.C5_CLIENTE,SC5.C5_LOJACLI,SC6.C6_PRODUTO"
    cQuery := ""
    cQuery += " INSERT INTO " + cCabTable + " "
    cQuery += CrLf + " ("

    For nY := 1 To Len(aCabCampos)
        If Upper(Alltrim(aCabCampos[nY])) <> "C9_SEQUEN"  .And. Upper(Alltrim(aCabCampos[nY])) <> "C9_NFISCAL" .And.;
           Upper(Alltrim(aCabCampos[nY])) <> "C9_SERIENF" .And. Upper(Alltrim(aCabCampos[nY])) <> "C5_XMENSER"

           cQuery += aCabCampos[nY]+","
        EndIf
    Next nY
    cQuery += CrLf + " LUPD,LINHA,D_E_L_E_T_,R_E_C_N_O_) "
    _cInsert    := cQuery   //Separo insert da query 

    cQuery      := "" 
    If !_lPrevFat
        cQuery += CrLf + " SELECT '  ' C6_OK    , "
    Else 
        cQuery += CrLf + " SELECT '"+cMarca+"' C6_OK    , "
    Endif

    cQuery += CrLf + " ' '         C6_STATUS, "
    For nY := 1 To Len(aCabCampos)
        If  Upper(Alltrim(aCabCampos[nY])) <> "C6_OK"      .And. Upper(Alltrim(aCabCampos[nY])) <> "CC_STATUS"  .And.;
            Upper(Alltrim(aCabCampos[nY])) <> "C9_SEQUEN"  .And. Upper(Alltrim(aCabCampos[nY])) <> "C9_NFISCAL" .And.;
            Upper(Alltrim(aCabCampos[nY])) <> "C9_SERIENF" .And. Upper(Alltrim(aCabCampos[nY])) <> "C5_XMENSER" .And.;
            Upper(Alltrim(aCabCampos[nY])) <> "VRJ_STATUS" .And. Upper(Alltrim(aCabCampos[nY])) <> "LUPD"

            If Left(aCabCampos[nY],3) == "C6_" ; cQryAlias := "SC6." ; EndIf
            If Left(aCabCampos[nY],3) == "C5_" ; cQryAlias := "SC5." ; EndIf
            If Left(aCabCampos[nY],3) == "A1_" ; cQryAlias := "SA1." ; EndIf
            If Left(aCabCampos[nY],3) == "B1_" ; cQryAlias := "SB1." ; EndIf
            If Left(aCabCampos[nY],3) == "F4_" ; cQryAlias := "SF4." ; EndIf
            If Left(aCabCampos[nY],3) == "VRJ" ; cQryAlias := "VRJ." ; EndIf
            If Left(aCabCampos[nY],3) == "VRK" ; cQryAlias := "VRK." ; EndIf
            If Left(aCabCampos[nY],3) == "VE1" ; cQryAlias := "VE1." ; EndIf  
            If Left(aCabCampos[nY],3) == "VV2" ; cQryAlias := "VV2." ; EndIf  
            If Left(aCabCampos[nY],3) == "VVX" ; cQryAlias := "VVX." ; EndIf  

            cQuery += CrLf + " " + (cQryAlias+aCabCampos[nY]) + ", "
        EndIf
    Next nY
    //cQuery += CrLf + "      VRJ.VRJ_PEDIDO, 
    cQuery += CrLf + " VRJ.VRJ_STATUS as VRJ_STATUS, "  
    cQuery += CrLf + " 'F' as LUPD , "
    cQuery += CrLf + " ROW_NUMBER() OVER (ORDER BY " + cOrderTab + " )  LINHA, "
    cQuery += CrLf + " ' ' as  D_E_L_E_T_  , "
    cQuery += CrLf + " ROW_NUMBER() OVER (ORDER BY " + cOrderTab + " )  R_E_C_N_O_ "

    //GAP167  Previsao de Faturamento
    If _lPrevFat  
        aRet := _aParam  //Tem qe receber parametros mesmos que vazio
    Endif

    // GAP167  Previsao de Faturamento 
    If Empty(_cWhere) .And. !_lPrevFat
    	_cWhere += CrLf + "     AND SC6.C6_XFILPVR  = ' ' "  
    	_cWhere += CrLf + "     AND SC6.C6_XCODPVR  = ' ' " 
        _cWhere += CrLf + "     AND SC6.C6_CHASSI   = ' ' "
        If SC6->(FieldPos("C6_XIDITEM"))
            _cWhere += CrLf + " AND SC6.C6_XIDITEM  = ' ' "
        Endif 
    Endif

    // GAP167  Previsao de Faturamento 
    // CARREGA DADOS DA QUERY
    _cCargaQry := U_XZFT19QY(cQuery, cOrderTab, aRet, _cWhere, /*_cWhereAll*/, _cJoin, /*_cGroup*/)
    If Empty(_cCargaQry)
        ApMsgStop("Problemas na montagem do Select", "Previsao Faturamento")
        Return(.F.)
    Endif
    cQuery := _cInsert 
    cQuery += CrLf +_cCargaQry

    nStatus := TCSqlExec(cQuery)
 
    If (nStatus < 0)
        MsgStop("TCSQLError() " + TCSQLError(), "Registros Cabecalho")

        If Select(cCabAlias) <> 0 ; (cCabAlias)->(DbCloseArea()) ; EndIf
        oCabTable:Delete()
        Return Nil
    Endif

    (cCabAlias)->(DbGoTop())
    If (cCabAlias)->(Eof())
        MsgStop(OemToAnsi("Nao foram encontrados registros para enderecar!"),OemToAnsi("Atencao"))   
        Return(Nil)
    EndIf

    //GAP167  Previsao de Faturamento
    //Implementar calculo automatico da TES para garantir que esteja correto conforme solicitacao Montiha - DAC 28/05/2024
    //GAP167  Previsao de Faturamento
    If !_lPrevFat
        fAtuPeds(cCabAlias, oSay, cCabTable, oCabTable,"")
        _lAvalia := .F.
    Endif 

    fTabBackup(aCabStru)
    (cCabAlias)->(DbGoTop())

    /*********************************************************************************************************************************************/
    DEFINE DIALOG oNwFat001 TITLE "Faturamento Atacado" FROM aCords[ 1 ], aCords[ 2 ] TO (aCords[3]*nLinha), (aCords[ 4 ]*nColuna) PIXEL

        oNwFat001:lEscClose := .F.

        // Instancia o layer
        oFWL := FWLayer():New()
        // Inicia o Layer
        oFWL:Init( oNwFat001, .F. )
        // Cria uma linha unica para o Layer
        oFWL:AddLine( 'TOTAL' , 70 , .F.)
        oFWL:AddLine( 'TOTAIS', 20 , .F.)

        // Cria colunas
        oFWL:AddCollumn( 'DIR' , 100, .F., 'TOTAL'  )
        oFWL:AddCollumn( 'DIR2', 040, .F., 'TOTAIS' )
        oFWL:AddCollumn( 'DIR3', 040, .F., 'TOTAIS' )
        oFWL:AddCollumn( 'DIR4', 020, .F., 'TOTAIS' )

        oFWL:AddWindow( 'DIR' , 'Wnd1', "Pedidos de Venda"   ,  090, .F., .T.,, 'TOTAL' )
        oFWL:AddWindow( 'DIR2', 'Wnd2', "Totais Por Cliente" ,  190, .F., .T.,, 'TOTAIS' )
        oFWL:AddWindow( 'DIR3', 'Wnd3', "Totais Por Produto" ,  190, .F., .T.,, 'TOTAIS' )
        oFWL:AddWindow( 'DIR4', 'Wnd4', "Total Geral"        ,  190, .F., .T.,, 'TOTAIS' )

        oPnlWnd1:= oFWL:getWinPanel( 'DIR' , 'Wnd1', 'TOTAL'  )
        oPnlWnd2:= oFWL:getWinPanel( 'DIR2', 'Wnd2', 'TOTAIS' )
        oPnlWnd3:= oFWL:getWinPanel( 'DIR3', 'Wnd3', 'TOTAIS' )
        oPnlWnd4:= oFWL:getWinPanel( 'DIR4', 'Wnd4', 'TOTAIS' )

        aBrwCli   := {}
        oTBrwsCli := TSBrowse():New(01,01,275,050,oPnlWnd2,,16,,1)    
        oTBrwsCli:AddColumn( TCColumn():New('Cliente' ,,,{|| },{|| }) )    
        oTBrwsCli:AddColumn( TCColumn():New('Nome'    ,,,{|| },{|| }) )    
        oTBrwsCli:AddColumn( TCColumn():New('Valor'   ,,,{|| },{|| }) )    
        oTBrwsCli:SetArray(aBrwCli) 

        aBrwPrd   := {}
        oTBrwsPrd := TSBrowse():New(01,01,275,050,oPnlWnd3,,16,,1)    
        oTBrwsPrd:AddColumn( TCColumn():New('Produto'  ,,,{|| },{|| }) )    
        oTBrwsPrd:AddColumn( TCColumn():New('Descricao',,,{|| },{|| }) )    
        oTBrwsPrd:AddColumn( TCColumn():New('Valor'    ,,,{|| },{|| }) )    
        oTBrwsPrd:SetArray(aBrwPrd) 

        aBrwTot   := {}
        oTBrwsTot := TSBrowse():New(01,01,275,050,oPnlWnd4,,16,,1)    
        oTBrwsTot:AddColumn( TCColumn():New('Valor'    ,,,{|| },{|| }) )    
        oTBrwsTot:SetArray(aBrwTot) 

        //- Recupera coordenadas da area superior da linha e coluna a direita do container
        oSize1 := FWDefSize():New(.F.)
        oSize1:AddObject('SUPER',100,100,.T.,.T.)
        oSize1:SetWindowSize({0,0,oPnlWnd1:NHEIGHT,oPnlWnd1:NWIDTH})
        oSize1:lProp     := .T.
        oSize1:aMargins := {0,0,0,0}
        oSize1:Process()

        //- Recupera coordenadas da area superior da linha e coluna a direita do container
        oSize2 := FWDefSize():New(.F.)
        oSize2:AddObject('SUPER',100,100,.T.,.T.)
        oSize2:SetWindowSize({0,0,oPnlWnd2:NHEIGHT,oPnlWnd2:NWIDTH})
        oSize2:lProp    := .T.
        oSize2:aMargins := {0,0,0,0}
        oSize2:Process()

        oBrwCab := fwBrowse():New()
        oBrwCab:SetOwner(oPnlWnd1)
        oBrwCab:SetDataTable(.T.)
        oBrwCab:DisableConfig()
        oBrwCab:DisableReport()
        oBrwCab:SetAlias(cCabAlias)
        oBrwCab:SetLocate() 
        oBrwCab:AddMarkColumns({|| IIF(!Empty((cCabAlias)->C6_OK), "LBOK", "LBNO")}, {|| FMark( oBrwCab )}, {|| FMarkAll( oBrwCab )}) //Code-Block Header Click
        oBrwCab:SetColumns(aCabCol)
        oBrwCab:SetEditCell( .T. , { || .T. } )

        oBrwCab:aColumns[07]:XF3 := 'SE4' //ok
        oBrwCab:aColumns[08]:XF3 := 'SED' //ok
        oBrwCab:aColumns[27]:XF3 := 'DJ'  //cod oper
        oBrwCab:aColumns[28]:XF3 := 'SF4' //TES

        If _lPrevFat
            FMark( oBrwCab )
        Endif
        oBrwCab:Activate()
        oBrwCab:Refresh()

        //oNwFat001:Activate()
    ACTIVATE DIALOG oNwFat001 ON INIT EnchoiceBar(oNwFat001, { || FWMsgRun(, {|oSay| fGeraDocs(cCabAlias,cIteAlias,oSay,cIteTable) },;
                                                                       "Faturamento", "Processando geracao de notas"),lOk := .T. ,oNwFat001:End() }, ;
    { || lOk := .F.,oNwFat001:End() },,{{"BMPINCLUIR",{|| MsgRun('Visualizando Pedido','Consulta' ,{|oSay| fVisuPed(cCabAlias,aRotina,2,oSay,cCabTable,oCabTable) })},"Consulta" },;
                             {"BMPINCLUIR",{|| MsgRun('Inclusao Pedido'    ,'Inclusao' ,{|oSay| fVisuPed(cCabAlias,aRotina,3,oSay,cCabTable,oCabTable) })},"Inclusao" },;
                             {"BMPALTERAR",{|| MsgRun('Alteracao Pedido'   ,'Alteracao',{|oSay| fVisuPed(cCabAlias,aRotina,4,oSay,cCabTable,oCabTable) })},"Alteracao"},;
                             {"BMPEXCLUIR",{|| MsgRun('Exclusao Pedido'    ,'Exclusao' ,{|oSay| fVisuPed(cCabAlias,aRotina,5,oSay,cCabTable,oCabTable) })},"Exclusao" },;
                             {"BMPEXCLUIR",{|| MsgRun('Boleto'             ,'Boleto'   ,{|oSay| Boleto(cCabAlias)                                      })},"Boleto"   }},,,,,.F.) CENTERED
    FwMsgRun(,{ |_oSay| fAtuEmp(oSay,cCabAlias,cIteAlias,lOk) }, "Estornando Empenhos", "Aguarde...")  
    If Select(cCabAlias) <> 0 ; (cCabAlias)->(DbCloseArea()) ; EndIf
    If Select(cIteAlias) <> 0 ; (cIteAlias)->(DbCloseArea()) ; EndIf
    oCabTable:Delete(oSay,cCabAlias,cIteAlias)

 CATCH EXCEPTION USING oError
        MsgAlert("Ocorreu um erro inesperado!" + CrLf + ;
                "Função: " + FunName() + CrLf + ;
                "Erro..: " + oError:Description, "Erro Inesperado")
        cLog := "ZFATF019 - " + DToC(Date()) + " " + TToC(Time()) + " FunName: " +  FunName() + " Erro: " + oError:Description + CrLf

        SET DELETED OFF
        fAtuEmp(oSay, cCabAlias, cIteAlias, lOk)
        SET DELETED ON

        SB2->(DBRUnlock())
        SBF->(DBRUnlock())
        SBE->(DBRUnlock())
        SBJ->(DBRUnlock())
        SC5->(DBRUnlock())
        SC6->(DBRUnlock())
        SC9->(DBRUnlock())
        conout(cLog)
END TRY
Return Nil

/*
=======================================================================================
Programa.:            fAtuEmp  
Autor....:              
Data.....:              
Descricao / Objetivo: Atualiza os Empenhos
=======================================================================================
*/
Static Function fAtuEmp(oSay, cCabAlias, cIteAlias, lOk, _nQtdeEmp)
Local nY                                                    As Numeric
Local cCampo                                                As Character
Local nPosicao                                              As Numeric
Local cConteudo                                             As Character
Local cQuery                                                As Character

Local cCamPed                                               As Caracter
Local nStatus                                               As Numeric
Local nOpc                                                  As Numercic
Local nLinha                                                As Numeric
Local nPosLin                                               As Numeric
Local nPosPrcV                                              As Numeric
Local nPosValor                                             As Numeric
Local nPosOper                                              As Numeric
Local nPosTes                                               As Numeric
Local nPosMvt                                               As Numeric 
Local nPosVda                                               As Numeric 
Local _cChassi                                              As Caracter
Local aCabPed           := {}                               As Array
Local aItePed           := {}                               As Array
Local aLinha            := {}                               As Array
Local _aPrevisao        := {}                               As Array
Local aPedPend          := {}                               As Array
Local _lPrevFat         := FWIsInCallStack("U_XZFT19FT")    As Character
Local _lCancela         := FWIsInCallStack("fCanNotas")     As Character
Local _cRetNPrevisao    := "121"                            As Character    //item em previsao sem Empenho
Local _cRetGravado      := "101"                            As Character    //Pedido gravado com Sucesso
Local _cFilPrv          := ""                               As Character
Local _cCodPrv          := ""                               As Character        
Local _nRegSC6          := 0                                As Numeric   
Local _nQtdeEstorno     := 0                                As Numeric
Local _lContinua        := .T.                              As Logical

Default lOk         := .T.
Default _nQtdeEmp   := 0
    //Quando for chamado pela previsao nao retirado empenho 
    If _lPrevFat
        Return .t.
    Endif

    _aPrevisao  := {}  //DAC Selecionar os registros que irao ser canceladoss conforme funcionalida fCanNotas
    cCamPed     := "C5_NUM|C5_TIPO|C5_CLIENTE|C5_LOJACLI|C5_LOJAENT|C5_CONDPAG"
    nOPc        := 4
    (cCabAlias)->(DbGoTop())

    if !lOk
        nLinha    := ascan(aHeaderAux,{|x| x[1] == "LINHA"     })
        nPosPrcV  := ascan(aHeaderAux,{|x| x[1] == "C6_PRCVEN" })
        nPosValor := ascan(aHeaderAux,{|x| x[1] == "C6_VALOR"  })
        nPosOper  := ascan(aHeaderAux,{|x| x[1] == "C6_OPER"   })
        nPosTes   := ascan(aHeaderAux,{|x| x[1] == "C6_TES"    })
        nPosMvt   := aScan(aHeaderAux,{|x| x[1] == "C6_XVLRMVT"})
        nPosVda   := aScan(aHeaderAux,{|x| x[1] == "C6_XVLRVDA"})
    EndIf

    SD2->(DbSetOrder(8))
    SC5->(DbSetOrder(1))        
    aPedPend := {}
    While (cCabAlias)->(!Eof())
        oSay:SetText("Estornando Empenho pedido: " + (cCabAlias)->C6_NUM+" ...") 
        ProcessMessage()    

        SD2->(DbSetOrder(8))
        If !SD2->(MsSeek(FWxFilial("SD2")+(cCabAlias)->C6_NUM+(cCabAlias)->C6_ITEM))  
            (cCabAlias)->(DbSkip())
            Loop
        EndIf
            
        If !fLibSB2((cCabALias)->C6_PRODUTO, (cCabALias)->C6_LOCAL)
            aAdd(aPedPend, (cCabAlias)->(RECNO()))
            (cCabAlias)->(DbSkip())
            Loop
        EndIf

        SC5->(DbSetOrder(1))
        SC5->(MsSeek(FWxFilial("SC5")+(cCabAlias)->C6_NUM))
        aCabPed := {}

        For nY := 1 To SC5->(FCount())
            cCampo   := SC5->(FieldName(nY))
            nPosicao := (cCabAlias)->(FieldPos(cCampo))

            if cCampo $ cCamPed
                If nPosicao <> 0
                    cConteudo := (cCabAlias)->(FieldGet(nPosicao))
                Else
                    cConteudo := &("SC5->"+cCampo)
                EndIf
                Aadd(aCabPed, {cCampo, cConteudo, Nil})
            EndIF
        Next nY
        Aadd( aCabPed , {"C5_STATUS","  ",Nil})

        SC6->(DbSetOrder(1))        
        If (cCabAlias)->(FieldPos("NREGSC6")) > 0 .And. (cCabAlias)->NREGSC6 > 0 
            _nRegSC6 := (cCabAlias)->NREGSC6
        ElseIf SC6->(MsSeek(FWxFilial("SC6")+(cCabAlias)->C6_NUM+(cCabAlias)->C6_ITEM))
            _nRegSC6 := SC6->(Recno()) 
        Else 
            MsgInfo("Pedido/Item  " + (cCabAlias)->C6_NUM+ "-" +(cCabAlias)->C6_ITEM+ "  Nao localizado!", "ERRO")
            (cCabAlias)->(DbSkip())
            Loop    
        Endif 
        SC6->(DbGoto(_nRegSC6))
        //GAP228 -Integração Faturamento Autoware - Realizando pesquisa para confirmar existencia da ZZN DAC 16/01/2025
        If !_lCancela .And. !Empty(SC6->C6_XCODPVR)  .And. Empty(_cCodPrv) //Neste caso esta gerando com a Previsão
            //Caso não esteja posicionado 
            _lContinua := .T.
            If SC6->C6_XCODPVR <> ZZN->ZZN_CODPRV
                ZZN->(DbSetOrder(1))  //ZZN_FILIAL+ZZN_CODPRV+DTOS(ZZN_DTINC)
                If !ZZN->(MsSeek(FWxFilial("ZZN")+AllTrim(SC6->C6_XCODPVR)))
                    _lContinua := .F. 
                Endif 
                If _lContinua .And. ZZN->ZZN_STATUS $ "F_C_B_X" 
                    _lContinua := .F. 
                Endif 
            Endif 
            If _lContinua
                _cFilPrv := ZZN->ZZN_FILIAL
                _cCodPrv := ZZN->ZZN_CODPRV
            Endif     
            //Caso tenha inconsistência
            If !_lContinua
                (cCabAlias)->(DbSkip())
                Loop   
            Endif
        Endif
        //Caso esteja cancelando e esteja em Previsão tem que verificar se a Previsão esta faturada 
        //Previsão quando não faturada e ou cancelada não pode estornar
        If _lCancela .And. (cCabAlias)->(FieldPos("ZZN_STATUS")) > 0  .And. !Empty(SC6->C6_XCODPVR) .And. !(cCabAlias)->ZZN_STATUS $ "F_C_B_X"
            (cCabAlias)->(DbSkip())
            Loop   
        Endif

        SBF->(DbSetOrder(1))
        SBF->(MsSeek(FWxFilial("SBF")+(cCabAlias)->C6_LOCAL+(cCabAlias)->C6_LOCALIZ+(cCabAlias)->C6_PRODUTO+(cCabAlias)->C6_NUMSERI))
        aItePed     := {}
        aLinha      := {}
        _cChassi    := SC6->C6_CHASSI       
        if lOk
            Aadd( aLinha , { "LINPOS"     , "C6_ITEM"               , SC6->C6_ITEM } )
            Aadd( aLinha , { "AUTDELETA"  , "N"                     , Nil          } )
            Aadd( aLinha , { "C6_ITEM"    , SC6->C6_ITEM            , Nil          } )
            Aadd( aLinha , { "C6_PRODUTO" , SC6->C6_PRODUTO         , Nil          } )
            Aadd( aLinha , { "C6_QTDVEN"  , SC6->C6_QTDVEN          , Nil          } )
            Aadd( aLinha , { "C6_PRCVEN"  , (cCabAlias)->C6_PRCVEN  , Nil          } )
            Aadd( aLinha , { "C6_VALOR"   , (cCabAlias)->C6_VALOR   , Nil          } )
            Aadd( aLinha , { "C6_PRUNIT"  , SC6->C6_PRUNIT          , Nil          } )
            If (cCabAlias)->(FieldPos("C6_OPER")) > 0
                Aadd( aLinha , { "C6_OPER"    , (cCabAlias)->C6_OPER    , Nil          } )
            Else 
                Aadd( aLinha , { "C6_OPER"    ,  SC6->C6_OPER    , Nil          } )
            Endif     
            Aadd( aLinha , { "C6_TES"     , (cCabAlias)->C6_TES     , Nil          } )
            Aadd( aLinha , { "C6_QTDLIB"  , 0                       , Nil          } )
            Aadd( aLinha , { "C6_CHASSI"  , CriaVar("C6_CHASSI" )   , Nil          } )
            Aadd( aLinha , { "C6_LOCALIZ" , CriaVar("C6_LOCALIZ")   , Nil          } )
            Aadd( aLinha , { "C6_NUMSERI" , CriaVar("C6_NUMSERI")   , Nil          } )
            Aadd( aLinha , { "C6_XVLRMVT" , (cCabAlias)->C6_XVLRMVT , Nil          } )
            Aadd( aLinha , { "C6_XVLRVDA" , (cCabAlias)->C6_XVLRVDA , Nil          } )
            Aadd( aLinha , { "C6_XVLRPRD" , (cCabAlias)->C6_XVLRVDA , Nil          } )
        Else
            nPosLin := ascan(aCamBkp,{|x| x[nLinha] == (cCabAlias)->(RECNO())})
            Aadd( aLinha , { "LINPOS"     , "C6_ITEM"                 , SC6->C6_ITEM } )
            Aadd( aLinha , { "AUTDELETA"  , "N"                       , Nil          } )
            Aadd( aLinha , { "C6_ITEM"    , SC6->C6_ITEM            , Nil          } )
            Aadd( aLinha , { "C6_PRODUTO" , SC6->C6_PRODUTO           , Nil          } )
            Aadd( aLinha , { "C6_QTDVEN"  , SC6->C6_QTDVEN            , Nil          } )
            Aadd( aLinha , { "C6_PRCVEN"  , aCamBkp[nPosLin,nPosPrcV] , Nil          } )
            Aadd( aLinha , { "C6_VALOR"   , aCamBkp[nPosLin,nPosValor], Nil          } )
            Aadd( aLinha , { "C6_PRUNIT"  , SC6->C6_PRUNIT            , Nil          } )
            Aadd( aLinha , { "C6_OPER"    , aCamBkp[nPosLin,nPosOper] , Nil          } )
            Aadd( aLinha , { "C6_TES"     , aCamBkp[nPosLin,nPosTES]  , Nil          } )
            Aadd( aLinha , { "C6_QTDLIB"  , 0                         , Nil          } )
            Aadd( aLinha , { "C6_CHASSI"  , CriaVar("C6_CHASSI" )     , Nil          } )
            Aadd( aLinha , { "C6_LOCALIZ" , CriaVar("C6_LOCALIZ")     , Nil          } )
            Aadd( aLinha , { "C6_NUMSERI" , CriaVar("C6_NUMSERI")     , Nil          } )
            Aadd( aLinha , { "C6_XVLRMVT" , aCamBkp[nPosLin,nPosMvt]  , Nil          } )
            Aadd( aLinha , { "C6_XVLRVDA" , aCamBkp[nPosLin,nPosVda]  , Nil          } )
            Aadd( aLinha , { "C6_XVLRPRD" , aCamBkp[nPosLin,nPosVda]  , Nil          } )
        EndIf
        Aadd(aItePed, aLinha)

        lMsHelpAuto := .T.
        lMsErroAuto := .F.
        MSExecAuto({|a, b, c, d| MATA410(a, b, c, d)}, aCabPed, aItePed, nOPc, .F.)//Estorno
        If lMsErroAuto
            MostraErro()
            (cCabAlias)->(DbSkip())
            Loop   
        Endif
        //SC6->(DbSetOrder(1))        
        //SC6->(MsSeek(FWxFilial("SC6")+(cCabAlias)->C6_NUM+(cCabAlias)->C6_ITEM))
        SC6->(DbGoto(_nRegSC6))
        //Adiciono dados relativos a Prevsao caso seja Cancelamento // VERIFICAR QUANDO ELA FATURADA POIS PODE ESTAR EM QUALQUER STATUS NA PREVISAO DAC ***
        //If _lCancela .And. !Empty(SC6->C6_XCODPVR) 
        //Utiizar a matriz uando vem cancelamento e ou faturamento (no faturamento tem que retirar empenho para depois atualizar SC6)    
        //GAP228 -Integração Faturamento Autoware DAC 25/01/2025
        If !Empty(SC6->C6_XCODPVR) 
           Aadd ( _aPrevisao, { SC6->C6_XFILPVR, ;
                               SC6->C6_XCODPVR, ;
                               SC6->C6_CLI, ;
                               SC6->C6_LOJA, ;
                               SC6->C6_PRODUTO, ; 
                               SC6->C6_XFABMOD, ;
                               SC6->C6_QTDVEN, ;
                               SC6->C6_NUM, ;
                               SC6->C6_ITEM, ; 
                               SC6->C6_PEDCLI,; 
                               SC6->(Recno())} )
        Endif

        If SC6->(RecLock("SC6",.F.))
            SC6->C6_LOCALIZ = Criavar("C6_LOCALIZ")
            SC6->C6_CHASSI  = Criavar("C6_CHASSI" )
            SC6->C6_NUMSERI = Criavar("C6_NUMSERI")
            //GAP228 -Integração Faturamento Autoware  DAC 02/10/2024
            SC6->C6_XRESSTA =  If(!Empty(SC6->C6_XCODPVR), _cRetNPrevisao, _cRetGravado)
            SC6->(MsUnlock())
        Endif     
        SDC->(DbSetOrder(3))
        If (cCabAlias)->VRJ_STATUS $ "A|F" .And. ;                
            !SDC->(MsSeek(FWxFilial("SDC")+SC6->C6_PRODUTO+SC6->C6_LOCAL+SC6->C6_LOTECTL+SC6->C6_NUMLOTE+SC6->C6_LOCALIZ+SC6->C6_NUMSERI+"SC6"))
            //GAP228 -Integração Faturamento Autoware - Melhor Performance 
            If (cCabAlias)->(FieldPos("NREGVRK")) > 0 .And. (cCabAlias)->NREGVRK > 0 
                cQuery := "" 
                cQuery +=  CrLf +  " UPDATE " + RetSqlName("VRK")+ " VRK"
                cQuery +=  CrLf +  " SET VRK.VRK_CHASSI = '" + CriaVar("C6_CHASSI" ) + "'  "
                cQuery +=  CrLf +  " WHERE VRK.R_E_C_N_O_ = "+Str((cCabAlias)->NREGVRK)+" "
            Else 
                    cQuery := ""
                    cQuery += CrLf + " UPDATE " + RetSqlName("VRK") + " VRK "                                                                           
                    cQuery += CrLf + " SET VRK.VRK_CHASSI = '" + CriaVar("C6_CHASSI" ) + "'  "
                    cQuery += CrLf + "      WHERE   VRK.VRK_FILIAL = '" + FWxFilial("VRK") + "' "
                    cQuery += CrLf + "          AND VRK.VRK_NUMTRA = '  ' 
                    cQuery += CrLf + "          AND VRK.VRK_ITETRA = ' ' "
                    cQuery += CrLf + "          AND VRK.VRK_PEDIDO||VRK.VRK_ITEPED = (SELECT VRK1.VRK_PEDIDO||VRK1.VRK_ITEPED "
                    cQuery += CrLf + "                               FROM " + RetSqlName("VRJ") + " VRJ "
                    cQuery += CrLf + "                               INNER JOIN "
                    cQuery += CrLf + "                               "+RetSqlName("VRK")+" VRK1 ON VRK1.VRK_FILIAL = '" + FWxFilial("VRK") + "' "
                    cQuery += CrLf + "                                                         AND VRK1.VRK_PEDIDO = VRJ.VRJ_PEDIDO   "
                    cQuery += CrLf + "                                                         AND VRK1.D_E_L_E_T_ = ' ' "
                    //GAP228 - Importação Autoware DAC 31/03/2025
                    If !Empty(SC6->C6_XIDITEM)
                        cQuery += CrLf + "			                                            AND VRK1.VRK_XID  "+AllTrim(SC6->C6_XIDITEM) 
                    Endif
                    cQuery += CrLf + "                               WHERE VRJ.VRJ_FILIAL  = '" + FWxFilial("VRJ")                        + "' "
                    cQuery += CrLf + "                                 AND VRJ.VRJ_CODCLI  = '" + SC5->C5_CLIENTE                       + "' "
                    cQuery += CrLf + "                                 AND VRJ.VRJ_LOJA    = '" + SC5->C5_LOJACLI                       + "' "
                    cQuery += CrLf + "                                 AND VRJ.VRJ_PEDCOM  = '" + SC6->C6_PEDCLI                        + "' "
                    cQuery += CrLf + "                                 AND VRK1.VRK_ITEPED = '" + StrZero(Val(Alltrim(SC6->C6_ITEM)),3) + "' "
                    cQuery += CrLf + "                                 AND VRJ.D_E_L_E_T_  = ' ')                                          "
            Endif
            nStatus := TCSqlExec(cQuery)
            If (nStatus < 0)
                MsgStop("TCSQLError() " + TCSQLError(), "Atualizacao Empenho VRK")
            EndIf
            _nQtdeEstorno ++
            (cCabAlias)->(DbSkip())
        Endif
    EndDo
//Caso após o cancelamento carregos dados referente a previsão cancelar a previzão
    If _lCancela .And. Len(_aPrevisao) > 0 
        XZFAT9CPRV(_aPrevisao)
    //Caso tenha sido localizado a Previsão
    ElseIf !_lCancela .And. !Empty(_cCodPrv)
        cQuery := "" 
        cQuery += CrLf +  " UPDATE "+RetSqlName("SC6") +" SC6 "                                                                           
        cQuery += CrLf +  " SET SC6.C6_QTDLIB        =  1 "
        cQuery += CrLf +  " WHERE SC6.D_E_L_E_T_ =   ' ' "  
        cQuery += CrLf +  "     AND SC6.C6_FILIAL   = '"+FWxFilial("SC6")+"' "
        cQuery += CrLf +  "     AND SC6.C6_XFILPVR  = '"+_cFilPrv+"' "
        cQuery += CrLf +  "     AND SC6.C6_XCODPVR  = '"+_cCodPrv+"' "
        cQuery += CrLf +  "     AND SC6.C6_CHASSI   <>  ' ' "
        cQuery += CrLf +  "     AND SC6.C6_QTDLIB   =  0 "
        nStatus := TCSqlExec(cQuery)
        If (nStatus < 0)
            MsgStop("TCSQLError() " + TCSQLError(), "Atualizacao Quantidade Liberada")
        EndIf
    Endif    
Return(.T.)

/*
=======================================================================================
Programa.:             fConsNSeri 
Autor....:              
Data.....:              
Descricao / Objetivo:   
=======================================================================================
*/
Static Function fConsNSeri(cCabAlias,cCabTable,oCabTable,oSay)
Local   cChassi   As Character
    A440Stok(NIL,"A410")
    cChassi := GdFieldGet("C6_NUMSERI",1)
    If Len(aCols) <> 0 .And. (cChassi <> (cCabAlias)->C6_NUMSERI .Or. cChassi<> (cCabAlias)->C6_CHASSI) .And. !Empty(Alltrim(cChassi))
        fAtuPeds(cCabAlias,oSay,cCabTable,oCabTable,SC5->C5_NUM,cChassi)
    EndIf
Return(.T.)

/*
=======================================================================================
Programa.:            fVldCampo  
Autor....:              
Data.....:              
Descricao / Objetivo:  Faz a Validacao dos campos e atualizandu-os
=======================================================================================
*/

Static Function fVldCampo(cCabAlias,oSay,cCabTable,oCabTable)
Local bAction1
Local bAction2
Local bWhile
Local bCond

Local lRetorno  As Logical

//Local cAliPed   As Character
Local cArqQry   As Character
Local cCampo    As Character
//Local cCodMar   As Character
Local cConteudo As Character
//Local cModVei   As Character
Local cQuery    As Character
//Local cRetTES   As Character
Local cSeek     As Character
//Local cSegMod   As Character
//Local cVar      As Character

//Local nValPre   As Numeric
//Local nValTab   As Numeric
//Local nValMov   As Numeric
Local nX        As Numeric
Local _nPos     As Numeric
Local aArea     As Array
Local aSC5Area  As Array
Local aSC6Area  As Array
Local aNoFields As Array

Private N         As Numeric
Private aHeader	  As Array
Private oGrade    As Object
Private Altera    As Logical
Private Inclui    As Logical

    cConteudo   := &( ReadVar())
    cCampo      := ReadVar()
    lRetorno    := .t.
    RecLock( cCabAlias,.F. )
    (cCabAlias)->LUPD := "T" 
    (cCabAlias)->(MsUnLock())

    If Upper(Alltrim(cCampo)) == "C5_CONDPAG"
        SE4->(DbSetOrder(1)) ; lRetorno := SaldoSBFSE4->( MsSeek( FWxFilial("SE4") + cConteudo ) )
    ElseIf Upper(Alltrim(cCampo)) == "C5_NATUREZ"
        SED->(DbSetOrder(1)) ; lRetorno := SED->( MsSeek( FWxFilial("SED") + cConteudo ) )
    ElseIf Upper(Alltrim(cCampo)) == "C6_NUMSERI"
        SBF->(DbSetOrder(1))
        lRetorno := SBF->(MsSeek(FWxFilial("SBF") + (cCabAlias)->C6_LOCAL + (cCabAlias)->C6_LOCALIZ + (cCabAlias)->C6_PRODUTO + cConteudo))
        If lRetorno .And. SaldoSBF(.F.,"SBF",.F.,.F.,.F.) <= 0
            Help(" ",1,"SALDOLOCLZ")
            lRetorno := .F.
        EndIf
    ElseIf Upper(Alltrim(cCampo)) $ "C6_XVLRPRD|C6_TES|C6_XVLRMVT|C6_OPER"
        aHeader := {}
        aHeader := aClone(aHeaderAux)
        aCols   := {{}}
        For nX := 1 to Len(aHeader)
            aadd(aCols[1],(cCabAlias)->&(aHeader[nX,1]) )
        Next nX
        aadd(aCols[1],.T. )
        N := 1
        //GAP228 - Importação Autoware DAC 31/03/2025
        
        If Upper(Alltrim(cCampo)) == "C6_OPER"
            lRetorno := ExistCpo("SX5","DJ"+cConteudo)
            If lRetorno
                SB1->(DbSetOrder(1)) 
                SB1->(MsSeek(FWxFilial("SB1")+(cCabAlias)->C6_PRODUTO))
                cRetTES := ""
                cRetTES := MaTesInt(2,cConteudo, (cCabAlias)->C5_CLIENTE, (cCabAlias)->C5_LOJACLI,"C", (cCabAlias)->C6_PRODUTO)

                If Empty(Alltrim(cRetTES))
                    Help("",1,"Nao foi encontrado TES para o tipo de operacao informado.",,"Pedido nao sera alterado.",1,0)
                    lRetorno := .F.
                Else
                    (cCabAlias)->(RecLock(cCabAlias),.F.)
                    (cCabAlias)->C6_OPER := cConteudo
                    (cCabAlias)->C6_TES  := cRetTES
                    (cCabAlias)->(MsUnLock())
                EndIf

            EndIf
        Else
            lRetorno := .t.
        EndIf
        if lRetorno
            if Upper(Alltrim(cCampo)) $ "C6_TES|C6_OPER"
                SF4->(DbSetOrder(1))
                if Upper(Alltrim(cCampo)) $ "C6_OPER"  
                    if !SF4->(MsSeek(FWxFilial("SF4") + (cCabAlias)->C6_TES))
                        lRetorno := .F.
                    Else 
                        lRetorno := .T.
                    endif
                Elseif !SF4->(MsSeek(FWxFilial("SF4")+cConteudo))
                    lRetorno := .F.
                else
                    lRetorno := .T.
                endIf

                If lRetorno
                    nValPre :=  (cCabAlias)->C6_XPRCTAB
                    reclock(cCabAlias,.f.)
                        (cCabAlias)->C6_XVLRPRD := (cCabAlias)->C6_XPRCTAB
                    (cCabAlias)->(MsUnlock())
                EndIf
            Else
                nValPre := iif(ReadVar() == "C6_XVLRPRD" , &( ReadVar()), (cCabAlias)->C6_XVLRPRD )
            EndIf
        EndIf
        if lRetorno
            cCodMar := (cCabAlias)->C6_XCODMAR
            cModVei := (cCabAlias)->C6_XMODVEI
            cSegMod := (cCabAlias)->C6_XSEGMOD
            nValTab := (cCabAlias)->C6_XPRCTAB
            nValMov := iif(ReadVar() == "C6_XVLRMVT" , &( ReadVar()), (cCabAlias)->C6_XVLRMVT )
            lCalMov := ReadVar() == "C6_XVLRMVT"
            if !lCalMov 
                VlrPret(cCodMar, cModVei, cSegMod, nValTab, nValPre,nValMov,cCabAlias,lCalMov, /*_cCampo*/, (cCabAlias)->C6_OPER)
            Else
                AtuMOv(nValMov)
            endif
            lRetorno := .T.
        endif
        
    ElseIf Upper(Alltrim(cCampo)) == "C6_LOCALIZ"
        SC5->(DbSetOrder(1)) ; SC5->(MsSeek(FWxFilial("SC5")+(cCabAlias)->C6_NUM                     ))
        SC6->(DbSetOrder(1)) ; SC6->(MsSeek(FWxFilial("SC6")+(cCabAlias)->C6_NUM+(cCabAlias)->C6_ITEM))
        aArea     := GetArea()
        aSC5Area  := SC5->(GetArea())
        aSC6Area  := SC6->(GetArea())
        aHeader	  := {}
        aCols	  := {}
        cSeek     := FWxFilial("SC6")+SC5->C5_NUM
        bWhile    := {|| C6_FILIAL+C6_NUM }
        cQuery    := ""
        bCond     := {|| .T. }
        bAction1  := {|| .T. }
        bAction2  := {|| .T. }
        aNoFields := {"C6_NUM","C6_QTDEMP","C6_QTDENT","C6_QTDEMP2","C6_QTDENT2"}		// Campos que nao devem entrar no aHeader e aCols
        cArqQry   := "SC6"
        Altera    := .T.
        Inclui    := .F.
        N         := 1
        oGrade	  := MsMatGrade():New('oGrade',,"C6_QTDVEN",,"a410GValid()",;
                            {{VK_F4,{|| A440Saldo(.T.,oGrade:aColsAux[oGrade:nPosLinO][aScan(oGrade:aHeadAux,{|x| AllTrim(x[2])=="C6_LOCAL"})])}} },;
                            {{"C6_QTDVEN",.T., {{"C6_UNSVEN",{|| ConvUm(AllTrim(oGrade:GetNameProd(,nLinha,nColuna)),aCols[nLinha][nColuna],0,2) } }} },;
                             {"C6_QTDLIB" , NIL , NIL },;
                             {"C6_QTDENT" , NIL , NIL },;
                             {"C6_ITEM"	  , NIL , NIL },;
                             {"C6_OPC"	  , NIL , NIL },;
                             {"C6_BLQ"	  , NIL , NIL },;
                             {"C6_NUMOP"  , NIL , NIL },;
                             {"C6_ITEMOP" , NIL , NIL },;
                             {"C6_UNSVEN" , NIL , {{"C6_QTDVEN",{|| ConvUm(AllTrim(oGrade:GetNameProd(,nLinha,nColuna)),0,aCols[nLinha][nColuna],1) }}} };
                            })
        SC5->(DbSetOrder(1))
        SC5->(MsSeek(FWxFilial("SC5")+(cCabAlias)->C6_NUM))
        RegToMemory( "SC5", .F., .F. )
        DbSelectArea("SC6")
        DbSetOrder(1)
        cQuery := CrLf + " SELECT * "
        cQuery += CrLf + " FROM " + RetSqlName("SC6") + " SC6 "
        cQuery += CrLf + " WHERE SC6.C6_FILIAL  = '" + FWxFilial("SC6")       + "' AND "
        cQuery += CrLf + "       SC6.C6_NUM     = '" + (cCabAlias)->C6_NUM  + "' AND "
        cQuery += CrLf + "       SC6.C6_ITEM    = '" + (cCabAlias)->C6_ITEM + "' AND "
        cQuery += CrLf + "       SC6.D_E_L_E_T_ = ' ' "
        cQuery += CrLf + " ORDER BY " + SqlOrder(SC6->(IndexKey()))
        DbSelectArea("SC6")
        //DbCloseArea()
        FillGetDados(4,"SC6",1,cSeek,bWhile,{{bCond,bAction1,bAction2}},aNoFields,/*aYesFields*/,/*lOnlyYes*/,cQuery,/*bMontCols*/,.F.,/*aHeaderAux*/,/*aColsAux*/,{|| AfterCols(cArqQry) },/*bBeforeCols*/,/*bAfterHeader*/,"SC6")
        lRetorno := .t. //VldLocaliz( "A440" )  
        If !lRetorno
            Help(" ",1,"SALDOLOCLZ")
            lRetorno := .F.
        Else
            fConsNSeri(cCabAlias,cCabTable,oCabTable,oSay)
        EndIf
    ElseIf Upper(Alltrim(cCampo)) == "C5_XMENSER"
        lRetorno := .T.

    EndIf

    If lRetorno .And. Upper(Alltrim(cCampo)) != "C6_LOCALIZ"
        //Begin Transaction 
            SC5->(DbSetOrder(1))
            SC5->(MsSeek(FWxFilial("SC5")+(cCabAlias)->C6_NUM))
            (cCabAlias)->(RecLock(cCabAlias),.F.)
            //GAP228 IMPORTAÇÃO AUTOWARE  - DAC - 01/04/2025
            //&("(cCabAlias)->"+cCampo) := cConteudo
            _nPos := (cCabAlias)->(FieldPos(cCampo)) 
            (cCabAlias)->(FieldPut(_nPos, cConteudo ))
            (cCabAlias)->(MsUnLock())
            If !Empty(Alltrim((cCabAlias)->C6_NUMSERI))
                fAtuPeds(cCabAlias,oSay,cCabTable,oCabTable,SC5->C5_NUM,(cCabAlias)->C6_NUMSERI)
            EndIf
        //End Transaction 
    ElseIf Upper(Alltrim(cCampo)) != "C6_LOCALIZ"
        If Upper(Alltrim(cCampo)) != "C6_OPER"
            //Help("",1,"RECNOIS")
        EndIf
        SC5->(DbSetOrder(1)) ; SC5->(MsSeek(FWxFilial("SC6")+(cCabALias)->C6_NUM+(cCabAlias)->C6_ITEM))
        SC5->(DbSetOrder(1)) ; SC6->(MsSeek(FWxFilial("SC6")+(cCabALias)->C6_NUM                     ))
        /*
        cVar    := ReadVar()
        cAliPed := "S"+Left(cVar,2)
        cVar    := cVar+" := "+cAliPed+"->"+cCampo
        &(cVar)
        cVar    := ("(cCabAlias)->"+cCampo+":= "+cAliPed+"->"+cCampo)
        &(cVar)
        */
        If RecLock( cCabAlias,.F. )
            _nPos := (cCabAlias)->(FieldPos(cCampo)) 
            (cCabAlias)->(FieldPut(_nPos, SC6->(FieldGet(FieldPos(cCampo))) ))
            (cCabAlias)->(MsUnLock())
        Endif
    EndIf

    if lRetorno 
        If RecLock( cCabAlias,.F. )
            (cCabAlias)->LUPD := "F" 
            (cCabAlias)->(MsUnLock())
        Endif
    EndIf
Return(lRetorno)


/*
=======================================================================================
Programa.:              fVisuPed
Autor....:              
Data.....:              
Descricao / Objetivo: Monta tela para Visualizacao dos Pedidos de Vendas  
=======================================================================================
*/
Static Function fVisuPed(cCabAlias,aRotina,nOpc,oSay,cCabTable,oCabTable)
Local lRetorno    As Logical
Local nRecno      As numeric
Local nY          As numeric
Local aArea       As Array
Local aRotina2    As Array
Local aRotina3    As Array
Local aCabPed     As Array
Local aItePed     As Array
Local aLinha      As Array
Local cCampo      As Character
Local cQuery      As Character

Private cCadastro   As Character
Private Inclui      As Logical
Private	Altera      As Logical
Private lMsHelpAuto As Logical
Private lMsErroAuto As Logical
Private l410Auto    As Logical

    nRecno    := (cCabAlias)->(Recno())
    lRetorno  := .F.
    cCadastro := "Atualizacao de Pedidos de Venda"
    aRotina2  := {{"Incluir","A410Barra",0,3},;//"Incluir"
    			  {"Alterar","A410Barra",0,4}} //"Alterar"
    
    aRotina3  := {{OemToAnsi("Deleta" ),"A410Deleta",0,5,21,NIL},;//"Deleta"
    			  {OemToAnsi("Residuo"),"Ma410Resid",0,2,0,NIL }} //"Residuo"
    
    aRotina := {{OemToAnsi("Pesquisar"       ),"AxPesqui"		                                                  ,0,1,0 ,.F.},;//"Pesquisar"
    			{OemToAnsi("Visual"          ),"A410Visual"	                                                      ,0,2,0 ,NIL},;//"Visual"
    			{OemToAnsi("Incluir"         ),"A410Inclui"	                                                      ,0,3,0 ,NIL},;//"Incluir"
    			{OemToAnsi("Alterar"         ),"A410Altera"	                                                      ,0,4,20,NIL},;//"Alterar"
    			{OemToAnsi("Excluir"         ),IIf((Type("l410Auto") <> "U" .And. l410Auto),"A410Deleta",aRotina3),0,5,0 ,NIL},;//"Excluir"
    			{OemToAnsi("Cod.barra"       ),aRotina2 		                                                  ,0,3,0 ,NIL},;//"Cod.barra"
    			{OemToAnsi("Copia"           ),"a410PCopia('SC5',SC5->(RecNo()),4)"	                              ,0,6,0 ,NIL},;//"Copia"
    			{OemToAnsi("Dev. Compras"    ),"A410Devol('SC5',SC5->(RecNo()),4)" 	                              ,0,3,0 ,.F.},;//"Dev. Compras"
    			{OemToAnsi("Prep.Doc.SaÃ­da"  ),"Ma410PvNfs"	                                                      ,0,2,0 ,NIL},;//"Prep.Doc.SaÃ­da"
    			{OemToAnsi("Tracker Contabil"),"CTBC662"                                                          ,0,7,0 ,Nil},;//"Tracker Contabil"
    			{OemToAnsi("Legenda"         ),"A410Legend"	                                                      ,0,1,0 ,.F.}} //"Legenda"
    
    aArea := GetArea()
    SC5->(DbSetOrder(1))
    //Não localizando posso retornar
    //If cCabAlias == "SC5" .Or. SC5->(MsSeek(FWxFilial("SC5")+(cCabAlias)->C6_NUM))
    If cCabAlias <> "SC5" .Or. !SC5->(MsSeek(FWxFilial("SC5")+(cCabAlias)->C6_NUM))
        Return Nil 
    Endif 
    If nOpc == 2
        Inclui := .F. ;Altera := .F.
        A410Visual("SC5",SC5->(Recno()),nOpc)
    ElseIf nOpc == 3
        lRetorno := A410Inclui("SC5",SC5->(Recno()),nOpc)
        If lRetorno .And. cCabAlias <> "SC5"
            cQuery := ""
            cQuery += " INSERT INTO " + cCabTable + " "
            cQuery += CrLf + " ("

            For nY := 1 To Len(aCabCampos)
                If  Upper(Alltrim(aCabCampos[nY])) <> "C9_SEQUEN"  .And. Upper(Alltrim(aCabCampos[nY])) <> "C9_NFISCAL" .And.;
                    Upper(Alltrim(aCabCampos[nY])) <> "C9_SERIENF" .And. Upper(Alltrim(aCabCampos[nY])) <> "C5_XMENSER"
                    
                    cQuery += aCabCampos[nY]+","
                
                EndIf
            Next nY

            cQuery += CrLf + " D_E_L_E_T_,R_E_C_N_O_) "
            cQuery += CrLf + " SELECT '  ' C6_OK    , "
            cQuery += CrLf + " ' '         C6_STATUS, "
            
            For nY := 1 To Len(aCabCampos)
            
                If  Upper(Alltrim(aCabCampos[nY])) <> "C6_OK"      .And. Upper(Alltrim(aCabCampos[nY])) <> "CC_STATUS"  .And.;
                    Upper(Alltrim(aCabCampos[nY])) <> "C9_SEQUEN"  .And. Upper(Alltrim(aCabCampos[nY])) <> "C9_NFISCAL" .And.;
                    Upper(Alltrim(aCabCampos[nY])) <> "C9_SERIENF" .And. Upper(Alltrim(aCabCampos[nY])) <> "C5_XMENSER"
            
                    If Left(aCabCampos[nY],3) == "C6_" ; cQryAlias := "SC6." ; EndIf
                    If Left(aCabCampos[nY],3) == "C5_" ; cQryAlias := "SC5." ; EndIf
                    If Left(aCabCampos[nY],3) == "A1_" ; cQryAlias := "SA1." ; EndIf
                    If Left(aCabCampos[nY],3) == "B1_" ; cQryAlias := "SB1." ; EndIf
                    If Left(aCabCampos[nY],3) == "F4_" ; cQryAlias := "SF4." ; EndIf
            
                    cQuery +=  CrLf + " " + (cQryAlias+aCabCampos[nY])+", "
            
                EndIf
            
            Next
            
            cQuery += CrLf + "        ' ' AS D_E_L_E_T_  , "
            cQuery += CrLf + "        ROW_NUMBER() OVER (ORDER BY SC6.C6_FILIAL,SC5.C5_CLIENTE,SC5.C5_LOJACLI,SC6.C6_PRODUTO)  R_E_C_N_O_  "
            cQuery += CrLf + " FROM "+RetSqlName("SC6")+" SC6 "
            
            cQuery += CrLf + "      INNER JOIN " + RetSqlName("SC5") + " SC5 "
            cQuery += CrLf + "              ON  SC6.C6_FILIAL   = SC5.C5_FILIAL "
            cQuery += CrLf + "              AND SC6.C6_NUM      = SC5.C5_NUM "
            cQuery += CrLf + "              AND SC6.D_E_L_E_T_  = SC5.D_E_L_E_T_ "
            
            cQuery += CrLf + "      INNER JOIN " + RetSqlName("SA1") + " SA1 
            cQuery += CrLf + "              ON  SC5.C5_CLIENTE  = SA1.A1_COD "
            cQuery += CrLf + "              AND SC5.C5_LOJACLI  = SA1.A1_LOJA "
            cQuery += CrLf + "              AND SC5.D_E_L_E_T_  = SA1.D_E_L_E_T_ "
            
            cQuery += CrLf + "      INNER JOIN " + RetSqlName("SB1") + " SB1 
            cQuery += CrLf + "              ON  SC6.C6_PRODUTO  = SB1.B1_COD "
            cQuery += CrLf + "              AND SC6.D_E_L_E_T_  = SB1.D_E_L_E_T_ "
            
            cQuery += CrLf + "      INNER JOIN " + RetSqlName("SF4") + " SF4 "
            cQuery += CrLf + "              ON  SC6.C6_TES      = SF4.F4_CODIGO "
            cQuery += CrLf + "              AND SC6.D_E_L_E_T_  = SF4.D_E_L_E_T_ "
            
            cQuery += CrLf + " WHERE   SC6.C6_FILIAL  = '" + FWxFilial("SC6") + "' "
            cQuery += CrLf + "     AND SC5.C5_NUM     = '" + SC5->C5_NUM    + "' "
            cQuery += CrLf + "     AND SC5.C5_TIPO    = 'N' "
            cQuery += CrLf + "     AND SC6.C6_QTDVEN  > SC6.C6_QTDENT "
            cQuery += CrLf + "     AND SC6.C6_NOTA    = ' ' "
            cQuery += CrLf + "     AND SC6.C6_BLQ     = ' ' "
            cQuery += CrLf + "     AND SB1.B1_GRUPO   = 'VEIA' "
            cQuery += CrLf + "     AND SF4.F4_DUPLIC  = 'S' "
            cQuery += CrLf + " 	   AND SC6.D_E_L_E_T_ = ' ' "
            cQuery += CrLf + " ORDER BY SC6.C6_FILIAL,SC5.C5_CLIENTE,SC5.C5_LOJACLI,SC6.C6_PRODUTO "
            
            nStatus := TCSqlExec(cQuery)
            fAtuPeds(cCabAlias,oSay,cCabTable,oCabTable,SC5->C5_NUM)

        EndIf
    ElseIf nOpc == 4
        Inclui := .F. ;Altera := .T.
        SC6->(DbSetOrder(1))
        SC6->(MsSeek(FWxFilial("SC6")+SC5->C5_NUM))
        lRetorno := A410Altera("SC5",SC5->(Recno()),nOpc)
        If lRetorno 
            fAtuPeds(cCabAlias,oSay,cCabTable,oCabTable,SC5->C5_NUM,SC6->C6_NUMSERI)
        EndIf
    ElseIf nOpc == 5
        If FWAlertYesNo("O pedido esta liberado para faturamento. Deseja continuar?", "Exclusao de Pedido")
            //Begin Transaction
                aCabPed := {}
                For nY := 1 To SC5->(FCount())
                    cCampo  := SC5->(FieldName(nY))
                    Aadd(aCabPed, {cCampo,&("SC5->"+cCampo), Nil})
                Next
                SC6->(DbSetOrder(1))        
                SC6->(MsSeek(FWxFilial("SC6")+(cCabAlias)->C6_NUM+(cCabAlias)->C6_ITEM))

                l410Auto := .T.
                aItePed  := {}
                aLinha   := {}

                Aadd( aLinha , { "LINPOS"     , "C6_ITEM"              , SC6->C6_ITEM } )
                Aadd( aLinha , { "AUTDELETA"  , "N"                    , Nil          } )
                Aadd( aLinha , { "C6_PRODUTO" , SC6->C6_PRODUTO        , Nil          } )
                Aadd( aLinha , { "C6_QTDVEN"  , SC6->C6_QTDVEN         , Nil          } )
                Aadd( aLinha , { "C6_PRCVEN"  , SC6->C6_PRCVEN         , Nil          } )
                Aadd( aLinha , { "C6_VALOR"   , SC6->C6_VALOR          , Nil          } )
                Aadd( aLinha , { "C6_PRUNIT"  , SC6->C6_PRUNIT         , Nil          } )
                Aadd( aLinha , { "C6_TES"     , SC6->C6_TES            , Nil          } )
                Aadd( aLinha , { "C6_QTDLIB"  , 0                      , Nil          } )
                Aadd( aLinha , { "C6_CHASSI"  , CriaVar("C6_CHASSI" )  , Nil          } )
                Aadd( aLinha , { "C6_LOCALIZ" , CriaVar("C6_LOCALIZ")  , Nil          } )
                Aadd( aLinha , { "C6_NUMSERI" , CriaVar("C6_NUMSERI")  , Nil          } )
                Aadd(aItePed, aLinha)
                If !fLibSB2((cCabAlias)->C6_PRODUTO, (cCabAlias)->C6_LOCAL)
                    Return()
                EndIf

                MSExecAuto({|a, b, c, d| MATA410(a, b, c, d)}, aCabPed, aItePed, 4 , .F.)
                If lMsErroAuto
                    MostraErro()
                    //DisarmTransaction()
                    Return()
                EndIf

                l410Auto := .F.
                A410Deleta("SC5",SC5->(Recno()),nOpc)
                SC5->(DbSetOrder(1))
                SC5->(DbGoTop())
                If !SC5->(MsSeek(FWxFilial("SC5")+(cCabAlias)->C6_NUM))
                    (cCabAlias)->(DbGoTo(nRecno))
                    If RecLock(cCabAlias,.F.)
                        (cCabAlias)->(DbDelete())
                        (cCabAlias)->(MsUnLock())
                    Endif 
                    (cCabAlias)->(DbGoTop())
                    DBCommitAll()
                Else
                    //DisarmTransaction()
                EndIf
            //End Transaction 
        EndIf
    EndIf
RestArea(aArea)
Return Nil


/*
=======================================================================================
Programa.:            fAtuPeds  
Autor....:              
Data.....:              
Descricao / Objetivo: Faz a Atrualizacao dos Pedidos de Vendas  
=======================================================================================
*/
//fAtuPeds(cCabAlias,oSay,cCabTable,oCabTable,cNumPed,cChassi, _aPrevisao)
Static Function fAtuPeds(cCabAlias, oSay, cCabTable, oCabTable, cNumPed, cChassi, _aPrevisao, _nQtdeItem) 
Local cQuery                        As Character
Local cTmpAlias                     As Character
Local cConteudo                     As Character
Local cTrbAlias                     As Character
Local cNumSerie                     As Character
Local aCampos                       As Array
Local aCabPed                       As Array
Local aItePed                       As Array
Local aLinha                        As Array
Local aArea                         As Array
Local nY                            As Numeric
Local nQtdLib                       As Numeric
Local nPosicao                      As Numeric
Local nStatus                       As Numeric
Local nRecno                        As Numeric
Local lLibPed                       As Logical
Local lRetorno                      As Logical
Local _lPrevisao                    As Logical
//Local _cLocal                   As Character
//Local _cNum                     As Character
//Local _cItem                    As Character
Local _cCC_STATUS                   As Character
Local nLinhas                       As Numeric
Local _nRegSC5          := 0        As Numeric
Local _nRegSC6          := 0        As Numeric
Local _nRegVRK          := 0        As Numeric
Local _nQtdeEmpenho     := 0        As Numeric
Local _cStatusNOK       := "466"    As Character
Local _cStatusEmp       := "110"    As Character   //indica empenho
Local _cStatusPrevisao  := "120"    As Character    //item em previsao sem Empenho
Local _cStatusNPrevisao := "121"    As Character    //item em previsao sem Empenho
Local _lJob 		    := IsBlind() As Logical
//Local _nTamItVRK 		:= TamSX3("VRK_ITEPED")[1]							As Numeric

Default _aPrevisao  := {}   //  ter um retorno da funcao GAP167  Previsao de Faturamento
Default _nQtdeItem  := 0 

Private lMsHelpAuto             As Logical
Private lMsErroAuto             As Logical
Private lLiber                  As Logical
Private lParcial                As Logical
Private lTrans                  As Logical
Private lCredito                As Logical
Private lEstoque                As Logical
Private lAvCred                 As Logical
Private lAvEst                  As Logical
Private lItLib                  As Logical
Public  nLinPos                 As Numeric

    //aCampos     := {"VV1.VV1_FILIAL,","SBF.BF_PRODUTO,","VV1.VV1_CHASSI,","VV1.VV1_CODMAR,","VV1.VV1_MODVEI,","VV1.VV1_SEGMOD,",;
    //                "VV1.VV1_FABMOD,","VV1.VV1_CORVEI,","SBF.BF_LOCAL,"  ,"SBF.BF_LOCALIZ,","SBF.BF_QUANT,"}
    //DAC 16/05/2024
    aCampos     := {"VV1.VV1_FILIAL",;
                    "SBF.BF_PRODUTO",;
                    "VV1.VV1_CHASSI",;
                    "VV1.VV1_CODMAR",;
                    "VV1.VV1_MODVEI",;
                    "VV1.VV1_SEGMOD",;
                    "VV1.VV1_FABMOD",;
                    "VV1.VV1_CORVEI",;
                    "SBF.BF_LOCAL"  ,;
                    "SBF.BF_LOCALIZ",;
                    "SBF.BF_QUANT"}


    cTmpAlias   := GetNextAlias()
    cTrbAlias   := GetNextAlias()
    cQuery      := ""
    aArea       := GetArea()
    nY          := 1
    nOPc        := 4
    lRetorno    := .T.
    nLinhas     := 1

    _lPrevisao := FWIsInCallStack("U_XZFT19EP") 

    //Se nao existir variavel e ou a mesma for de previsao zerar
    If Type("nLimChassi") <> "N" .Or. _lPrevisao
        nLimChassi := 0
    Endif

    //Nao esta retornando a quantidade de chassi quando e zerada, ajustado no While DAC 16/05/2024
    //Atualizacao realizada pela Totvs, acrescentada na logica DAC 14/05/2024
    //if nLimChassi == 0
    //    nLimChassi := (cCabALias)->(LastRec())
    //EndIf
   
    If !Empty(Alltrim(cNumPed))
        (cCabAlias)->(DbSetFilter( { || C6_NUM == cNumPed }, 'C6_NUM == "'+cNumPed+'"' ) )
    EndIf
    (cCabAlias)->(DbGoTop())

    //Atualizacao realizada pela Totvs, acrescentada na logica DAC 14/05/2024
    //While (cCabAlias)->(!Eof())
    //While (cCabAlias)->(!Eof()) .and. nLinhas <= nLimChassi
    //Alterado DAC nao estava atualizando a contagem de registro com LastRec 
    While (cCabAlias)->(!Eof()) .and. If(nLimChassi > 0, nLinhas <= nLimChassi,.T.)
        //GAP228 -Integração Faturamento Autoware  DAC 02/10/2024
        //Atingiu a quantidade solicitada
        If _lPrevisao .And. _nQtdeItem > 0 .And. _nQtdeItem == _nQtdeEmpenho  
            Exit
        Endif
        If !_lJob .And. ValType(oSay) <> "U"
            oSay:SetText("Preparando pedido: " + (cCabAlias)->C6_NUM+" ...")
   	        ProcessMessage()
        Endif    
        //if (cCabAlias)->LUPD <> "T"
        if (cCabAlias)->LUPD == "T"
            (cCabAlias)->(DbSkip())
            Loop
        Endif    

        cNumSerie := ""
        SC5->(DbSetOrder(1))        
        If !SC5->(MsSeek(FWxFilial("SC5")+(cCabAlias)->C6_NUM))
            (cCabAlias)->(DbSkip())
            Loop
        Endif
        _nRegSC5 := SC5->(Recno())
        SC6->(DbSetOrder(1))        
        //GAP228 -Integração Faturamento Autoware  DAC 10/01/2024
        If (cCabAlias)->(FieldPos("NREGSC6")) > 0 .And. (cCabAlias)->NREGSC6 > 0 
            SC6->(DbGoto((cCabAlias)->NREGSC6))
        Else 
            If !SC6->(MsSeek(FWxFilial("SC6") + (cCabAlias)->C6_NUM + (cCabAlias)->C6_ITEM))
                (cCabAlias)->(DbSkip())
                Loop
            Endif
        Endif 
        _nRegSC6 := SC6->(Recno())
        //GAP228 -Integração Faturamento Autoware  DAC 10/01/2024
        //Caso exista ref reposicionar 
        If (cCabAlias)->(FieldPos("NREGVRK")) > 0 .And. (cCabAlias)->NREGVRK > 0 
            VRK->(DbGoto((cCabAlias)->NREGVRK))
            _nRegVRK := VRK->(Recno())
        Endif 

        //GAP167  Previsao de Faturamento
        //no caso de previsao nao locar temporario
        If !_lPrevisao
            If !Empty(Alltrim(cNumPed)) .and. (cCabAlias)->LUPD == "T"
                //Begin Transaction
                    cNumSerie := If(ValType(cChassi) <> "U" , cChassi, SC6->C6_CHASSI)
                    //SC5->(DbSetOrder(1))        
                    //SC5->(MsSeek(FWxFilial("SC5")+(cCabAlias)->C6_NUM))
                    SC5->(DbGoto(_nRegSC5))
                    aCabPed := {}
                    For nY := 1 To SC5->(FCount())
                        cCampo   := SC5->(FieldName(nY))
                        nPosicao := (cCabAlias)->(FieldPos(cCampo))
                        If nPosicao <> 0
                            cConteudo := (cCabAlias)->(FieldGet(nPosicao))
                        Else
                            cConteudo := &("SC5->"+cCampo)
                        EndIf
                        Aadd(aCabPed, {cCampo,cConteudo, Nil})
                    Next nY
                    aadd(aCabPed,{"C5_STATUS","XX",Nil})
                    //SC6->(DbSetOrder(1))        
                    //SC6->(MsSeek(FWxFilial("SC6")+(cCabAlias)->C6_NUM+(cCabAlias)->C6_ITEM))
                    SC6->(DbGoto(_nRegSC6))
                    aItePed := {}
                    aLinha  := {}
                    Aadd( aLinha , { "LINPOS"     , "C6_ITEM"               , SC6->C6_ITEM } )
                    Aadd( aLinha , { "AUTDELETA"  , "N"                     , Nil          } )
                    Aadd( aLinha , { "C6_PRODUTO" , SC6->C6_PRODUTO         , Nil          } )
                    Aadd( aLinha , { "C6_QTDVEN"  , SC6->C6_QTDVEN          , Nil          } )
                    Aadd( aLinha , { "C6_PRCVEN"  , (cCabAlias)->C6_PRCVEN  , Nil          } )
                    Aadd( aLinha , { "C6_VALOR"   , (cCabAlias)->C6_VALOR   , Nil          } )
                    Aadd( aLinha , { "C6_PRUNIT"  , SC6->C6_PRUNIT          , Nil          } )
                    //Aadd( aLinha , { "C6_OPER"    , (cCabAlias)->C6_OPER    , Nil          } )
                    If (cCabAlias)->(FieldPos("C6_OPER")) > 0
                        Aadd( aLinha , { "C6_OPER"    , (cCabAlias)->C6_OPER    , Nil          } )
                    Else
                        Aadd( aLinha , { "C6_OPER"    , SC6->C6_OPER        , Nil          } )
                    Endif 
                    Aadd( aLinha , { "C6_TES"     , (cCabAlias)->C6_TES     , Nil          } )
                    Aadd( aLinha , { "C6_QTDLIB"  , SC6->C6_QTDVEN          , Nil          } )
                    Aadd( aLinha , { "C6_CHASSI"  , (cCabAlias)->C6_CHASSI  , Nil          } )
                    Aadd( aLinha , { "C6_LOCALIZ" , (cCabAlias)->C6_LOCALIZ , Nil          } )
                    Aadd( aLinha , { "C6_NUMSERI" , (cCabAlias)->C6_NUMSERI , Nil          } )
                    Aadd( aLinha , { "C6_XVLRMVT" , (cCabAlias)->C6_XVLRMVT , Nil          } )
                    Aadd( aLinha , { "C6_XVLRVDA" , (cCabAlias)->C6_XVLRVDA , Nil          } )
                    Aadd( aLinha , { "C6_XVLRPRD" , (cCabAlias)->C6_XVLRPRD , Nil          } )
                    Aadd( aLinha , { "C6_XFABMOD" , (cCabAlias)->VRK_FABMOD , Nil          } )  
                    Aadd(aItePed, aLinha)

                    lMsHelpAuto := .T.
                    lMsErroAuto := .F.
                If !fLibSB2((cCabAlias)->C6_PRODUTO, (cCabAlias)->C6_LOCAL)
                    (cCabAlias)->(DBSkip())
                    Loop
                EndIf

                    MSExecAuto({|a, b, c, d| MATA410(a, b, c, d)}, aCabPed, aItePed, nOPc, .F.) // Atu campo
                    If lMsErroAuto
                        MostraErro()
                        lRetorno := .F.
                        //DisarmTransaction()
                    Else
                        RecLock(cCabAlias,.F.)
                        (cCabAlias)->LUPD := "F"
                        (cCabAlias)->(MsUnLock())
                        DBCommitAll()
                    EndIf
                //End Transaction
            Else
                RecLock(cCabAlias,.F.)
                (cCabAlias)->C5_XMENSER := If(!Empty(Alltrim(SC5->C5_XMENSER)),SC5->C5_XMENSER,Space(8000))
                (cCabAlias)->(MsUnLock())        
            EndIf
        Endif

        If !Empty(Alltrim(SC6->C6_NUMSERI)) .And. !Empty(Alltrim(SC6->C6_CHASSI )) .And.  !Empty(Alltrim(SC6->C6_LOCALIZ))
            SDC->(DbSetOrder(3))
            If SDC->(MsSeek(FWxFilial("SDC")+SC6->C6_PRODUTO+SC6->C6_LOCAL+SC6->C6_LOTECTL+SC6->C6_NUMLOTE+SC6->C6_LOCALIZ+SC6->C6_NUMSERI+"SC6"))
                If !_lPrevisao  //sendo previsão não é tabela GAP228 DAC 25/01/2025
                    (cCabAlias)->(RecLock(cCabAlias,.F.))
                    (cCabAlias)->C9_SEQUEN  := SDC->DC_SEQ
                    (cCabAlias)->(MsUnLock())
                EndIf
            Endif     
            //GAP228 -Integração Faturamento Autoware  DAC 02/10/2024
            If Empty(SC6->C6_CHASSI) .And. SC6->(RecLock("SC6",.F.))
                SC6->C6_CHASSI =  SC6->C6_NUMSERI 
                SC6->(MsUnlock())
            Endif 

            //GAP228 -Integração Faturamento Autoware - Melhor Performance 
            If (cCabAlias)->(FieldPos("NREGVRK")) > 0 .And. (cCabAlias)->NREGVRK > 0 
                cQuery := "" 
                cQuery += CrLf + " UPDATE "+RetSqlName("VRK") +" VRK "                                                                           
                cQuery += CrLf + " SET VRK_CHASSI = '"+SC6->C6_NUMSERI+"' "
                cQuery += CrLf +  " WHERE R_E_C_N_O_ = "+AllTrim(Str((cCabAlias)->NREGVRK))+" "
            Else 
                cQuery := ""
                cQuery += CrLf + " UPDATE "+RetSqlName("VRK")                                                                           
                cQuery += CrLf + " SET VRK_CHASSI = '"+SC6->C6_NUMSERI+"' "
                cQuery += CrLf + " WHERE VRK_FILIAL = '"+FWxFilial("VRK")+"' "
                cQuery += CrLf + " AND VRK_PEDIDO||VRK_ITEPED = (SELECT VRK.VRK_PEDIDO||VRK.VRK_ITEPED "
                cQuery += CrLf + "                               FROM "+RetSqlName("VRJ")+" VRJ "
                cQuery += CrLf + "                               INNER JOIN  " + RetSqlName("VRK") + " VRK1 " 
                cQuery += CrLf + "                                      ON  VRK1.VRK_FILIAL     = '"+FWxFilial("VRK")+"' "
                cQuery += CrLf + "                                      AND VRK1.VRK_PEDIDO     = VRJ.VRJ_PEDIDO "
                cQuery += CrLf + "                                      AND VRK1.D_E_L_E_T_     = VRJ.D_E_L_E_T_ "
                cQuery += CrLf + "                                      AND VRK1.VRK_ITEPED     = '" + StrZero(Val(Alltrim(SC6->C6_ITEM)),3)  +"' "
                //GAP228 - Importação Autoware DAC 31/03/2025
                If !Empty(SC6->C6_XIDITEM)
                    cQuery += CrLf + "			                        AND VRK1.VRK_XID  "+AllTrim(SC6->C6_XIDITEM) 
                Endif
                cQuery += CrLf + "                               WHERE VRJ.VRJ_FILIAL  = '" + FWxFilial("VRJ") + "' "
                cQuery += CrLf + "                                 AND VRJ.VRJ_CODCLI  = '" + SC5->C5_CLIENTE + "' "
                cQuery += CrLf + "                                 AND VRJ.VRJ_LOJA    = '" + SC5->C5_LOJACLI + "' "
                cQuery += CrLf + "                                 AND VRJ.VRJ_PEDCOM  = '" + SC6->C6_PEDCLI  + "' "
                cQuery += CrLf + "                                 AND VRJ.D_E_L_E_T_  = ' ') "

            Endif
            nStatus := TCSqlExec(cQuery)
            If (nStatus < 0)
                MsgStop("TCSQLError() " + TCSQLError(), "Atualizacao Chasi VRK")
            EndIf
            (cCabAlias)->(DbSkip())
            Loop
        EndIf

        //GAP228 -Integração Faturamento Autoware
        //Garantir que sera enviado favricaçção ano
        _lRet       := .T. 
        If Empty((cCabAlias)->VRK_FABMOD)           .And. !Empty(SC6->C6_XFABMOD) .And. ;
           (cCabAlias)->(FieldPos("NREGVRK")) > 0   .And. (cCabAlias)->NREGVRK > 0 
            VRK->(DbGoto((cCabAlias)->NREGVRK))
            If VRK->(RecLock("VRK",.F.))
                VRK->VRK_FABMOD := SC6->C6_XFABMOD
                VRK->(MsUnlock())
            Endif
            _cFabMod    := SC6->C6_XFABMOD 
        Else 
            _cFabMod    := (cCabAlias)->VRK_FABMOD 
        Endif
        //Caso não tenha FABMOD não prosseguir
        If Empty(_cFabMod)
            _lRet := .F. 
        Else    
            //GAP167  Previsao de Faturamento  DAC 16/05/2024
            // CARREGA DADOS DA QUERY
            If Select(cTmpAlias) <> 0 ; (cTmpAlias)->(DbCloseArea()) ; EndIf
    	    cQuery  := U_XZFT19CH(  (cCabAlias)->C6_PRODUTO,; 
                                    (cCabAlias)->C6_LOCAL,;
                                    cNumSerie,; 
                                    (cCabAlias)->VRK_CHASSI,; 
                                    _cFabMod,; 
                                    aCampos )
            DbUseArea( .T., "TOPCONN", TcGenQry( ,, cQuery ), cTmpAlias, .F., .T. )
            //GAP228 -Integração Faturamento Autoware
            //If (cTmpAlias)->(!Eof())
            If (cTmpAlias)->(Eof())
                (cTmpAlias)->(DbCloseArea())
                _lRet := .F.
            Endif
        Endif           
        //cASO NÃO CONSIGA VERIFICAR O SALDO
        If !_lRet 
            If  SC6->(RecLock("SC6",.F.))
                SC6->C6_XRESSTA     :=  If(!Empty(SC6->C6_XCODPVR), _cStatusNPrevisao, _cStatusNOK)
                SC6->(MsUnlock())
            Endif
            (cCabAlias)->(DbSkip())
            Loop
        Endif

        /*/
        ****************************************
        * Define Variaveis usados pelo MATA440 *
        ****************************************
        /*/
        lLiber   := .T.
        lParcial := .T.
        lTrans   := .F.
        lCredito := .T.
        lEstoque := .T.
        lAvCred  := .T.
        lAvEst   := .T.
        lItLib   := .T.
        lLibPed  := .F.

        //Begin Transaction 
        /*/
        ************************************************
        * Posiciona registros para efetuar a liberacao *
        ************************************************
        /*/
        //SC5->(DbSetOrder(1))        
        //SC5->(MsSeek(FWxFilial("SC5")+(cCabAlias)->C6_NUM))
        SC5->(DbGoto(_nRegSC5))
        If Empty(SC5->C5_STATUS)
            RecLock("SC5",.F.)
                SC5->C5_STATUS := "XX"
            SC5->(MsUnlock())
        EndIf
        //SC6->(DbSetOrder(1))        
        //SC6->(MsSeek(FWxFilial("SC6")+(cCabAlias)->C6_NUM+(cCabAlias)->C6_ITEM))
        SC6->(DbGoto(_nRegSC6))
            //Atualizar  a operacao 
        If RecLock("SC6",.F.)
            SC6->C6_QTDLIB  := 1
            SC6->C6_LOTECTL := CriaVar("C6_LOTECTL")
            SC6->C6_DTVALID := CriaVar("C6_DTVALID")
            SC6->C6_NUMSERI := Alltrim((cTmpAlias)->VV1_CHASSI)
            SC6->C6_CHASSI  := Alltrim((cTmpAlias)->VV1_CHASSI)
            SC6->C6_LOCALIZ := Alltrim((cTmpAlias)->BF_LOCALIZ)
            //Atualizar dados  referente  a cabecalho neste caso tenho que testar pois em alguns casos nao virao campos para esta atualizacao sendo uma subrotina aproveitada
            If (cCabAlias)->(FieldPos("VRK_CODMAR")) > 0
                SC6->C6_XCODMAR	:= (cCabAlias)->VRK_CODMAR  
            Endif     
            If (cCabAlias)->(FieldPos("VE1_DESMAR")) > 0
                SC6->C6_XDESMAR	:= (cCabAlias)->VE1_DESMAR
            Endif    
            If (cCabAlias)->(FieldPos("VRK_CORINT")) > 0
                SC6->C6_XCORINT	:= (cCabAlias)->VRK_CORINT
            Endif    
            If (cCabAlias)->(FieldPos("VRK_COREXT")) > 0
                SC6->C6_XCOREXT	:= (cCabAlias)->VRK_COREXT 
            Endif    
            If (cCabAlias)->(FieldPos("VRK_MODVEI")) > 0
                SC6->C6_XMODVEI	:= (cCabAlias)->VRK_MODVEI
            Endif    
            If (cCabAlias)->(FieldPos("VV2_DESMOD")) > 0
                SC6->C6_XDESMOD	:= (cCabAlias)->VV2_DESMOD
            Endif    
            If (cCabAlias)->(FieldPos("VRK_SEGMOD")) > 0
                SC6->C6_XSEGMOD	:= (cCabAlias)->VRK_SEGMOD 
            Endif    
            If (cCabAlias)->(FieldPos("VVX_DESSEG")) > 0
                SC6->C6_XDESSEG	:= (cCabAlias)->VVX_DESSEG
            Endif    
            If (cCabAlias)->(FieldPos("VRK_FABMOD")) > 0
                SC6->C6_XFABMOD	:= (cCabAlias)->VRK_FABMOD
            Endif     
            If (cCabAlias)->(FieldPos("VRK_VALTAB")) > 0
			    SC6->C6_XPRCTAB := (cCabAlias)->C6_XPRCTAB       //(cCabAlias)->VRK_VALTAB	    //Valor de Tabela  
            EndIf            
            If (cCabAlias)->(FieldPos("VRK_VALPRE")) > 0
			    SC6->C6_XVLRPRD := (cCabAlias)->C6_XVLRPRD      //(cCabAlias)->VRK_VALPRE  	//Valor Pretendido   
            Endif           
            If (cCabAlias)->(FieldPos("VRK_VALMOV")) > 0
			    SC6->C6_XVLRMVT := (cCabAlias)->C6_XVLRMVT   //(cCabAlias)->VRK_VALMOV  	//VALOR DO MOVIMENTO
            Endif     
            If (cCabAlias)->(FieldPos("VRK_XBASST")) > 0
			    SC6->C6_XBASST 	:= (cCabAlias)->C6_XBASST  //(cCabAlias)->VRK_XBASST	    //Valor Base ICMS ST	
            Endif 
            If (cCabAlias)->(FieldPos("VRK_VALVDA")) > 0
        	    SC6->C6_XVLRVDA  = (cCabAlias)->C6_XVLRVDA  //(cCabAlias)->VRK_VALVDA  	//vALOR DA vENDA          
            Endif 
            SC6->(MsUnLock())
        Endif
        SB1->(MsSeek(FWxFilial("SB1")+SC6->C6_PRODUTO))
        /*/
        *******************************
        * Efetua a Liberacao por item *
        *******************************
        /*/
        If !fLibSB2((cCabAlias)->C6_PRODUTO, (cCabAlias)->C6_LOCAL)
            (cCabAlias)->(DBSkip())
            Loop
        EndIf

        nQtdLib   := SC6->C6_QTDLIB
        nQtdLib   := MaLibDoFat(SC6->(RecNo()),nQtdLib,@lCredito,@lEstoque,lAvCred,lAvEst,lLiber,lTrans)
        //_cLocal := If(_lPrevisao,SC6->C6_LOCAL  , (cCabAlias)->C6_LOCAL )    
        //_cNum   := If(_lPrevisao,SC6->C6_NUM    , (cCabAlias)->C6_NUM )
        //_cItem  := If(_lPrevisao,SC6->C6_ITEM   , (cCabAlias)->C6_ITEM )  
        SDC->(DbSetOrder(1))
        SDC->(DbGoTop())
        If !SDC->(MsSeek(FWxFilial("SDC")+(cCabAlias)->C6_PRODUTO;
                                      +(cCabAlias)->C6_LOCAL  ;
                                      +"SC6"                  ;
                                      +(cCabAlias)->C6_NUM    ;
                                      +(cCabAlias)->C6_ITEM   ;
                                      +SC9->C9_SEQUEN         ;
                                      +CriaVar("DC_LOTECTL")  ;
                                      +CriaVar("DC_NUMLOTE")  ;
                                      +(cTmpAlias)->BF_LOCALIZ;
                                      +(cTmpAlias)->VV1_CHASSI))
            (cCabAlias)->(DbSkip())
            Loop
        Endif

        lLibPed  := .T.
        //GAP167  Previsao de Faturamento
        //no caso de previsao nao locar temporario
        //Tabela SCC nao e gerada
        If Empty(Alltrim(SC9->C9_BLCRED)) .And. Empty(Alltrim(SC9->C9_BLEST )) .And. Empty(Alltrim(SC9->C9_BLWMS ))
                                            _cCC_STATUS  := "1"
            ElseIf SC9->C9_BLCRED == "01" ; _cCC_STATUS  := "2"
            ElseIf SC9->C9_BLCRED == "04" ; _cCC_STATUS  := "3"
            ElseIf SC9->C9_BLCRED == "05" ; _cCC_STATUS  := "4"
            ElseIf SC9->C9_BLCRED == "06" ; _cCC_STATUS  := "5"
            ElseIf SC9->C9_BLCRED == "09" ; _cCC_STATUS  := "6"
            ElseIf SC9->C9_BLEST  == "02" ; _cCC_STATUS  := "7"
            ElseIf SC9->C9_BLEST  == "03" ; _cCC_STATUS  := "8"
            ElseIf SC9->C9_BLWMS  == "01" ; _cCC_STATUS  := "9"
            ElseIf SC9->C9_BLWMS  == "02" ; _cCC_STATUS  := "A"
            ElseIf SC9->C9_BLWMS  == "03" ; _cCC_STATUS  := "B"
            ElseIf SC9->C9_BLWMS  == "05" ; _cCC_STATUS  := "C"
            ElseIf SC9->C9_BLWMS  == "06" ; _cCC_STATUS  := "D"
            ElseIf SC9->C9_BLWMS  == "07" ; _cCC_STATUS  := "E"
        EndIf
        If ! _lPrevisao .And. RecLock(cCabAlias,.F.)
            //Atualiza tabela temporaria
            //Tabela SCC nao e gerada 
            If (cCabAlias)->(FieldPos(">CC_STATUS")) > 0
                (cCabAlias)->CC_STATUS  := _cCC_STATUS
            Endif    
            (cCabAlias)->C6_CHASSI  := (cTmpAlias)->VV1_CHASSI 
            (cCabAlias)->C6_NUMSERI := (cTmpAlias)->VV1_CHASSI
            (cCabAlias)->C6_LOCALIZ := (cTmpAlias)->BF_LOCALIZ 
            (cCabAlias)->C9_SEQUEN  := SC9->C9_SEQUEN
            //Atualizar temporario pois neste momento ja passei
            (cCabAlias)->C6_XCODMAR := (cCabAlias)->VRK_CODMAR 
            If (cCabAlias)->(FieldPos("VE1_DESMAR")) > 0
                (cCabAlias)->C6_XDESMAR := (cCabAlias)->VE1_DESMAR 
            Endif     
            (cCabAlias)->C6_XCORINT := (cCabAlias)->VRK_CORINT  
            (cCabAlias)->C6_XCOREXT := (cCabAlias)->VRK_COREXT  
            (cCabAlias)->C6_XMODVEI := (cCabAlias)->VRK_MODVEI  
            If (cCabAlias)->(FieldPos("VV2_DESMOD")) > 0
                (cCabAlias)->C6_XDESMOD := (cCabAlias)->VV2_DESMOD  
            Endif    
            (cCabAlias)->C6_XSEGMOD := (cCabAlias)->VRK_SEGMOD  
            If (cCabAlias)->(FieldPos("VVX_DESSEG")) > 0
                (cCabAlias)->C6_XDESSEG := (cCabAlias)->VVX_DESSEG  
            Endif    
            (cCabAlias)->C6_XFABMOD := (cCabAlias)->VRK_FABMOD  
            (cCabAlias)->C6_XGRPMOD := ""
            (cCabAlias)->C6_XDGRMOD := ""                      
            (cCabAlias)->C9_NFISCAL := CriaVar("C9_NFISCAL")
            (cCabAlias)->C9_SERIENF := CriaVar("C9_SERIENF")
            If (cCabAlias)->(FieldPos("VVX_DESSEG")) > 0
                (cCabAlias)->CC_STATUS  := _cCC_STATUS
            Endif    
            (cCabAlias)->(MsUnLock())
        Endif 
        //Atualizar SC9
        SC9->(RecLock("SC9",.F.))
            SC9->C9_XCODMAR := (cCabAlias)->VRK_CODMAR 
            SC9->C9_XMODVEI := (cCabAlias)->VRK_MODVEI
            SC9->C9_XSEGMOD := (cCabAlias)->VRK_SEGMOD
            SC9->C9_XFABMOD := (cCabAlias)->VRK_FABMOD
            SC9->C9_XCORINT := (cCabAlias)->VRK_CORINT
            SC9->C9_XCOREXT := (cCabAlias)->VRK_COREXT
            SC9->C9_XGRPMOD := ""
            If _lPrevisao .And. Empty(SC9->C9_SEQUEN)
                SC9->C9_SEQUEN  := SDC->DC_SEQ
            EndIf
        SC9->(MsUnLock())
        //GAP228 -Integração Faturamento Autoware - Melhor Performance 
        //Atualizar VRK
        If _nRegVRK > 0 
            cQuery := "" 
            cQuery += CrLf + " UPDATE "+RetSqlName("VRK")+" VRK "                                                                           
            cQuery += CrLf + " SET VRK_CHASSI = '"+SC6->C6_NUMSERI+"' "
            cQuery += CrLf +  " WHERE R_E_C_N_O_ = "+Str(_nRegVRK)+" "
        Else 

            cQuery := "" 
            cQuery +=  CrLf +  " UPDATE " + RetSqlName("VRK")
            cQuery +=  CrLf +  " SET VRK_CHASSI = '"+(cTmpAlias)->VV1_CHASSI+"' "
            cQuery +=  CrLf +  " WHERE VRK_FILIAL = '"+FWxFilial("VRK")+"' "
            cQuery +=  CrLf +  " AND VRK_PEDIDO||VRK_ITEPED = (SELECT VRK.VRK_PEDIDO||VRK.VRK_ITEPED "
            cQuery +=  CrLf +  "                               FROM "+RetSqlName("VRJ")+" VRJ "
            cQuery +=  CrLf +  "                               INNER JOIN " + RetSqlName("VRK") + " VRK1"
            cQuery +=  CrLf +  "                                    ON  VRK1.VRK_FILIAL = '" + FWxFilial("VRK") + "' "
            cQuery +=  CrLf +  "                                    AND VRK1.VRK_PEDIDO = VRJ.VRJ_PEDIDO "
            cQuery +=  CrLf +  "                                    AND VRK1.D_E_L_E_T_ = VRJ.D_E_L_E_T_ "
            //GAP228 - Importação Autoware DAC 31/03/2025
            If !Empty(SC6->C6_XIDITEM)
                cQuery += CrLf + "			                        AND VRK1.VRK_XID  "+AllTrim(SC6->C6_XIDITEM) 
            Endif
            cQuery +=  CrLf +  "                               WHERE VRJ.VRJ_FILIAL  = '" + FWxFilial("VRJ")  + "' "
            cQuery +=  CrLf +  "                                 AND VRJ.VRJ_CODCLI  = '" + SC5->C5_CLIENTE + "' "
            cQuery +=  CrLf +  "                                 AND VRJ.VRJ_LOJA    = '" + SC5->C5_LOJACLI + "' "
            cQuery +=  CrLf +  "                                 AND VRJ.VRJ_PEDCOM  = '" + SC6->C6_PEDCLI  + "' "
            cQuery +=  CrLf +  "                                 AND VRK.VRK_ITEPED  = '" + StrZero(Val(Alltrim(SC6->C6_ITEM)),3) + "' "
            cQuery +=  CrLf +  "                                 AND VRJ.D_E_L_E_T_  = ' ') "
        Endif     
        nStatus := TCSqlExec(cQuery)

        If (nStatus < 0)
            MsgStop("TCSQLError() " + TCSQLError(), "Atualizacao Chassi VRK")
        EndIf
        DBCommitAll()
        //GAP228 -Integração Faturamento Autoware  DAC 02/10/2024
        Aadd(_aPrevisao, _nRegSC6)
        nLinhas ++      //	//Atualizacao realizada pela Totvs, acrescentada na logica DAC 14/05/2024
        //Else
        //DisarmTransaction()
        //End Transaction

        //GAP228 -Integração Faturamento Autoware  DAC 02/10/2024
        If _lPrevisao  
            If  SC6->(RecLock("SC6",.F.))
                //Caso não sonsiga empenhar 
                If  ! lLibPed .And. (!Empty(SC6->C6_LOTECTL) .Or. !Empty(SC6->C6_NUMSERI) .Or. !Empty(SC6->C6_CHASSI) )
                    SC6->C6_XRESSTA     :=  _cStatusNOK  //Gravar status no SC6 para previsão
                    If !Empty(SC6->C6_CHASSI)
                        SC6->C6_CHASSI  :=  Space(TamSX3("C6_CHASSI")[1])   //Gravar status no SC6 para previsão
                        SC6->C6_XRESSTA := If(!Empty(SC6->C6_XCODPVR), _cStatusNPrevisao, _cStatusNOK)                          
                    Endif 
                Else 
                    SC6->C6_XRESSTA     :=  If(!Empty(SC6->C6_XCODPVR), _cStatusPrevisao, _cStatusEmp)
                    If Empty(SC6->C6_CHASSI)
                        SC6->C6_CHASSI  :=  (cTmpAlias)->VV1_CHASSI   //Gravar status no SC6 para previsão
                    Endif
                    SC6->C6_QTDLIB      := nQtdLib    
                    //GAP228 -Integração Faturamento Autoware  DAC 02/10/2024
                    _nQtdeEmpenho ++
                Endif
                SC6->(MsUnlock())
            Endif 
        Endif     

        If !_lPrevisao
            //If ! lLibPed 
            If ! lLibPed .And. (!Empty(SC6->C6_LOTECTL) .Or. !Empty(SC6->C6_NUMSERI) .Or. !Empty(SC6->C6_CHASSI) )
                SC6->(RecLock("SC6",.F.))
                    SC6->C6_LOTECTL := CriaVar("C6_LOTECTL")
                    SC6->C6_DTVALID := CriaVar("C6_DTVALID")
                    SC6->C6_NUMSERI := CriaVar("C6_NUMSERI")
                    SC6->C6_CHASSI  := CriaVar("C6_CHASSI" )
                    SC6->C6_LOCALIZ := CriaVar("C6_LOCALIZ")
                SC6->(MsUnLock())
                (cCabAlias)->(RecLock(cCabAlias,.F.))
                    (cCabAlias)->C6_CHASSI  := CriaVar("C6_CHASSI" )
                    (cCabAlias)->C6_NUMSERI := CriaVar("C6_NUMSERI")
                    (cCabAlias)->C6_LOCALIZ := CriaVar("C6_LOCALIZ")
                (cCabAlias)->(MsUnLock())
                DBCommitAll()
            EndIf
        EndIf
        (cCabAlias)->(DbSkip())
    EndDo

    //GAP167  Previsao de Faturamento
    //Nao atualizar Browse quando for Previsao
    If !_lPrevisao
        SC6->(DbSetOrder(1))
        (cCabAlias)->(DbGoTop())
        While (cCabAlias)->(!Eof())
            nRecno := (cCabAlias)->(Recno())    
            If Empty(Alltrim((cCabAlias)->C6_CHASSI)) .Or. Empty(Alltrim((cCabAlias)->C6_NUMSERI))        
                SC6->(MsSeek(FWxFilial("SC6")+(cCabAlias)->C6_NUM+(cCabAlias)->C6_ITEM))
                SC6->(RecLock("SC6",.F.))
                    SC6->C6_LOTECTL := CriaVar("C6_LOTECTL") 
                    SC6->C6_DTVALID := CriaVar("C6_DTVALID") 
                    SC6->C6_NUMSERI := CriaVar("C6_NUMSERI")
                    SC6->C6_CHASSI  := CriaVar("C6_CHASSI" ) 
                    SC6->C6_LOCALIZ := CriaVar("C6_LOCALIZ") 
                    //Nao retirar informacoes do pedido de veiculos DAC 03/06/2024
                    //SC6->C6_XCODMAR := CriaVar("C6_XCODMAR")
                    //SC6->C6_XDESMAR	:= CriaVar("C6_XDESMAR")
                    //SC6->C6_XGRPMOD := CriaVar("C6_XGRPMOD")
                    //SC6->C6_XDGRMOD := CriaVar("C6_XDGRMOD")
                    //SC6->C6_XMODVEI	:= CriaVar("C6_XMODVEI") 
                    //SC6->C6_XDESMOD	:= CriaVar("C6_XDESMOD")
                    //SC6->C6_XSEGMOD	:= CriaVar("C6_XSEGMOD")
                    //SC6->C6_XDESSEG	:= CriaVar("C6_XDESSEG") 
                    //SC6->C6_XFABMOD	:= CriaVar("C6_XFABMOD")
                    //SC6->C6_XCORINT	:= CriaVar("C6_XCORINT")
                    //SC6->C6_XCOREXT	:= CriaVar("C6_XCOREXT")
                SC6->(MsUnLock())
                (cCabAlias)->(RecLock(cCabAlias,.F.))
                (cCabAlias)->(DBDelete())
                (cCabAlias)->(MsUnLock())
            EndIf
            (cCabAlias)->(DbGoTo(nRecno))
            (cCabAlias)->(DbSkip())
        EndDo
        If !Empty(Alltrim(cNumPed))
         (cCabAlias)->(DBClearFilter())
        EndIf
    Endif 
    
    If Type("oCabTable") == "O"
        TcRefresh(oCabTable:GetTableNameForQuery())
    Endif
    //If ValType(oBrwCab) <> "U"
    If Type("oBrwCab") == "O"
        nAt     := oBrwCab:nAt
        nLinPos := nAt
        oBrwCab:GoTop(.T.)
        oBrwCab:LineRefresh(nAt)
        //oBrwCab:GoTop(.T.)
        oBrwCab:GoTo(nAt)
        oBrwCab:Refresh()
        /*
        oBrwCab:GoTo(nAt)
        oBrwCab:LineRefresh() //so refaz a linha
        oBrwCab:GoTop(.T.)
        oBrwCab:UpdateBrowse() //reconstroi tudo	
        oBrwCab:Refresh()
        oBrwCab:GoTo(nAt)
        oBrwCab:Refresh()
        oNwFat001:Refresh()
        */
    EndIf
Return Nil


/*
=======================================================================================
Programa.:           fGeraDocs   
Autor....:              
Data.....:              
Descricao / Objetivo: Gera os Documentos de Saida  
=======================================================================================
*/
Static Function fGeraDocs(cCabAlias,cIteAlias,oSay,cIteTable)
Local aTmpPVl               As Array
Local aPVlNFs               As Array
Local lUsaNewKey            As Logical
Local lContinua             As Logical
Local cSerieId              As Character
Local aDadosDoc             As Array
//Local nStatus               As Numeric 
// GAP167  Previsao de Faturamento 
Local _aPrev                As Array
Local _lPrevFat             As Logical
Local _nRegSC6              As Numeric 
Local _cSeq                 As Character
Local _cTransp              As Character    
Local _cTpFre               AS Character
Local _cMsg                 As Character
Local _aTransp              AS Array 
Local _lJob := IsBlind()    As Logical

Private cSerie              As Character
Private cNotaSer            As Character

    aDadosDoc  := {}
    lUsaNewKey := GetSX3Cache("F2_SERIE","X3_TAMANHO") == 14 // Verifica se o novo formato de gravacao do Id nos campos _SERIE esta em uso
    cSerieId   := IIf( lUsaNewKey , SerieNfId("SF2",4,"F2_SERIE",dDataBase,A460Especie(cSerie),cSerie) , cSerie )
    _aPrev     := {} 
    _lPrevFat  := FWIsInCallStack("U_XZFT19FT") 

    Dbselectarea("SC6") ; SC6->(DbSetOrder(RetOrder("SC6","C6_FILIAL+C6_NUM+C6_ITEM+C6_PRODUTO" )))
    Dbselectarea("SC5") ; SC5->(DbSetOrder(RetOrder("SC5","C5_FILIAL+C5_NUM"                    )))
    Dbselectarea("SC9") ; SC9->(DbSetOrder(1))
    Dbselectarea("SF4") ; SF4->(DbSetOrder(1))
    Dbselectarea("SE4") ; SE4->(DbSetOrder(1))
    Dbselectarea("SB1") ; SB1->(DbSetOrder(1)) 
    Dbselectarea("SB2") ; SB2->(DbSetOrder(1))

    lContinua := .F.
    (cCabAlias)->(DbGotop())
    While (cCabAlias)->(!Eof()) 
        If !Empty(Alltrim((cCabAlias)->C6_OK))
            lContinua := .T.
            Exit
        EndIf
        (cCabAlias)->(DbSkip())
    EndDo

    If !lContinua
        Return(.T.)
    EndIf

    lContinua := Sx5NumNota(@cSerie,SuperGetMV("MV_TPNRNFS"),,,,@cSerieId,dDataBase ) // O parametro cSerieId deve ser passado para funcao Sx5NumNota afim de tratar a existencia ou nao do mesmo numero na funcao VldSx5Num do MATXFUNA.PRX
    //GAP179 Ajuste no frete do documento de carga DAC 20/05/2024
    _cTransp := AllTrim(SuperGetMV( "MV_FAT19TR" , ,"" ))   //ParÃ¢metro para indicacao codigo transportadora e tipo de Frete

    (cCabAlias)->(DbGotop())
    While (cCabAlias)->(!Eof()) .And. lContinua
        oSay:SetText("Faturando pedido: " + (cCabAlias)->C6_NUM+" ...")
        _nRegSC6 := 0
        //If !Empty(Alltrim((cCabAlias)->C6_OK))
        //SC5->( DbSetOrder( RetOrder( "SC5","C5_FILIAL+C5_NUM" ) ) )
        If Empty(Alltrim((cCabAlias)->C6_OK)) .Or. !SC5->(MsSeek(FWxFilial("SC5")+(cCabAlias)->C6_NUM)) 
            _cMsg := "Pedido "+(cCabAlias)->C6_NUM+" não localizado ! "+If(Empty(Alltrim((cCabAlias)->C6_OK))," Não selecionado ","")
            //Conout("ZFATF019 ERRO : "+_cMsg)
            U_ZGenConOut( _cMsg, "ZFATF019")
            If !_lJob
                FWAlertWarning(_cMsg,"ATENCAO")
            Endif 
            Aadd(_aPrev,{   _nRegSC6,;           //01/
                            .F. ,;               //02 Indica que foi faturado //GAP228 -Integração Faturamento Autoware DAC 25/01/2025
                            _cMsg ;
                        })
            (cCabAlias)->(DbSkip())
            Loop
        Endif     

        SC6->(DbSetOrder(RetOrder("SC6","C6_FILIAL+C6_NUM+C6_ITEM+C6_PRODUTO" )))
        //If SC6->(MsSeek(FWxFilial("SC6")+(cCabAlias)->C6_NUM+(cCabAlias)->C6_ITEM))
        If !SC6->(MsSeek(FWxFilial("SC6")+(cCabAlias)->C6_NUM+(cCabAlias)->C6_ITEM))
            _cMsg := "Pedido "+(cCabAlias)->C6_NUM+" Item "+(cCabAlias)->C6_ITEM+" não localizado !"
            //Conout("ZFATF019 ERRO : "+_cMsg)
             U_ZGenConOut( _cMsg, "ZFATF019")
            If !_lJob
                FWAlertWarning(_cMsg,"ATENCAO")
            Endif 
            Aadd(_aPrev,{   _nRegSC6,;           //01/
                            .F. ,;               //02 Indica que foi faturado //GAP228 -Integração Faturamento Autoware DAC 25/01/2025
                            _cMsg ;
                        })
            (cCabAlias)->(DbSkip())
            Loop
        Endif     
        _nRegSC6 := SC6->(Recno())

        SC9->(DbSetOrder(1))
        //Necessario montar consistencia para localizar C9_SEQUEN o mesmo tambem e compartilhado com a tabela SDC 
        If _lPrevFat
            SDC->(DbSetOrder(3))  //DC_FILIAL+DC_PRODUTO+DC_LOCAL+DC_LOTECTL+DC_NUMLOTE+DC_LOCALIZ+DC_NUMSERI+DC_ORIGEM                                                                             
            _cSeq := '01'
            If SDC->(MsSeek(FWxFilial("SDC")+SC6->C6_PRODUTO+SC6->C6_LOCAL+SC6->C6_LOTECTL+SC6->C6_NUMLOTE+SC6->C6_LOCALIZ+SC6->C6_NUMSERI+"SC6"))
                _cSeq  := SDC->DC_SEQ
            EndIf
            //GAPGAP228-Integração Faturamento Autoware - Garantir que os valores estão de acordo com os inofmados na tela de faturamento DAC 04/04/2025
            If SC6->(reclock("SC6",.f.))
                SC6->C6_XPRCTAB     := (cCabAlias)->C6_XPRCTAB
                SC6->C6_XVLRPRD     := (cCabAlias)->C6_XVLRPRD
                SC6->C6_XVLRMVT     := (cCabAlias)->C6_XVLRMVT
                SC6->C6_XVLRVDA     := (cCabAlias)->C6_XVLRVDA
                SC6->C6_PRUNIT      := (cCabAlias)->C6_XVLRMVT
                If (cCabAlias)->(FieldPos("C6_OPER")) > 0
                    SC6->C6_OPER        := (cCabAlias)->C6_OPER
                Endif      
                SC6->C6_TES         := (cCabAlias)->C6_TES  
                SC6->(MsUnlock())
            Endif
            If SC5->(reclock("SC5",.f.))
                SC5->C5_CONDPAG     := (cCabAlias)->C5_CONDPAG     
                SC5->C5_NATUREZ     := (cCabAlias)->C5_NATUREZ
                SC5->(MsUnlock())
            Endif                 
        Else 
            _cSeq :=  (cCabAlias)->C9_SEQUEN
        Endif    
        //If SC9->( MsSeek( FWxFilial("SC6") + (cCabAlias)->C6_NUM + (cCabAlias)->C6_ITEM + (cCabAlias)->C9_SEQUEN ) ) .And. ;
        //    Empty(Alltrim(SC9->C9_BLEST  )) .And. Empty(Alltrim(SC9->C9_BLCRED )) .And. Empty(Alltrim(SC9->C9_NFISCAL))
        //If SC9->( MsSeek( FWxFilial("SC6") + (cCabAlias)->C6_NUM + (cCabAlias)->C6_ITEM + _cSeq ) ) .And. ;
        //        Empty(Alltrim(SC9->C9_BLEST  )) .And. Empty(Alltrim(SC9->C9_BLCRED )) .And. Empty(Alltrim(SC9->C9_NFISCAL))
        If !SC9->( MsSeek( FWxFilial("SC6") + (cCabAlias)->C6_NUM + (cCabAlias)->C6_ITEM + _cSeq ) ) .Or. ;
                !Empty(Alltrim(SC9->C9_BLEST  )) .Or. !Empty(Alltrim(SC9->C9_BLCRED )) .Or. !Empty(Alltrim(SC9->C9_NFISCAL))
            _cMsg := "Pedido "+(cCabAlias)->C6_NUM+" Item "+(cCabAlias)->C6_ITEM+" não liberado ... tentar liberar novamente o pedido"
            //Conout("ZFATF019 ERRO : "+_cMsg)
            U_ZGenConOut( _cMsg, "ZFATF019")
            If !_lJob
                FWAlertWarning(_cMsg,"ATENCAO")
            Endif 
            Aadd(_aPrev,{  _nRegSC6,;           //01/
                            .F. ,;               //02 Indica que foi faturado //GAP228 -Integração Faturamento Autoware DAC 25/01/2025
                            _cMsg ;
                        })
            (cCabAlias)->(DbSkip())
            Loop
        Endif     

        //GAPGAP228-Integração Faturamento Autoware - Garantir que os valores estão de acordo com os inofmados na tela de faturamento DAC 04/04/2025
        If SC9->C9_PRCVEN <> SC6->C6_XVLRVDA 
            If !SC9->(reclock("SC9",.F.))
                _cMsg := "Pedido "+(cCabAlias)->C6_NUM+" Item "+(cCabAlias)->C6_ITEM+" não foi possivel alterar ... o preço de venda esta em desacordo SC9/SC6"
                //Conout("ZFATF019 ERRO : "+_cMsg)
                U_ZGenConOut( _cMsg, "ZFATF019")
                If _lJob
                    FWAlertWarning(_cMsg,"ATENCAO")
                Endif 
                (cCabAlias)->(DbSkip())
                Aadd(_aPrev,{  _nRegSC6,;           //01/
                               .F. ,;               //02 Indica que foi faturado //GAP228 -Integração Faturamento Autoware DAC 25/01/2025
                                _cMsg ;
                            })
                Loop
            Endif 
            SC9->C9_PRCVEN := SC6->C6_PRUNIT   //SC6->C6_XVLRVDA
            SC9->(MsUnlock())
        Endif    

        SB1->(DbSetOrder(1)) ; SB1->(MsSeek(FWxFilial("SB1")+SC9->C9_PRODUTO              ))
        SB2->(DbSetOrder(2)) ; SB2->(MsSeek(FWxFilial("SB2")+SC9->C9_PRODUTO+SC9->C9_LOCAL))
        SE4->(DbSetOrder(1)) ; SE4->(MsSeek(FWxFilial("SE4")+SC5->C5_CONDPAG              ))
        SF4->(DbSetOrder(1)) ; SF4->(MsSeek(FWxFilial("SF4")+(cCabAlias)->C6_TES          ))
                   
        aTmpPVl   := {}
	    aPVlNFs   := {}
        //lContinua := Sx5NumNota(@cSerie,SuperGetMV("MV_TPNRNFS"),,,,@cSerieId,dDataBase ) // O parametro cSerieId deve ser passado para funcao Sx5NumNota afim de tratar a existencia ou nao do mesmo numero na funcao VldSx5Num do MATXFUNA.PRX
        cNotaSer  := Criavar("F2_DOC"  )
        /*If !lContinua
            Return()
        EndIf*/

        Aadd( aTmpPVl , SC9->C9_PEDIDO  )
        Aadd( aTmpPVl , SC9->C9_ITEM    )
        Aadd( aTmpPVl , SC9->C9_SEQUEN  )
	    Aadd( aTmpPVl , SC9->C9_QTDLIB  )
        Aadd( aTmpPVl , SC9->C9_PRCVEN  )
        Aadd( aTmpPVl , SC9->C9_PRODUTO )
	    Aadd( aTmpPVl , SF4->F4_ISS=="S")
        Aadd( aTmpPVl , SC9->(RecNo())  )
        Aadd( aTmpPVl , SC5->(Recno())  )
	    Aadd( aTmpPVl , SC6->(Recno())  )
        Aadd( aTmpPVl , SE4->(Recno())  )
        Aadd( aTmpPVl , SB1->(Recno())  )
	    Aadd( aTmpPVl , SB2->(Recno())  )
        Aadd( aTmpPVl , SF4->(Recno())  )
        Aadd( aTmpPVl , SC9->C9_LOCAL   )
	    Aadd( aTmpPVl , 1               )
        Aadd( aTmpPVl , SC9->C9_QTDLIB2 )
		
	    Aadd( aPVlNFs, aClone(aTmpPVl))
        _nRegSC6 := SC6->(Recno())

        //GAP179 | Ajuste no frete do documento de carga DAC 20/05/2024
        If !Empty(_cTransp)
     	    _aTransp := StrTokArr(_cTransp,";")
            If Len(_aTransp) > 0
                _cTransp := _aTransp[1]
                _cTpFre := If(Len(_aTransp) > 1,_aTransp[2], "C")  //Caso nao localize trazer tipo de Frete como CIF  
                If SC5->(RecLock("SC5",.F.))
                    SC5->C5_TRANSP :=  _cTransp
                    SC5->C5_TPFRETE:=  _cTpFre
                    SC5->(MsUnlock())
                Endif
            Endif 
        Endif 
	    /*
        *****************************
	    *'Gera nota fiscal de saÃ­da.'*
	    *****************************
        */
	    cNotaSer  := MAPVLNFS(aPVlNFs,cSerie,.F.,.F.,.T.,.F.,.F.,1,0,.T.,.F.,,,)
        oSay:SetText("Atualizando Faturanento pedido: " + (cCabAlias)->C6_NUM+" ...")
        SF2->(DbSetOrder(1))
		If !SF2->(MsSeek(FWxFilial("SF2")+cNotaSer+cSerie))
            _cMsg := "Não foi possivel faturar Pedido "+(cCabAlias)->C6_NUM+" item "+(cCabAlias)->C6_ITEM+" !"
            //Conout("ZFATF019 ERRO : "+_cMsg)
            U_ZGenConOut( _cMsg, "ZFATF019")
            If _lJob
                FWAlertWarning(_cMsg,"ATENCAO")
            Endif 
            (cCabAlias)->(DbSkip())
            Aadd(_aPrev,{   _nRegSC6,;           //01/
                            .F. ,;               //02 Indica que foi faturado //GAP228 -Integração Faturamento Autoware DAC 25/01/2025
                            _cMsg ;
                        })
            Loop 
        Endif     

        SA1->(DbSetOrder(1))
        SA1->(MsSeek(FWxFilial("SA1")+SF2->F2_CLIENTE+SF2->F2_LOJA))
        Aadd(aDadosDoc,{SF2->F2_SERIE,SF2->F2_DOC,SF2->F2_EMISSAO,SF2->F2_CLIENTE,SF2->F2_LOJA,SA1->A1_NOME,SF2->F2_VALBRUT,SF2->F2_VALMERC})
        SD2->(DbSetOrder(3))
        SD2->(MsSeek(FWxFilial("SD2")+SF2->F2_DOC+SF2->F2_SERIE+SF2->F2_CLIENTE+SF2->F2_LOJA))
        While SD2->(!Eof()) .And. SD2->D2_DOC     == SF2->F2_DOC     .And. SD2->D2_SERIE == SF2->F2_SERIE   ;
                            .And. SD2->D2_CLIENTE == SF2->F2_CLIENTE .And. SD2->D2_LOJA  == SF2->F2_LOJA
            _cMsg := ""
            //montar MsSeek para reposicionar SC6 DAC*** 23/05/2025
            //_nRegSC6 := SC6->(Recno())

            // GAP167  Previsao de Faturamento 
            //Guardo informacoes para atualizar  Previsao DAC 09/05/2024
            If _lPrevFat
                Aadd(_aPrev,{  _nRegSC6,;           //01/
                                .T. ,;               //02 Indica que foi faturado //GAP228 -Integração Faturamento Autoware DAC 25/01/2025
                                "" ;
                            })
            Endif                    
            SDB->(DbSetOrder(1))
            VV1->(DbSetOrder(2))

            If SDB->(MsSeek(FWxFilial("SDB")+SD2->D2_COD+SD2->D2_LOCAL+SD2->D2_NUMSEQ)) .And. ;
                VV1->(MsSeek(FWxFilial("VV1")+SDB->DB_NUMSERI))
                    
                VV1->(RecLock("VV1",.F.))
                VV1->VV1_SITVEI := "1"
                VV1->VV1_ULTMOV := "S"
                VV1->(MsUnLock())
                U_VM011DNF() //Gera a Tabela CD9
                If !Empty(Alltrim((cCabAlias)->C6_PEDCLI))
                    //Atualizar VRK VRJ GAP228  DAC 23/05/2025    
                    If !ZF019AtVRK(SD2->D2_PEDIDO, SD2->D2_ITEMPV, SD2->D2_COD, (cCabAlias)->C6_PEDCLI, SD2->D2_DOC, @_cMsg  )
                        _cMsg:= "Nao foi possivel atualizar tabela de orcamentos veiculos, , comunicar ADM Sistemas!"
                        U_ZGenConOut( _cMsg, "ZFATF019") 
                        Aadd(_aPrev,{   _nRegSC6,;           //01/
                                        .F. ,;               //02 Indica que foi faturado //GAP228 -Integração Faturamento Autoware DAC 25/01/2025
                                        _cMsg ;
                                    })
                        If !_lJob
                            FWAlertWarning(_cMsg,"ATENCAO")
                        Endif 
                    Endif 

                    /*
                    cQuery := " UPDATE " + RetSqlName("VRK") + " VRK "
                    cQuery += "     SET VRK.VRK_ITETRA = '01', "   //Item do Atendimento      
                    cQuery += "         VRK.VRK_NUMTRA = 'F'" + SD2->D2_DOC + "' "
                    cQuery += " WHERE D_E_L_E_T_ = ' ' "
                    cQuery += "     AND VRK.VRK_FILIAL = '"  + FWxFilial("VRK") + "' "
                    cQuery += "     AND VRK.VRK_CHASSI = '"  + SDB->DB_NUMSERI + "' "
                    cQuery += "     AND VRK.VRK_ITETRA = ' ' "
			        cQuery += "     AND VRK.VRK_CANCEL   <> '1' "  


                    cQuery := ""
                    cQuery += " UPDATE "+RetSqlName("VRJ")
                    cQuery += " SET VRJ_STATUS = 'F' , "
                    cQuery += "     VRJ_XINTEG = ' ' "
                    cQuery += " WHERE  VRJ_FILIAL = '" + FWxFilial("VRJ")         + "'" 
                    cQuery += "    AND VRJ_PEDCOM = '" + (cCabAlias)->C6_PEDCLI + "'"
                    cQuery += "    AND VRJ_STATUS <> 'F' , "
                    cQuery += "    AND D_E_L_E_T_ = ' '"


                    nStatus := TCSqlExec(cQuery)
                    If (nStatus < 0)
                        _cMsg   := "Erro atualizacao VRJ "+CrLf+TCSQLError()
                        U_ZGenConOut( _cMsg, "ZFATF019")
                        Aadd(_aPrev,{   _nRegSC6,;           //01/
                                        .F. ,;               //02 Indica que foi faturado //GAP228 -Integração Faturamento Autoware DAC 25/01/2025
                                        _cMsg ;
                                    })
                        If !_lJob
                            FWAlertWarning(_cMsg,"ATENCAO")
                        Endif 
                    EndIf
                    cQuery := " UPDATE " + RetSqlName("VRK") + " VRK "
                    cQuery += "     SET VRK.VRK_ITETRA = '01', "   //Item do Atendimento      
                    cQuery += "         VRK.VRK_NUMTRA = 'F'" + SD2->D2_DOC + "' "
                    cQuery += " WHERE D_E_L_E_T_ = ' ' "
                    cQuery += "     AND VRK.VRK_FILIAL = '"  + FWxFilial("VRK") + "' "
                    cQuery += "     AND VRK.VRK_CHASSI = '"  + SDB->DB_NUMSERI + "' "
                    cQuery += "     AND VRK.VRK_ITETRA = ' ' "
			        cQuery += "     AND VRK.VRK_CANCEL   <> '1' "  
                    nStatus := TCSqlExec(cQuery)
                    If (nStatus < 0)
                        _cMsg   := "Erro atualizacao VRK "+CrLf+TCSQLError()
                        U_ZGenConOut( _cMsg, "ZFATF019")
                        Aadd(_aPrev,{   _nRegSC6,;           //01/
                                        .F. ,;               //02 Indica que foi faturado //GAP228 -Integração Faturamento Autoware DAC 25/01/2025
                                        _cMsg ;
                                    })
                        If !_lJob
                            FWAlertWarning(_cMsg,"ATENCAO")
                        Endif 
                    EndIf
                    //U_CMVAUT04((cCabAlias)->VRJ_PEDIDO)
                    //GAP228 -Integração Faturamento Autoware DAC 02/10/2024
                    cQuery := "  UPDATE " + RetSqlName("SC6") + " SC6 "
                    cQuery += "     SET SC6.C6_XNUMTRA = 'F" + SD2->D2_DOC + "' "
                    cQuery += " WHERE   SC6.D_E_L_E_T_  = ' ' "
                    cQuery += "     AND SC6.C6_FILIAL   = '" + FWxFilial("SC6") + "' "
                    cQuery += "     AND SC6.C6_PEDCLI   = '" + (cCabAlias)->C6_PEDCLI + "' "
                    cQuery += "     AND  SC6.C6_CHASSI  = '"  + SDB->DB_NUMSERI + "' "
                    nStatus := TCSqlExec(cQuery)
                    If (nStatus < 0)
                        _cMsg   := "Erro atualizacao C6_XNUMTRA "+CrLf+TCSQLError()
                        U_ZGenConOut( _cMsg, "ZFATF019")
                        Aadd(_aPrev,{   _nRegSC6,;           //01/
                                        .F. ,;               //02 Indica que foi faturado //GAP228 -Integração Faturamento Autoware DAC 25/01/2025
                                        _cMsg ;
                                    })
                        If !_lJob
                            FWAlertWarning(_cMsg,"ATENCAO")
                        Endif 
                    EndIf
                    */
                EndIf
            EndIf
            SD2->(DbSkip())
        EndDo
        (cCabAlias)->(DbSkip())
    EndDo

    If Len(aDadosDoc) <> 0
        NotaDados(aDadosDoc)
    EndIf
    //GAP228 -Integração Faturamento Autoware DAC 25/01/2025
    //Não utilizar aqui tera que estornar os empenhos para poder retirar
    // GAP167  Previsao de Faturamento  DAC 09/05/2024
    If Len(_aPrev) > 0
        XZFAT9ATPV(_aPrev)
    Endif
    if lContinua
        StartJob("U_CMVAUT04", GetEnvServer(), .F.)//, cEmpAnt, cFilAnt)
    Endif
Return Nil





//Atualização da VRK baseado no SC6
Static Function ZF019AtVRK(_cNumPed, _cItemPed, _cCodPro, _cPedVeic, _cNumDoc, _cMsg)
Local _cAliasPesq	:= GetNextAlias()                   As Character
Local _lRet			:= .F. 								As Logical

Begin Sequence 
	BeginSql Alias _cAliasPesq //Define o nome do alias temporário 
        %NoParser%
		SELECT 	 VRK.R_E_C_N_O_ 	NREGVRK
				, VRJ.R_E_C_N_O_ 	NREGVRJ
                , SC6.R_E_C_N_O_ 	NREGSC6
   		FROM  	%Table:VRK% VRK
		JOIN  	%Table:SC6% SC6
            ON  SC6.%notDel% 
			AND	SC6.C6_FILIAL	= %FWxFilial:SC6% 
			AND SC6.C6_NUM 	    = %Exp:_cNumPed%  
			AND SC6.C6_ITEM 	= %Exp:_cItemPed% 
			AND SC6.C6_PRODUTO	= %Exp:_cCodPro%
            AND SC6.C6_PEDCLI   = %Exp:_cPedVeic%
        JOIN    %Table:VRJ% VRJ
			ON  VRJ.%notDel%
			AND VRJ.VRJ_FILIAL 	= %FWxFilial:VRJ%
			AND VRJ.VRJ_PEDCOM 	= SC6.C6_PEDCLI  
        WHERE 	VRK.%notDel% 
			AND VRK.VRK_FILIAL 	= %FWxFilial:VRK%
           	AND VRK.VRK_PEDIDO 	= VRJ.VRJ_PEDIDO 
            AND VRK.VRK_XID  	= TO_NUMBER(SC6.C6_XIDITEM)  
            AND VRK.VRK_CHASSI  = SC6.C6_CHASSI
			AND VRK.VRK_CANCEL  <> '1'   
	EndSql
	If (_cAliasPesq)->(Eof()) 
		_cMsg   :=  "Não localizado relacionamento pedido "+_cNumPed+ " item "+_cItemPed+" produto "+_cCodPro+" para a nota "+_cNumDoc
        _cMsg   += " para ataualização dos relacionamento VRK e VRJ"    
		Break  
	Endif 
	//Comparar 
	While (_cAliasPesq)->(!Eof())
		VRK->(DbGoto((_cAliasPesq)->NREGVRK))
        If RecLock("VRK", .F. )
            VRK->VRK_ITETRA = '01'
            VRK->VRK_NUMTRA = 'F'
			VRK->(MsUnlock())
		Endif 
		VRJ->(DbGoto((_cAliasPesq)->NREGVRJ))
        If RecLock("VRJ", .F. )
            VRJ->VRJ_STATUS = 'F'
            VRJ->VRJ_XINTEG = ' '
			VRJ->(MsUnlock())
		Endif 
		SC6->(DbGoto((_cAliasPesq)->NREGSC6))
        If RecLock("SC6", .F. )
            SC6->C6_XNUMTRA = "F" + _cNumDoc
			SC6->(MsUnlock())
		Endif 
		(_cAliasPesq)->(DbSkip())
	EndDo 
	_lRet := .T.
End Sequence 

Return _lRet 

/*
=======================================================================================
Programa.:             NotaDados 
Autor....:              
Data.....:              
Descricao / Objetivo: Monta Tela de Confirmacao da Notas Geradas
=======================================================================================
*/

Static Function NotaDados(aDadosDoc)
Local   aObjects  As Array
Local   aInfo     As Array
Local   aSizeAut  As Array
Local   aPosObj   As Array
Local   aButtons  As Array

Private oGerNota  As Object

    aObjects  := {}
    aInfo     := {}
    aSizeAut  := MsAdvSize()
    aPosObj   := {}
    aButtons  := {}

    Aadd( aObjects, { 50, 40, .T., .T., .T. } )
    Aadd( aObjects, { 60, 70, .T., .T. ,.T.} )
    aInfo := { aSizeAut[ 1 ], aSizeAut[ 2 ], aSizeAut[ 3 ], aSizeAut[ 4 ], 2, 2 }
    aPosObj := MsObjSize( aInfo, aObjects, , .T. )
   
    //Monta o dialog Principal
    oGerNota:= MSDIALOG():Create()
    oGerNota:cName      := "oGerNota"
    oGerNota:cCaption   := "Notas Fiscais Geradas"
    oGerNota:nLeft      := aSizeAut[7]
    oGerNota:nTop       := aSizeAut[1]
    oGerNota:nWidth     := aSizeAut[5]
    oGerNota:nHeight    := aSizeAut[6]+25
    oGerNota:lShowHint  := .F.
    oGerNota:lCentered  := .T.
    oGerNota:bInit      := {|| EnchoiceBar(oGerNota,{||oGerNota:End()},{||oGerNota:End()},,aButtons,,,.F.,.F.,.F.,.F.,.F.,.F. ) }

    InstObj(@oGerNota,aDadosDoc)
Return Nil 


/*
=======================================================================================
Programa.:              InstObj
Autor....:              
Data.....:              
Descricao / Objetivo: Monta uma ListBox com as Notas de Saida Geradas
=======================================================================================
*/
Static Function InstObj(oGerNota,aDadosDoc)
Local   aSizeAut    As Array

Private aListDocs   As Array
Private lMarkAll    As Logical
Private oListDocs   As Object

Default oGerNota    := Nil

    aSizeAut    := MsAdvSize()
    aListDocs   := {}
    lMarkAll    := .T.

    fwfreeobj(oListDocs)
    oListDocs := Nil

    @ aSizeAut[2],aSizeAut[1] LISTBOX oListDocs FIELDS HEADER "Serie","Numero","Data Emissao","Cliente","Loja","Nome"/*,"Valor Bruto","Valor Produtos"*/  SIZE aSizeAut[3],aSizeAut[4]-21.5 PIXEL OF oGerNota

    oListDocs:SetArray( aDadosDoc )
    oListDocs:bLine := {||{aDadosDoc[oListDocs:nAt,1],;
                        aDadosDoc[oListDocs:nAt,2],;
                        aDadosDoc[oListDocs:nAt,3],;
                        aDadosDoc[oListDocs:nAt,4],;
                        aDadosDoc[oListDocs:nAt,5],;
                        aDadosDoc[oListDocs:nAt,6]}}/*,;
                        aDadosDoc[oListDocs:nAt,7],;
                        aDadosDoc[oListDocs:nAt,8]}}*/
    oGerNota:Activate() //Exibe a dialog ao usuario
Return Nil


/*
=======================================================================================
Programa.:              fCanNotas
Autor....:              
Data.....:              
Descricao / Objetivo:  Chama a Funcao de Exclusao de Documento de Saida e realiza o 
                        Estrono dos Chassis
=======================================================================================
*/
Static Function fCanNotas(oSay)
    Mata521A()
    If Estor(oSay,,.T.)
        StartJob("U_CMVAUT04", GetEnvServer(), .F.)//, cEmpAnt, cFilAnt)
    Endif
Return(Nil)


/*
=======================================================================================
Programa.:              fDevNotas
Autor....:              
Data.....:              
Descricao / Objetivo: Geracao das notas de Devolucao  
=======================================================================================
*/
Static Function fDevNotas()

Private INCLUI := .T.
Private ALTERA := .F.

Return U_ZFATF020("SF1",1,3)


/*
=======================================================================================
Programa.:             FMark 
Autor....:              
Data.....:              
Descricao / Objetivo: Executa a gravacao do retorno da Consulta EspecÃ­fica.
@Param...:	oBrowse     - Objeto da Browse
			cReadVar	- Campo de retorno da Consulta EspecÃ­fica
			cChave		- Campo(s) a serem gravados no retorno da Consulta EspecÃ­fica
			lMult		- Indica se a tela permicao selec de mÃºltiplos registros

=======================================================================================
*/
Static function FMark(oBrowse)
    Local cAlias	:=	oBrowse:Alias()
    Local cMark	    :=	cMarca //oBrowse:Mark()
    Local nRecno    := 0
    Local nPos      := 0
    Local _lPrevFat := FWIsInCallStack("U_XZFT19FT") 

    nRecno := (cAlias)->(Recno()) 
    //GAP167  Previsao de Faturamento
    //Somente deixar marcar e desmarcar caso nao seja previsao
    If !_lPrevFat
        If RecLock(cAlias, .F. )
            (cAlias)->C6_OK := Iif( (cAlias)->C6_OK == cMark, "  ", cMark )
    	    (cAlias)->(MsUnlock())
        EndIf  
    Endif
    aBrwCli := {}
    aBrwPrd := {}
    aBrwTot := {}

    (cAlias)->(DbGoTop())
    While (cAlias)->(!Eof())
        If !Empty((cAlias)->C6_OK)
            nPos := aScan(aBrwCli,{|x| x[1] == (cAlias)->C5_CLIENTE+(cAlias)->C5_LOJACLI})
            If nPos <> 0
                aBrwCli[nPos,03] := Transform(Val(StrTran(StrTran(alltrim(aBrwCli[nPos,03]),".",""),",","."))+(cAlias)->C6_XVLRVDA,"@E 99,999,999.99")
            Else
                Aadd(aBrwCli,{(cAlias)->C5_CLIENTE+(cAlias)->C5_LOJACLI,(cAlias)->A1_NOME,Transform((cAlias)->C6_XVLRVDA,"@E 99,999,999.99")})
            EndIf
            nPos := aScan(aBrwPrd,{|x| x[1] == (cAlias)->C6_PRODUTO})
            If nPos <> 0
                aBrwPrd[nPos,03] := Transform(Val(StrTran(StrTran(alltrim(aBrwPrd[nPos,03]),".",""),",","."))+(cAlias)->C6_XVLRVDA,"@E 99,999,999.99")            
            Else
                Aadd(aBrwPrd,{(cAlias)->C6_PRODUTO,(cAlias)->B1_DESC,Transform((cAlias)->C6_XVLRVDA,"@E 99,999,999.99")})
            EndIf
            If Len(aBrwTot) == 0
                Aadd(aBrwTot,{Transform((cAlias)->C6_XVLRVDA,"@E 99,999,999.99")})
            Else
                aBrwTot[01,01] := Transform(Val(StrTran(StrTran(alltrim(aBrwTot[01,01]),".",""),",","."))+(cAlias)->C6_XVLRVDA,"@E 99,999,999.99")            
            EndIf
        EndIf
        (cAlias)->(DbSkip())
    EndDo

    (cAlias)->(DbGoTo(nRecno))
    oTBrwsCli:SetArray(aBrwCli) 
    //oTBrwsCli:Refresh()
    oTBrwsPrd:SetArray(aBrwPrd)
    //oTBrwsPrd:Refresh()
    oTBrwsTot:SetArray(aBrwTot)
    //oTBrwsTot:Refresh()

    //fResFat()
    //oBrowse:Refresh()
    //oDlg01:Refresh()
Return Nil 

/*
=======================================================================================
Programa.:              FMarkAll
Autor....:              
Data.....:              
Descricao / Objetivo:  Inverte a indicacao de selecao de todos registros do Browse.
@Param...:		       oBrowse	->	Objeto contendo campo de selecao
=======================================================================================
*/
Static Function FMarkAll( oBrowse )
Local cAlias	as character
Local cMark	    as character
Local nRecno	as numeric
Local _lPrevFat := FWIsInCallStack("U_XZFT19FT") 

    //GAP167  Previsao de Faturamento
    //Somente deixar marcar e desmarcar caso nao seja
    If !_lPrevFat
        Return Nil
    Endif
    nRecno := (cAlias)->(Recno()) 
    cAlias	:=	oBrowse:Alias()
    cMark	:=	cMarca //oBrowse:Mark()
    nRecno	:=	( cAlias )->( Recno() )
    aBrwCli := {}
    aBrwPrd := {}
    aBrwTot := {}

    ( cAlias )->( DBGoTop() )
    While ( cAlias )->( !Eof() )
        If RecLock( cAlias, .F. )
    		( cAlias )->C6_OK := Iif( alltrim(( cAlias )->C6_OK) == cMark, "  ", cMark )
    		( cAlias )->( MsUnlock() ) 
    	EndIf
        If !Empty((cAlias)->C6_OK)
            nPos := aScan(aBrwCli,{|x| x[1] == (cAlias)->C5_CLIENTE+(cAlias)->C5_LOJACLI})
            If nPos <> 0
                aBrwCli[nPos,03] := Transform(Val(StrTran(StrTran(alltrim(aBrwCli[nPos,03]),".",""),",","."))+(cAlias)->C6_XVLRVDA,"@E 99,999,999.99")
            Else
                Aadd(aBrwCli,{(cAlias)->C5_CLIENTE+(cAlias)->C5_LOJACLI,(cAlias)->A1_NOME,Transform((cAlias)->C6_XVLRVDA,"@E 99,999,999.99")})
            EndIf
            nPos := aScan(aBrwPrd,{|x| x[1] == (cAlias)->C6_PRODUTO})
            If nPos <> 0
                aBrwPrd[nPos,03] := Transform(Val(StrTran(StrTran(alltrim(aBrwPrd[nPos,03]),".",""),",","."))+(cAlias)->C6_XVLRVDA,"@E 99,999,999.99")            
            Else
                Aadd(aBrwPrd,{(cAlias)->C6_PRODUTO,(cAlias)->B1_DESC,Transform((cAlias)->C6_XVLRVDA,"@E 99,999,999.99")})
            EndIf
            If Len(aBrwTot) == 0
                Aadd(aBrwPrd,{Transform((cAlias)->C6_XVLRVDA,"@E 99,999,999.99")})
            Else
                aBrwTot[01,03] := Transform(Val(StrTran(StrTran(alltrim(aBrwPrd[01,01]),".",""),",","."))+(cAlias)->C6_XVLRVDA,"@E 99,999,999.99")            
            EndIf
        EndIf
    	( cAlias )->( DBSkip() )
    End
    ( cAlias )->( DBGoTo( nRecno ) )
    oTBrwsCli:SetArray(aBrwCli) 
    //oTBrwsCli:Refresh()
    oTBrwsPrd:SetArray(aBrwPrd)
    //oTBrwsPrd:Refresh()
    oTBrwsTot:SetArray(aBrwPrd)
    //oTBrwsTot:Refresh()
    //fResFat()
    //oBrowse:Refresh()
    //oDlg01:Refresh()
Return Nil


/*
=======================================================================================
Programa.:             fResFat 
Autor....:              
Data.....:              
Descricao / Objetivo:  Funcao nao utilizada 
=======================================================================================
*/
Static Function fResFat()
Local   aObjects  As Array
Local   aInfo     As Array
Local   aSizeAut  As Array
Local   aPosObj   As Array
Local   aButtons  As Array

Private aListDocs As Array
Private lMarkAll  As Logical
Public  oResFat   As Object

    aObjects  := {}
    aInfo     := {}
    aSizeAut  := MsAdvSize()
    aPosObj   := {}
    aButtons  := {}

    Aadd( aObjects, { 50, 40, .T., .T., .T. } )
    Aadd( aObjects, { 60, 70, .T., .T. ,.T.} )
    aInfo := { aSizeAut[ 1 ], aSizeAut[ 2 ], aSizeAut[ 3 ], aSizeAut[ 4 ], 2, 2 }
    aPosObj := MsObjSize( aInfo, aObjects, , .T. )
    aDadosDoc := {{"000001","01","CARLOS LEOANRDO FERREIRA DE MIRANDA","100.000.000,00"}}
    fwfreeobj(oResFat)
    oResFat := Nil

    @ aSizeAut[2],aSizeAut[1] LISTBOX oResFat FIELDS HEADER "Cliente","Loja","Nome","Valor"  SIZE aSizeAut[3],aSizeAut[4]-21.5 PIXEL OF oPnlWnd2

    oResFat:SetArray( aDadosDoc )
    /*
    oResFat:bLine := {||{aDadosDoc[oResFat:nAt,1],;
                         aDadosDoc[oResFat:nAt,2],;
                         aDadosDoc[oResFat:nAt,3],;
                         aDadosDoc[oResFat:nAt,4]}}
    */
Return Nil 


/*
=======================================================================================
Programa.:             Boleto 
Autor....:              
Data.....:              
Descricao / Objetivo: Geracao de Boletos  
=======================================================================================
*/
Static Function Boleto(cCabAlias)
Local aArea		:= GetArea()
Local aAreaVRJ	:= VRJ->(GetArea())
Local aAreaSE1	:= SE1->(GetArea())
Local cPerg		:= "CMVBOLVEI"

    ValidPerg(cPerg)
    DbSelectArea("SE1")
    SE1->(DbSetOrder(1))//E1_FILIAL+E1_PREFIXO+E1_NUM+E1_PARCELA+E1_TIPO

    If SE1->(MsSeek(FWxFilial("SE1") + "PVM" + (cCabAlias)->C6_NUM))
	    If Pergunte(cPerg)
		    U_RF01B062(/*xBanco*/MV_PAR02,/*xAgencia*/MV_PAR03,/*xConta*/MV_PAR04,/*xSubCt*/MV_PAR01,/*lSetup*/,/*cNotIni*/,/*cNotFim*/,/*cSerie*/,SE1->(E1_FILIAL+E1_PREFIXO+E1_NUM))
	    EndIf
    Else
	    Alert("Nao Existe Titulo para esse Pedido ")
    EndIf

    RestArea(aAreaSE1)
    RestArea(aAreaVRJ)
    RestArea(aArea)
Return Nil



/*
=======================================================================================
Programa.:              ValidPerg
Autor....:              
Data.....:              
Descricao / Objetivo:  Cria as Perguntas para geracao de boletos 
=======================================================================================
*/
Static Function ValidPerg(cPerg)
Local _sAlias := Alias()
Local aRegs   := {}
Local i,j

    DbSelectArea("SX1")
    SX1->(DbSetOrder(1))

    cPerg := PADR(cPerg,10)
    Aadd(aRegs,{cPerg,"01","SubConta       ?","","","mv_ch1","C",3,0,1,"G" ,"","MV_PAR01","","","","","","","","","","","","","","","","","","","","","","","","","","","","",""})
    Aadd(aRegs,{cPerg,"02","Banco          ?","","","mv_ch2","C",3,0,1,"G" ,"","MV_PAR02","","","","","","","","","","","","","","","","","","","","","","","","","SA6","","","",""})
    Aadd(aRegs,{cPerg,"03","Agencia        ?","","","mv_ch3","C",5,0,1,"G" ,"","MV_PAR03","","","","","","","","","","","","","","","","","","","","","","","","","","","","",""})
    Aadd(aRegs,{cPerg,"04","Conta          ?","","","mv_ch4","C",10,0,1,"G","","MV_PAR04","","","","","","","","","","","","","","","","","","","","","","","","","","","","",""})

    For i:=1 To Len(aRegs)
    	If SX1->(!MsSeek(cPerg+aRegs[i,2]))
    		RecLock("SX1",.T.)
    		For j:=1 To SX1->(FCount())
    			If j <= Len(aRegs[i])
    				SX1->(FieldPut(j,aRegs[i,j]))
    			EndIf
    		Next
    		SX1->(MsUnlock())
    	Endif
    Next
    DbSelectArea(_sAlias)
Return Nil

/*
=======================================================================================
Programa.:              AtuTbPrc
Autor....:              
Data.....:              
Descricao / Objetivo: Funcao nao utilizada  
=======================================================================================
*/
Static Function AtuTbPrc()
Private cPerg     := "ZVEIF004"
    // Cria as perguntas em SX1
    Criaperg()

    // Monta tela de paramentos para usuario, se cancelar sair
    If !Pergunte(cPerg,.T.)
        Return Nil
    End    
    
    MsAguarde({|| fBuscPed()}, "Aguarde...", "Selecionando os Pedidos em Abertos...")
Return Nil



/*
=======================================================================================
Programa.:              fBuscPed
Autor....:              
Data.....:              
Descricao / Objetivo: Busca Pedido em aberto   
=======================================================================================
*/
Static Function fBuscPed()
Local cQuery     := ""
Local cQry       := ""
Local lRet       := .T.
Local nTotal     := 0
Local nAtual     := 0
Local aDados     := {}
Local cPedidos   := GetNextAlias()
Local cQtPed     := GetNextAlias()

Private cErro    := ""
    
    cQry := CrLf + " SELECT * "
    cQry += CrLf + " FROM "+RetSQLName("VRJ") + " VRJ "
    cQry += CrLf + "    WHERE   VRJ.VRJ_FILIAL  = '" + FWxFilial("VRJ") + "' "
    cQry += CrLf + "        AND VRJ.VRJ_STATUS  = 'A' "
    cQry += CrLf + "        AND VRJ_DATDIG      >= '"  + DTOS(MV_PAR01) + "' AND VRJ_DATDIG <= '"  + DTOS(MV_PAR02) + "'"
    cQry += CrLf + "        AND VRJ.D_E_L_E_T_  = ' ' "

    cQry := ChangeQuery(cQry)

    If Select(cQtPed) > 0 ; (cQtPed)->(DbCloseArea()) ; EndIf
    DbUseArea(.T.,"TOPCONN",TCGENQRY(,,cQry),cQtPed,.T.,.T.)                  
    If Select(cQtPed) > 0 ; Count To nTotal           ; EndIf

    cQuery :=  CrLf + " SELECT  C6_FILIAL       FILIAL  ,"
    cQuery +=  CrLf + "         C6_PEDCLI       PEDCOM  ,"
    cQuery +=  CrLf + "         C5_CONDPAG      FORPAG  ,"
    cQuery +=  CrLf + "         C5_CLIENTE      CODCLI  ,"
    cQuery +=  CrLf + "         C5_LOJACLI      LOJA    ,"
    cQuery +=  CrLf + "         VRJ_DATDIG      DATDIG  ,"
    cQuery +=  CrLf + "         C5_NATUREZ      NATURE  ,"
    cQuery +=  CrLf + "         VRJ_STATUS      STATUS  ,"
    cQuery +=  CrLf + "         C6_NUM          PEDIDO  ,"
    cQuery +=  CrLf + "         C6_ITEM         ITEPED  ,"
    cQuery +=  CrLf + "         C6_XMODVEI      MODVEI  ,"
    cQuery +=  CrLf + "         SC6.R_E_C_N_O_  RECNO   ,"
    cQuery +=  CrLf + "         C6_OPER         OPER    ,"
    cQuery +=  CrLf + "         C6_XSEGMOD      SEGMOD  ,"
    cQuery +=  CrLf + "         C6_XFABMOD      FABMOD  ,"
    cQuery +=  CrLf + "         C6_XCOREXT      COREXT  ,"
    cQuery +=  CrLf + "         C6_XCORINT      CORINT  ,"
    cQuery +=  CrLf + "         C6_CHASSI       CHASSI  ,"
    cQuery +=  CrLf + "         C6_XCODMAR      CODMAR  ,"
    cQuery +=  CrLf + "         C6_XPRCTAB      VALTAB  ,"
    cQuery +=  CrLf + "         C6_TES          TES     ,"
    cQuery +=  CrLf + "         C6_XVLRVDA      VALVDA  ,"
    cQuery +=  CrLf + "         C6_XVLRPRD      VALPRE  ,"
    cQuery +=  CrLf + "         C6_PRCVEN       VALMOV  ,"
    cQuery +=  CrLf + "         C6_XBASST       XBASST  ,"
    cQuery +=  CrLf + "         UTL_RAW.CAST_TO_VARCHAR2(dbms_lob.substr(C5_XMENSER, 2000, 1)) OBSPED  "
    cQuery +=  CrLf + " FROM " + RetSQLName("SC6") + " SC6 "

    cQuery +=  CrLf + "     INNER JOIN " + RetSQLName("SC5") + " SC5 "
    cQuery +=  CrLf + "         ON  SC5.C5_FILIAL  = SC6.C6_FILIAL "
    cQuery +=  CrLf + "         AND SC5.C5_NUM     = SC6.C6_NUM    "
    cQuery +=  CrLf + "         AND SC5.D_E_L_E_T_ = ' ' "

    cQuery +=  CrLf + " WHERE  SC6.C6_FILIAL  = '" + FWxFilial("SC6") + "' "
    cQuery +=  CrLf + "     AND SC6.C6_QTDEMP  = 0             "
    cQuery +=  CrLf + "     AND SC6.C6_NOTA    = ' '           "
    cQuery +=  CrLf + "     AND SC6.C6_QTDENT < SC6.C6_QTDVEN  "
    cQuery +=  CrLf + "     AND SC6.C6_BLQ    IN(' ','N')      "
    cQuery +=  CrLf + "     AND SC6.C6_ENTREG BETWEEN '" + Dtos(MV_PAR01) + "' AND '" + Dtos(MV_PAR02) + "'"
    cQuery +=  CrLf + "     AND SC6.D_E_L_E_T_ = ' ' "
    cQuery +=  CrLf + " ORDER BY SC6.C6_NUM,SC6.C6_ITEM "

    cQuery := ChangeQuery(cQuery)

    DbUseArea(.T.,"TOPCONN",TCGENQRY(,,cQuery),cPedidos,.T.,.T.)
    If Select(cPedidos) > 0
        ProcRegua(nTotal)
        (cPedidos)->(DbGoTop())

        While !(cPedidos)->(EOF())
            aDados  := {}
            cPed    := (cPedidos)->PEDIDO
            nAtual  ++
            While !(cPedidos)->(Eof()) .And. (cPedidos)->PEDIDO == cPed
                MsProcTxt("Atualizando Pedidos: " + cValToChar(nAtual) + " de " + cValToChar(nTotal) + "  Pedido:" + cPed  )
                //Busca preco da tabela
                nPrec     := (cPedidos)->VALTAB
                _nXBasst  := (cPedidos)->XBASST
                nPrec     := BuscaTab( (cPedidos)->FILIAL , (cPedidos)->CODMAR , (cPedidos)->MODVEI , (cPedidos)->SEGMOD , (cPedidos)->FABMOD ) 
                _nXBasst  := BuscaSt( (cPedidos)->FILIAL  , (cPedidos)->CODMAR , (cPedidos)->MODVEI , (cPedidos)->SEGMOD , (cPedidos)->FABMOD ) 
                Aadd(aDados,{  (cPedidos)->FILIAL , (cPedidos)->PEDIDO , (cPedidos)->ITEPED , nPrec, nPrec, _nXBasst, (cPedidos)->TES , (cPedidos)->OPER })
                (cPedidos)->(DbSkip())
            EndDo
            If !AtualPed( aDados )
                MsgInfo("Pedidos  " + cPed +  "  Nao Atualizado!", "Atualiza Preco Tabela")
                MsgInfo(cErro)
                cErro := " "
            EndIf
            If !AtuXBAS( aDados )
                MsgInfo("Pedidos  " + cPed +  "  Nao Atualizado!", "Atualiza Preco Tabela")
                MsgInfo(cErro)
                cErro := " "
            EndIf
        EndDo

        (cPedidos)->(DbCloseArea())
        MsgInfo("Pedidos  Atualizados com Sucesso!", "Atualiza Preco Tabela") 
    Else
        lRet := .F. 
        MsgAlert("Nao Existem Pedidos em Abertos para Atualizar!", "Atualiza Preco Tabela")
    EndIf
Return lRet


/*
=======================================================================================
Programa.:             AtualPed 
Autor....:              
Data.....:              
Descricao / Objetivo: Atualiza Pedidos  
=======================================================================================
*/
Static Function AtualPed(aCampos)
Local i          := 1
Local lRet       := .T.
Local oModel     := FWLoadModel( 'VEIA060' )           //Modelo
Local oModelVRK  := oModel:GetModel( "MODEL_VRK" )    //SubModelo
    ProcRegua(Len(aCampos))
    DbSelectArea("VRK")
    VRK->(DbSetOrder(1))

    oModel:SetOperation( 4 )  //Alteracao
    For i := 1 to Len(aCampos)
        dbSelectArea( 'VRJ' )
        VRJ->( dbSetOrder(1) )
        If VRJ->( MsSeek( aCampos[i][1] + ALLTRIM(aCampos[i][2] ) ))
           oModel:Activate()
           If ( oModelVRK:SeekLine({{"VRK_FILIAL", aCampos[i][1]}, {"VRK_PEDIDO", ALLTRIM(aCampos[i][2])}, {"VRK_ITEPED", aCampos[i][3]} })  .And. !oModelVRK:IsDeleted() )	
                If !( oModel:SetValue("MODEL_VRK", "VRK_VALTAB"  , (aCampos[I][4] ) ) ) 
                    lRet := .F.
                    Exit
                EndIf
                If !( oModel:SetValue("MODEL_VRK", "VRK_VALPRE"  , (aCampos[I][5] ) ) ) 
                    lRet := .F.
                    Exit
                EndIf
                If !( oModel:SetValue("MODEL_VRK", "VRK_XBASST"  , (aCampos[I][6] ) ) ) 
                    lRet := .F.
                    Exit
                EndIf
                If !( oModel:SetValue("MODEL_VRK", "VRK_CODTES"  , (aCampos[I][7] ) ) ) 
                    lRet := .F.
                    Exit
                EndIf
                If !( oModel:SetValue("MODEL_VRK", "VRK_OPER"  , (aCampos[I][8] ) ) ) 
                    lRet := .F.
                    Exit
                EndIf
                If lRet
                    If ( lRet := oModel:VldData() )
                        oModel:CommitData()
                    EndIf
                EndIf
                If !lRet
                    aErro := oModel:GetErrorMessage()
                    cErro +=  "Id do formulario de origem:" + ' [' + AllToChar( aErro[1]  ) + ']'+CRLF 
                    cErro +=  "Id do campo de origem:     " + ' [' + AllToChar( aErro[2]  ) + ']'+CRLF
                    cErro +=  "Id do formulario de erro:  " + ' [' + AllToChar( aErro[3]  ) + ']'+CRLF
                    cErro +=  "Id do campo de erro:       " + ' [' + AllToChar( aErro[4]  ) + ']'+CRLF
                    cErro +=  "Id do erro:                " + ' [' + AllToChar( aErro[5]  ) + ']'+CRLF
                    cErro +=  "Mensagem do erro:          " + ' [' + AllToChar( aErro[6]  ) + ']'+CRLF
                    cErro +=  "Mensagem da solucao:       " + ' [' + AllToChar( aErro[7]  ) + ']'+CRLF
                    cErro +=  "Valor atribuido:           " + ' [' + AllToChar( aErro[8]  ) + ']'+CRLF
                    cErro +=  "Valor anterior:            " + ' [' + AllToChar( aErro[9]  ) + ']'+CRLF
                    cErro += "Filial: " + aCampos[i][1] + " PEDIDO: " + aCampos[i][2] + " ITEM " + aCampos[i][3]  + CRLF
                Endif
                oModel:DeActivate()
            Else
                Conout( "nao encontrados as linhas do Pedido: " + "Filial: " + aCampos[i][1] + " Pedido: " + aCampos[i][2] + " Item " + aCampos[i][3] )
                lRet := .F.
            EndIf
        EndIf
    Next i
Return lRet



/*
=====================================================================================
Programa.:              AtuXBAS
Autor....:              CAOA - Sandro Ferreira
Data.....:              11/02/2022
Descricao / Objetivo:   Atualiza os Pedidos Selecionados -  Automatica preco de Venda
===================================================================================== 
*/
Static Function AtuXBAS( aCampos )
Local i          := 1
Local lRet       := .T.
Local oModel     := FWLoadModel( 'VEIA060' )           //Modelo
Local oModelVRK  := oModel:GetModel( "MODEL_VRK" )    //SubModelo

    ProcRegua(Len(aCampos))

    DbSelectArea("VRK")
    VRK->(DbSetOrder(1))
    oModel:SetOperation( 4 )  //Alteracao
    For i:=1 to Len(aCampos)
        dbSelectArea( 'VRJ' )
        VRJ->( dbSetOrder(1) )
        If VRJ->( MsSeek( aCampos[i][1] + ALLTRIM(aCampos[i][2] ) ))
           oModel:Activate()
           If ( oModelVRK:SeekLine({{"VRK_FILIAL", aCampos[i][1]}, {"VRK_PEDIDO", ALLTRIM(aCampos[i][2])}, {"VRK_ITEPED", aCampos[i][3]} })  .And. !oModelVRK:IsDeleted() )	
               If !( oModel:SetValue("MODEL_VRK", "VRK_XBASST"  , (aCampos[I][6] ) ) ) 
                   lRet := .F.
                    Exit
                EndIf
                If lRet
                    If ( lRet := oModel:VldData() )
                        oModel:CommitData()
                    EndIf
                EndIf
                If !lRet
                    aErro := oModel:GetErrorMessage()
                    cErro +=  "Id do formulario de origem:" + ' [' + AllToChar( aErro[1]  ) + ']'+CRLF 
                    cErro +=  "Id do campo de origem:     " + ' [' + AllToChar( aErro[2]  ) + ']'+CRLF
                    cErro +=  "Id do formulario de erro:  " + ' [' + AllToChar( aErro[3]  ) + ']'+CRLF
                    cErro +=  "Id do campo de erro:       " + ' [' + AllToChar( aErro[4]  ) + ']'+CRLF
                    cErro +=  "Id do erro:                " + ' [' + AllToChar( aErro[5]  ) + ']'+CRLF
                    cErro +=  "Mensagem do erro:          " + ' [' + AllToChar( aErro[6]  ) + ']'+CRLF
                    cErro +=  "Mensagem da solucao:       " + ' [' + AllToChar( aErro[7]  ) + ']'+CRLF
                    cErro +=  "Valor atribuido:           " + ' [' + AllToChar( aErro[8]  ) + ']'+CRLF
                    cErro +=  "Valor anterior:            " + ' [' + AllToChar( aErro[9]  ) + ']'+CRLF
                    cErro += "Filial: " + aCampos[i][1] + " PEDIDO: " + aCampos[i][2] + " ITEM " + aCampos[i][3]  + CRLF
                Endif
                oModel:DeActivate()
            Else
                Conout( "nao encontrados as linhas do Pedido: " + "Filial: " + aCampos[i][1] + " Pedido: " + aCampos[i][2] + " Item " + aCampos[i][3] )
                lRet := .F.
            EndIf
        EndIf
    Next
Return lRet



/* 
=====================================================================================
Funcao...:              BuscaTab
Autor....:              CAOA - Sandro Ferreira
Data.....:              11/02/2022
Descricao / Objetivo:   Busca os precos da tabela de preco de Venda
===================================================================================== 
*/
Static Function BuscaTab( _cFilial, _cCodMar, _cModVei, _cSegMod, _cFabMod )
Local _nPrecoab  := 0
Local cQry       := ""
Local cTabela    := GetNextAlias()

    cQry := "   SELECT VVP_VALTAB VALTAB                      "
    cQry +=	"        FROM " + RetSQLName("VVP")      + " VVP "
    cQry +=	" 		    WHERE 	VVP.VVP_FILIAL 	  = '" + FWxFilial("VVP") + "'"
    cQry +=	" 			    AND VVP.VVP_CODMAR    = '" + _cCodMar + "'"
    cQry +=	" 			    AND VVP.VVP_MODVEI    = '" + _cModVei + "'"
    cQry +=	" 			    AND VVP.VVP_SEGMOD    = '" + _cSegMod + "'"
    cQry +=	"               AND VVP.VVP_FABMOD  = '"   + _cFabMod + "'"
    cQry +=	" 		        AND VVP.D_E_L_E_T_  = ' ' "
    cQry +=	"               AND VVP.VVP_DATPRC = (  SELECT MAX(VVPB.VVP_DATPRC)  "
    cQry +=	"                                        FROM " + RetSQLName("VVP")      + " VVPB "
    cQry +=	"                                         WHERE  VVPB.VVP_FILIAL = VVP.VVP_FILIAL "
    cQry +=	" 			                               AND VVPB.VVP_CODMAR   = VVP.VVP_CODMAR "
    cQry +=	" 			                               AND VVPB.VVP_MODVEI   = VVP.VVP_MODVEI "
    cQry +=	" 			                               AND VVPB.VVP_SEGMOD   = VVP.VVP_SEGMOD "
    cQry +=	"                                          AND VVPB.VVP_FABMOD   = VVP.VVP_FABMOD "
    cQry +=	"                                          AND VVPB.D_E_L_E_T_   = ' ' ) "
    cQry := ChangeQuery(cQry)
    DbUseArea(.T.,"TOPCONN",TCGENQRY(,,cQry),cTabela,.T.,.T.)

    If Select(cTabela) > 0
       _nPrecoab := (cTabela)->VALTAB
    	(cTabela)->(DbCloseArea())
    EndIf
Return _nPrecoab

/* 
=====================================================================================
Funcao...:              BuscaSt
Autor....:              CAOA - Sandro Ferreira
Data.....:              11/02/2022
Descricao / Objetivo:   Busca os precos da tabela de preco de Venda
===================================================================================== 
*/
Static Function BuscaSt( _cFilial, _cCodMar, _cModVei, _cSegMod, _cFabMod )
Local _nXBasst      := 0
Local cQry          := ""
Local cTabela       := GetNextAlias()

    cQry := "   SELECT VVP_BASEST BASEST                      "
    cQry +=	"        FROM " + RetSQLName("VVP")      + " VVP "
    cQry +=	" 		    WHERE 	VVP.VVP_FILIAL 	  = '" + FWxFilial("VVP") + "'"
    cQry +=	" 			    AND VVP.VVP_CODMAR    = '" + _cCodMar + "'"
    cQry +=	" 			    AND VVP.VVP_MODVEI    = '" + _cModVei + "'"
    cQry +=	" 			    AND VVP.VVP_SEGMOD    = '" + _cSegMod + "'"
    cQry +=	"               AND VVP.VVP_FABMOD  = '"   + _cFabMod + "'"
    cQry +=	" 		        AND VVP.D_E_L_E_T_  = ' ' "
    cQry +=	"               AND VVP.VVP_DATPRC = (  SELECT MAX(VVPB.VVP_DATPRC)  "
    cQry +=	"                                        FROM " + RetSQLName("VVP")      + " VVPB "
    cQry +=	"                                         WHERE  VVPB.VVP_FILIAL = VVP.VVP_FILIAL "
    cQry +=	" 			                               AND VVPB.VVP_CODMAR   = VVP.VVP_CODMAR "
    cQry +=	" 			                               AND VVPB.VVP_MODVEI   = VVP.VVP_MODVEI "
    cQry +=	" 			                               AND VVPB.VVP_SEGMOD   = VVP.VVP_SEGMOD "
    cQry +=	"                                          AND VVPB.VVP_FABMOD   = VVP.VVP_FABMOD "
    cQry +=	"                                          AND VVPB.D_E_L_E_T_   = ' ' ) "
    cQry := ChangeQuery(cQry)

    DbUseArea(.T.,"TOPCONN",TCGENQRY(,,cQry),cTabela,.T.,.T.)

    If Select(cTabela) > 0
        _nXBasst := (cTabela)->BASEST
	    (cTabela)->(DbCloseArea())
    EndIf
Return _nXBasst

/*
=======================================================================================
Programa.:             Criaperg 
Autor....:              
Data.....:              
Descricao / Objetivo:   Cria grupo de perguntas, caso nao exista.
=======================================================================================
*/
Static Function Criaperg()
Local aAreaAnt 	:= GetArea()
Local aAreaSX1 	:= SX1->(GetArea())
Local nY 		:= 0
Local nJ 		:= 0
Local aReg 		:= {}
	
	aAdd(aReg,{cPerg,"01","Da Data de Digitacao      ","mv_ch1","D", 30,0,0,"G","","mv_par01","","","","","","","","","","","","","","","SW9_1"})
	aAdd(aReg,{cPerg,"02","Ate Data de Digitacao     ","mv_ch2","D", 30,0,0,"G","(mv_par02>=mv_par01)","mv_par02","","","","","","","","","","","","","","","SW9_1"})

	aAdd(aReg,{"X1_GRUPO","X1_ORDEM","X1_PERGUNT","X1_VARIAVL","X1_TIPO","X1_TAMANHO","X1_DECIMAL","X1_PRESEL","X1_GSC","X1_VALID","X1_VAR01","X1_DEF01","X1_CNT01","X1_VAR02","X1_DEF02","X1_CNT02","X1_VAR03","X1_DEF03","X1_CNT03","X1_VAR04","X1_DEF04","X1_CNT04","X1_VAR05","X1_DEF05","X1_CNT05","X1_F3","X1_PYME","X1_GRPSXG","X1_HELP","X1_PICTURE"})
	
	DbSelectArea("SX1")
	DbSetOrder(1)
	For ny := 1 To Len(aReg) - 1
		If SX1->(!MsSeek( PadR( aReg[ny,1], 10) + aReg[ny,2]))
			RecLock("SX1", .T.)
			For nJ := 1 To Len(aReg[ny])
				SX1->(FieldPut( FieldPos( aReg[Len( aReg)][nJ] ), aReg[ny,nJ] ))
			Next nJ
			SX1->(MsUnlock())
		EndIf
	Next ny	
	
	RestArea(aAreaSX1)
	RestArea(aAreaAnt)
Return Nil


/*
=======================================================================================
Programa.:            VlrPret  
Autor....:              
Data.....:              
Descricao / Objetivo: Calcula o Valor Pretendido
=======================================================================================
*/
Static Function VlrPret(cCodMar, cModVei, cSegMod, nValTab, nValPre, nValMov, cCabAlias, lCalMov, _cCampo, _cOper, _cPedido)
Local cForm121 As Character

Default lCalMNov    := .F.
Default _cCampo     := ""

    cForm121 := GetNewPar("MV_MIL0121","") //U_CMVVEI01()
    // Se o usuario zerar o valore pretendido, volta o valor de tabela...
    If nValPre == 0
    	nValMovimento := iif( lCalMov,nValMov,nValTab)
    Else
    	If Empty(cForm121)
    		nValMovimento   := iif( lCalMov,nValMov,nValPre)//nValPre
    	Else
    		nValMovimento   := iif( lCalMov,nValMov,nValPre)//nValPre
    		nValorPre       := iif( lCalMov,nValMov,nValPre)//nValPre // Valor utilizada na formula...
    		nValorMov       := CalcRev(nValorPre, cCabAlias, _cCampo, _cPedido)
    		If nValorMov <> nValPre
    			nValMovimento := nValorMov
                nValMov       := nValorMov  
    		EndIf
    	EndIf
    EndIf
//Return(nValMovimento)
Return(.T.)

/*
=======================================================================================
Programa.:            CalcRev  
Autor....:              
Data.....:              
Descricao / Objetivo: Calculo Reverso  
=======================================================================================
*/
Static Function CalcRev(nValorPre, cCabAlias, _cCampo, _cPedido)
Local nVlrRet	:= nValorPre      //Valor Total vindo da tabela de preco
Local nAlqIPI	:= 0
Local nAlqIcmSt	:= 0
Local nAlqOpIcm	:= 0
Local nBaseSt	:= 0 
Local nAlqBIcms	:= 0
Local cTes		:= ""    
Local nVlIcmDev	:= 0
Local nAliqStPi	:= 0
Local nAliqStCo	:= 0
Local nRedBPist	:= 0
Local nRedBCoSt	:= 0
Local nAux1		:= 0
Local nAux2		:= 0
Local nAux3		:= 0
Local lSuframa	:= .F.
Local nPercZFre	:= 0.01 // Tratar ParÃ¢metro
Local nVlrDesFr	:= 0
Local nVlrUnit	:= 0
Local aArea		:= {SA1->(GetArea()),GetArea()}	
Local aAreaSF4	:= {}
Local nPerComs	:= 0
Local nValComs	:= 0
Local cTESTSD	:= SuperGetMV("CMV_TESTSD",.F.,"")
Local aExcecao	:= {}
Local cGrupo1	:= GetMv("MV_XVEI011",,"000003"	) // grupo que nao pode ter a variavel nAux3 calculada no calculo reverso. OBS: se precisar incluir mais grupos, criar outros parametros, nao inserir o grupo neste mesmo parametro, para evitar cruzamento de logicas entre grupos X marcas, deixando o cruzamento exponencial e errado
Local cMarca1	:= GetMv("MV_XVEI012",,"HYU"	) // marca que nao pode ter a variavel nAux3 calculada no calculo reverso. OBS: se precisar incluir mais marcas, criar outros parametros, nao inserir a marca neste mesmo parametro, para evitar cruzamento de logicas entre grupos X marcas, deixando o cruzamento exponencial e errado
Local cGrupo2	:= GetMv("MV_XVEI014",,"000003"	) // venda de caminhao HD80, base icms st deve estar zerada
Local cMarca2	:= GetMv("MV_XVEI015",,"HYU"	) // venda de caminhao HD80, base icms st deve estar zerada
Local lPassa	:= .T.
//Local oModel	:= FWModelActive()
Local nY		:= 1

//Variaveis para calculo do Zona Franca
Local nVlrNormal	:= 0	//preco de venda normal
Local nBSICMSST		:= 0	//Base do ICMS ST - conferir com a tabela
Local nAlqIcms		:= 0	//Aliquota de ICMS OP
Local nAlqIcmsST	:= 0	//Aliquota de ICMS ST
Local nVlrIcms		:= 0	//Valor ICMS
Local nAlqPCC		:= 0	//Aliquota de Pis+Cofins ST
Local nRedPCC		:= 0	//ReducaoPis / Cofins
Local nRedIcms		:= 0	//Reducaobase ICMS
Local nAlqIpiZF		:= 0	//Aliquota de IPI Zona Franca
Local nVlrDescFr	:= 0	//Desconto frete 1% ZF 	
Local nVlrFator1	:= 0	//Calculo do Fator 1
Local nVlrFator2	:= 0	//Calculo do Fator 2
Local nvlrFator3	:= 0	//Calculo do Fator 3 
Local nDIcmsZF		:= 0	//Desconto do ICMS Normal Zona Franca
Local nDIpiZF		:= 0 	//Desconto do IPI Zona Franca
Local nDPccZF		:= 0	//Desconto do PIS / COFINS Zona Franca
Local nVlrAbtTrb	:= 0	//Abatimentos tributos ZF
Local nVlrPCCST		:= 0	//PIS/COFINS ST
Local nPrecoZF		:= 0	//preco de venda Zona Franca
Local _nValorVda    := 0    //Valor de venda

Default _cPedido    := (cCabAlias)->C6_NUM
    //caso necessite reposicionar SC5
    If SC5->C5_NUM <> _cPedido //(cCabAlias)->C6_NUM
        SC5->(DbSetOrder(1))
        If !SC5->(MsSeek(FWxFilial("SC5")+_cPedido ))
            FWAlertError("Existe um problema, verificar com ADM Sistemas","ZFT19OTV")
            Break
        Endif 
    Endif 

    // venda para consumidor final dentro do mesmo estado, nao tem ST
    If SC5->C5_XTIPVEN $ "04"
    	SA1->(dbSetOrder(1))
    	If SA1->(MsSeek(FWxFilial("SA1")+SC5->C5_CLIENTE+SC5->C5_LOJACLI))
    		If Alltrim(GetMv("MV_ESTADO"))  == Alltrim(SA1->A1_EST) .And. Alltrim(GetMv("MV_ESTADO"))  == "GO" ;
              .And. SA1->A1_TIPO            == "F"                  .And. Alltrim(SA1->A1_GRPTRIB)     == "VDD"
    			lPassa := .F.
    		Endif
    	Endif		
    Endif

    // Tratativa Venda Direta
    If SC5->C5_XTIPVEN  $ "02/03/04/06"
    	If !(Alltrim((cCabAlias)->C6_XCODMAR) $ Alltrim(cMarca2) .And. Alltrim((cCabAlias)->C6_XGRPMOD) $ Alltrim(cGrupo2))
    		If lPassa
    			RecLock(cCabAlias,.f.) //FWFldPut("VRK_XBASST", FWFldGet("VRK_VALPRE"))
                (cCabAlias)->C6_XBASST := (cCabAlias)->C6_XVLRVDA
                (cCabAlias)->(MsUnlock())
    			//ConOut("            Recalculando item fiscal - " + cValToChar(FWFldGet("ITEMFISCAL") ) )
    			//("",n)//FWFldGet("ITEMFISCAL"))
    		Endif	
    	Endif	
    EndIf

    //Venda PCD/Taxi nao tem reverso.
    If SC5->C5_XTIPVEN  $ "02/03/05"
    	aEval(aArea,{|x| RestArea(x)})
    	Return nVlrRet
    Endif

    SA1->(DbSetOrder(1)) ; SA1->(MsSeek(FWxFilial("SA1")+SC5->C5_CLIENTE+SC5->C5_LOJACLI))
    SB1->(DbSetOrder(1)) ; SB1->(MsSeek(FWxFilial("SB1")+(cCabAlias)->C6_PRODUTO                        ))
    SF4->(DbSetOrder(1)) ; SF4->(MsSeek(FWxFilial("SF4")+(cCabAlias)->C6_TES                            ))

    MaFisIni(SC5->C5_CLIENTE, SC5->C5_LOJACLI, 'C', 'N', SA1->A1_TIPO,  MaFisRelImp("MATA460", {"SF2","SD2"}))//MaFisRelImp("VA060", {"VRJ","VRK"}) )
    MaFisClear()

    MaFisIniLoad(nY								,;
    			{ SB1->B1_COD					,; // IT_PRODUTO
     	 		(cCabAlias)->C6_TES				,; // IT_TES
    	 		Space(TamSX3("D1_CODISS")[1])	,; // IT_VALISS - Valor do ISS do item sem aplicar o arredondamento
    	 		1								,; // IT_QUANT - Quantidade do Item
    	 		""								,; // IT_NFORI - Numero da NF Original
    	 		""								,; // IT_SERORI - Serie da NF Original
    	 		SB1->(RecNo()) 					,; // IT_RECNOSB1
    	 		SF4->(RecNo()) 					,; // IT_RECNOSF4
    	 		0 })        					   //IT_RECORI
    MaFisTes((cCabAlias)->C6_TES,SF4->(RecNo()),nY)

    //Venda Direta convÃªnio 51/00
    If SC5->C5_XTIPVEN  $ "04"
	    Default cCoadMr := (cCabAlias)->C6_XCODMAR
	    Default cModVei := (cCabAlias)->C6_XMODVEI
	    Default cSegMod := (cCabAlias)->C6_XSEGMOD
	    Default nValTab := (cCabAlias)->C6_XPRCTAB
	    Default nValPre := (cCabAlias)->C6_XVLRPRD
        Default nValMov := (cCabAlias)->C6_XVLRMVT

	    MaFisLoad("IT_PRODUTO"  , SB1->B1_COD        , nY)
        MaFisLoad("IT_QUANT"    , 1                  , nY)
	    MaFisLoad("IT_TES"      , (cCabAlias)->C6_TES, nY)
        MaFisLoad("IT_PRCUNI"   , nValorPre          , nY)
	    MaFisLoad("IT_VALMERC"  , nValorPre          , nY)
        MaFisEndLoad(nY,1)
	    MaFisRecal("",nY)
    
        aExcecao := MaExcecao(nY)
        u_RelImp()
    
        nAlqIPI   := MaFisRet(nY,"IT_ALIQIPI")/100  			//Aliquota de IPI ja em Percentual  
	    nAlqOpIcm := MaFisRet(nY,"IT_ALIQICM")/100  			//Aliquota de ICMS OP em Percentual
	    nPerComs  := FatComis(MaFisRet(nY,"IT_PRODUTO"))/100	//Percentual de comissao conforme modelo do veÃ­culo

	    If !(MaFisRet(nY,"IT_TES") $ cTESTSD)	//-- TES de faturamento p/ veÃ­culo test drive (nao tem comissao)
	    	nValComs := ROUND(nVlrRet * nPerComs,2)
	    EndIf
    
	    nVlrUnit  := ROUND((nVlrRet - nValComs)/(1+nAlqIPI),2) 
	    nVlrUnit  +=  nValComs
	    nVlrRet   := nVlrUnit 
    
	    MaFisRecal("",nY)  //Recalcula tudo com a tela atualizada
	    aEval(aArea,{|x| RestArea(x)})
	    Return nVlrRet
    EndIf

    lSuframa := MaFisRet(N,"NF_SUFRAMA")

    If !lSuframa 
    	/******************************************************************
    	**Venda Atacado nao Suframa Planilha de Referencia para       *****
    	**chegar no calculo Unitario- Calculadora Concessionaria.xls *****
    	*******************************************************************/
    	SB1->(DbSetOrder(1)) 
        SB1->(MsSeek(FWxFilial("SB1")+(cCabAlias)->C6_PRODUTO  ))
        SF4->(DbSetOrder(1))
        SF4->(MsSeek(FWxFilial("SF4")+(cCabAlias)->C6_TES      ))
    
        MaFisClear()
    	MaFisIniLoad(nY								,;
    				{ SB1->B1_COD					,; // IT_PRODUTO
    		 		(cCabAlias)->C6_TES 			,; // IT_TES
    		 		Space(TamSX3("D1_CODISS")[1])	,; // IT_VALISS - Valor do ISS do item sem aplicar o arredondamento
    		 		1								,; // IT_QUANT - Quantidade do Item
    		 		""								,; // IT_NFORI - Numero da NF Original
    		 		""								,; // IT_SERORI - Serie da NF Original
    		 		SB1->(RecNo()) 					,; // IT_RECNOSB1
    		 		SF4->(RecNo()) 					,; // IT_RECNOSF4
    		 		0 })        					   //IT_RECORI

    	MaFisTes((cCabAlias)->C6_TES ,SF4->(RecNo()),nY)
    
        MaFisLoad("IT_PRODUTO"  , SB1->B1_COD         , nY) 
        MaFisLoad("IT_QUANT"    , 1                   , nY)
    	MaFisLoad("IT_TES"      , (cCabAlias)->C6_TES , nY) 
        MaFisLoad("IT_PRCUNI"   , nValorPre           , nY)
    	MaFisLoad("IT_VALMERC"  , nValorPre           , nY)

        MaFisEndLoad(nY,1)
    	MaFisRecal("",nY)
    
        aExcecao := MaExcecao(nY)
        u_RelImp()	
    
        nAlqIPI  := MaFisRet(nY,"IT_ALIQIPI")/100  		//Aliquota de IPI ja em Percentual  
    	nAlqIcmSt:= MaFisRet(nY,"IT_ALIQSOL")/100  		//Aliquota de ICMS ST ja em Percentual
    	nAlqOpIcm:= MaFisRet(nY,"IT_ALIQICM")/100  		//Aliquota de ICMS OP em Percentual 
        nBaseSt  := MaFisRet(nY,"IT_BASESOL")      		// Base de ST Fixa, que esta no produto. (Usado o Conceito de ICMS Pauta)
        //nBaseSt  := (cCabAlias)->C6_XBASST      		// Base de ST Fixa, que esta no produto. (Usado o Conceito de ICMS Pauta)
    	cTes     := MaFisRet(nY,"IT_TES"    )          		// Tes para buscar a Reducaode Base de ICMS Pois nao encontrei na MaFisRet
    	nAliqStPi:= MaFisRet(nY,"IT_ALIQPS3")/100  		// Aliquota de Pis    ST em Percentual
    	nAliqStCo:= MaFisRet(nY,"IT_ALIQCF3")/100  		// Aliquota de Cofins ST em Percentual
        nAlqBIcms:= MaFisRet(nY,"IT_PREDIC" )      		// Reducaode Base de ICMS

    	nVlIcmDev := nBaseSt*nAlqIcmSt					// Valor do ICMS devido (Necessario para o calculo Reverso)
    	nVlrDesFr := 0									// Valor de Desconto de Frete, somente ZF e fixo de 1% sobre preco total de Venda
    	nAux1     := nVlrRet-nVlrDesfr - nVlIcmDev		// Variavel Auxiliar para calculo do Valor Unitario            
    	nAux2     := 1+nAlqIPI							// Variavel Auxiliar para calculo do Valor Unitario
    	nAux3     := ((nAlqBIcms/100)*nAlqOpIcm)		// Variavel Auxiliar para calculo do Valor Unitario
    
    	// grupo e marca de produtos que nao devem ter esta variavel incrementada ao calculo
    	If FatNAux3(MaFisRet(nY,"IT_PRODUTO"),cGrupo1,cMarca1)
    		nAux3 := 0
    	Endif	
    
    	nVlrUnit    := nAux1/(nAux2-nAux3)
    	nVlrRet     := nVlrUnit
        _nValorVda  := nValorPre
        /*
        (cCabAlias)->(RecLock(cCabAlias),.F.)
            (cCabAlias)->C6_XVLRVDA := (cCabAlias)->C6_XVLRPRD//nValorPre
            (cCabAlias)->C6_PRCVEN  := Round(nVlrRet,2) 
            //GAP228 Integração Autoware DAC-01/04/2025 
            //(cCabAlias)->C6_XVLRPRD := iif(Readvar()$ "C6_TES|C6_OPER",(cCabAlias)->C6_XVLRPRD , Round(nVlrRet,2))//Round(nVlrRet,2)
            (cCabAlias)->C6_XVLRPRD := If(_cCampo $ "C6_TES|C6_OPER",(cCabAlias)->C6_XVLRPRD , Round(nVlrRet,2)) //Round(nVlrRet,2)
            (cCabAlias)->C6_XVLRMVT := Round(nVlrRet,2)
            (cCabAlias)->C6_VALOR   := Round(nVlrRet,2)
            //(cCabAlias)->B6_XBASST 
        (cCabAlias)->(MsUnLock())
        */
    Else
    	/******************************************************************
    	** Programa de Calculo Reverso Baseado na Planilha de Calculo    *
    	** precos de Venda CAOA x Revenda  - Zona Franca  de Manaus      *
    	******************************************************************/
    	cTes := MaFisRet(nY,"IT_TES") 
    	SF4->(DbSetOrder(1))
        SF4->(MsSeek(FWxFilial("SF4")+cTes))

    	MaFisClear()
    	SB1->(DbSetOrder(1)) 
        SB1->(MsSeek(FWxFilial("SB1")+(cCabAlias)->C6_PRODUTO  ))
        SF4->(DbSetOrder(1))
        SF4->(MsSeek(FWxFilial("SF4")+(cCabAlias)->C6_TES      ))

    	MaFisIniLoad(nY								,;
    				{ SB1->B1_COD					,; // IT_PRODUTO
    		 		cTes							,; // IT_TES
    		 		Space(TamSX3("D1_CODISS")[1])	,; // IT_VALISS - Valor do ISS do item sem aplicar o arredondamento
    		 		1								,; // IT_QUANT - Quantidade do Item
    		 		""								,; // IT_NFORI - Numero da NF Original
    		 		""								,; // IT_SERORI - Serie da NF Original
    		 		SB1->(RecNo()) 					,; // IT_RECNOSB1
    		 		SF4->(RecNo()) 					,; // IT_RECNOSF4
    		 		0 })        					   //IT_RECORI

    	MaFisTes(cTes,SF4->(RecNo()),nY)
    
        MaFisLoad("IT_PRODUTO"  , SB1->B1_COD , nY)
        MaFisLoad("IT_QUANT"    , 1           , nY)
    	MaFisLoad("IT_TES"      , cTes	      , nY)
        MaFisLoad("IT_PRCUNI"   , nValorPre   , nY)
    	MaFisLoad("IT_VALMERC"  , nValorPre   , nY) 
    
        MaFisEndLoad(nY,1) 

        MaFisRecal("",nY)
    
        aExcecao := MaExcecao(nY)
    	u_RelImp()	
    
        aAreaSF4 := GetArea()
    	SF4->(DbSetOrder(1))
    
        If SF4->(MsSeek( FWxFilial("SF4")+cTes))		
    		nRedBPist := SF4->F4_BASEPIS						// Reducaoda Base de Pis
    		nRedBCoSt := SF4->F4_BASECOF						// Reducaoda Base de Cofins 
    		// verifica se tem excecao fiscal e pega de lah quando tiver
    		If Len(MaFisRet(nY,"IT_EXCECAO")) > 0
    			aExcecao := MaFisRet(nY,"IT_EXCECAO")
    			If !Empty(aExcecao[18])
    				nRedBPist := aExcecao[18]					// Reducaoda Base de Pis
    			Endif	
    			If !Empty(aExcecao[19])
    				nRedBCoSt := aExcecao[19]					// Reducaoda Base de Cofins 
    			Endif	
    		Endif	
    	Endif
    
        RestArea(aAreaSF4)

    	VVPLastSeq((cCabAlias)->C6_XCODMAR,(cCabAlias)->C6_XMODVEI,(cCabAlias)->C6_XSEGMOD,(cCabAlias)->C6_XFABMOD)
    	nVlrNormal	:= VVP->VVP_VALTAB
    	nBSICMSST   := VVP->VVP_BASEST
        _nValorVda  := VVP->VVP_CUSTAB  //MaFisRet(nY,"IT_TOTAL"  )

    	nAlqIcms	:= MaFisRet(N,"IT_ALIQICM")											//Aliquota de ICMS OP
    	nAlqIcmsST	:= MaFisRet(N,"IT_ALIQSOL")											//Aliquota de ICMS ST
    	nVlrIcms	:= (VVP->VVP_BASEST * (nAlqIcmsST/100))								//Valor ICMS
    
        If MaFisRet(nY,"IT_ALIQPS3") <> 0 .And. MaFisRet(nY,"IT_ALIQCF3") <> 0
    		nAlqPCC	:= (MaFisRet(nY,"IT_ALIQPS3") + MaFisRet(nY,"IT_ALIQCF3"))			//Aliquota de Pis+Cofins ST
    	Else
    		nAlqPCC	:= (aExcecao[12]+aExcecao[13])										//Aliquota de Pis+Cofins ST
    	EndIf
    
        nRedPCC		:= 0																//ReducaoPis / Cofins
    	nRedIcms	:= MaFisRet(nY,"IT_PREDIC")											//Reducaobase ICMS
    	nAlqIpi		:= MaFisRet(nY,"IT_ALIQIPI")											//Aliquota de IPI

    	nAlqIpiZF	:= 0																//Aliquota de IPI Zona Franca
    	nVlrDescFr	:= Round((nVlrNormal * nPercZFre),0)								//Desconto frete 1% ZF 
    
    	nVlrFator1	:= ((1+(nAlqIpi /100))/100)											//Calculo do Fator 1
    	nVlrFator2	:= (   (nRedIcms/100 )/100) /*((1-(nRedIcms/100))/100)*/			//Calculo do Fator 2
    	nvlrFator3  := (nVlrFator1 -nVlrFator2 * ((nAlqIcms /100)))/100					//Calculo do Fator 3 

    	nVlrUnit	:= ((((nVlrNormal - nVlrDescFr)-nVlrIcms) / nVlrFator3)/10000)		//Valor Unitarionormal
    	nDIcmsZF	:= 0																//Desconto do ICMS Normal Zona Franca
    	nDIpiZF		:= (nVlrUnit * nAlqIpiZF)											//Desconto do IPI Zona Franca

    	nVlrFator1	:= (nVlrUnit * (1 - (nRedPCC/100)))									//Calculo do Fator 1
    	nVlrFator2  := (nVlrUnit * (nRedIcms/100)) * (nAlqIcms/100)						//Calculo do Fator 2
    	nVlrFator3  := (nVlrFator1 - nVlrFator2) 										//Calculo do Fator 3
    	nDPccZF		:= (nVlrFator3 * (nAlqPCC /100))									//Desconto do PIS / COFINS Zona Franca
    	nVlrAbtTrb	:= (nDIcmsZF + nDIpiZF + nDPccZF)									//Abatimentos tributos ZF

    	nVlrPCCST	:= 0																//PIS/COFINS ST
    	nPrecoZF	:= (nVlrNormal - nVlrDescFr - nVlrAbtTrb + nVlrPCCST)				//preco de venda Zona Franca
    	nVlrRet		:= Round((nPrecoZF- (nBSICMSST*(nAlqIcmsST/100))) / ;
    	                     (((100+nAlqIpi)-((nRedIcms/100)*nAlqIcms))/100),2)			//Valor Unitariofinal Zona Franca

    Endif
    //Finaliza
	MaFisEnd()

    (cCabAlias)->(RecLock(cCabAlias),.F.)
        //(cCabAlias)->C6_XVLRPRD := Round(nVlrRet,2)
        (cCabAlias)->C6_XVLRMVT := Round(nVlrRet,2)
        (cCabAlias)->C6_PRCVEN  := Round(nVlrRet,2) 
        (cCabAlias)->C6_VALOR   := Round(nVlrRet,2) 
    	(cCabAlias)->C6_XVLRVDA := Round(_nValorVda,2)
    (cCabAlias)->(MsUnLock())

    aEval(aArea,{|x| RestArea(x)})



Return Round(nVlrRet,2)


/* 
=======================================================================================
Programa.:              FatComis
Autor....:              
Descricao / Objetivo: Calcula a Comissao para o Calculo Reverso  
=======================================================================================
*/
Static Function FatComis(cProd)
Local aArea := {VV2->(GetArea()),GetArea()}	
Local nRet  := 0

    VV2->(dbSetOrder(7))
    If !VV2->(MsSeek(FWxFilial("VV2")+cProd))
        Return nRet
    Endif
    //GAP228 -Integração Faturamento Autoware DAC 10/04/2025
    //Estava apresentando errolog ariable is not an object  on FWFLDGET(PROTHEUSFUNCTIONMVC.PRX) 20/02/2025 09:43:59 line : 4606
    /*nRet := VV2->&('VV2_XCOM'+StrZero(Val(FWFldGet("VRJ_TIPVEN")),1))
    If nRet <= 0
    	nRet := VV2->VV2_XCOMIS
    EndIf
    */
    _nPos := FieldPos('VRJ_TIPVEN')
    If _nPos > 0 
        _cVar := "V2_XCOM"+StrZero(Val(FieldPos(_nPos)),1)
        _nPos := FieldPos(_cVar)
        If _nPos > 0 
            nRet := FieldGet(_nPos)
        Endif 
    Endif 
    //Caso não conseguiu localizar campo verifica no SC5    
    If  nRet <= 0
        _nPos := FieldPos('C5_XTIPVEN')
        If _nPos > 0 
            _cVar := "V2_XCOM"+SC5->(StrZero(Val(FieldPos(_nPos)),1))
            _nPos := FieldPos(_cVar)
            If _nPos > 0 
                nRet := FieldGet(_nPos)
            Endif 
         Endif 
    Endif 
   	If nRet <= 0
    	nRet := VV2->VV2_XCOMIS
    EndIf
    aEval(aArea,{|x| RestArea(x)})
Return nRet


/*
=======================================================================================
Programa.:            FatNAux3  
Autor....:              
Data.....:              
Descricao / Objetivo: Funcao Auxiliar para Calculo de Impostos conforme a Marca   
=======================================================================================
*/
Static Function FatNAux3(cProd,cGrupo1,cMarca1)
Local aArea := {VV2->(GetArea()),GetArea()}	
Local lRet := .F.

    VV2->(dbSetOrder(7))
    If VV2->(MsSeek(FWxFilial("VV2")+cProd))
    	If Alltrim(VV2->VV2_GRUMOD) $ Alltrim(cGrupo1) .and. Alltrim(VV2->VV2_CODMAR) $ Alltrim(cMarca1)
    		lRet := .T.
    	Endif	
    Endif
    aEval(aArea,{|x| RestArea(x)})
Return(lRet)



/*
=======================================================================================
Programa.:            Vei01IcmZF  
Autor....:              
Data.....:              
Descricao / Objetivo: Nao utilizada  
=======================================================================================
*/
Static Function Vei01IcmZF(cProd,cGrupo,cMarca)
Local aArea := {VV2->(GetArea()),GetArea()}	
Local lRet := .F.

    VV2->(dbSetOrder(7))
    If VV2->(MsSeek(FWxFilial("VV2")+cProd))
    	If Alltrim(VV2->VV2_GRUMOD) $ Alltrim(cGrupo) .and. Alltrim(VV2->VV2_CODMAR) == Alltrim(cMarca)
    		lRet := .T.
    	Endif	
    Endif
    aEval(aArea,{|x| RestArea(x)})
Return(lRet)

/*
=======================================================================================
Programa.:             VVPLastSeq 
Autor....:              
Data.....:              
Descricao / Objetivo: Pega a BaseST  
=======================================================================================
*/
static function VVPLastSeq( cCodMar, cModVei, cSegMod, cFabMod )
//Local cQuery    := ""                   as char
//Local cSeq      := ""                   as char
Local cQuery    := GetNextAlias()       as character
    //GAP228 -Integração Faturamento Autoware DAC 11/04/2025
    //Não estava posicionando no registro para pegar os valores da tabela quando do retorno  
    //Guarda a workarea corrente
    //cAlias := Alias()
    //Gera um alias aleatorio somente para abrir a query
    //cQuery := GetNextAlias()
    //Cria a query
    //        SELECT VVP_BASEST,VVP_DATPRC
    BeginSql Alias cQuery
        SELECT VVP.R_E_C_N_O_ NREGVVP 
        FROM %Table:VVP% VVP
        WHERE VVP.%NotDel%
            AND VVP_FILIAL      =   %Exp:FWxFilial("VVP")%
    	    AND VVP.VVP_CODMAR  =   %Exp:cCodMar%
    	    AND VVP.VVP_MODVEI  =   %Exp:cModVei%
    	    AND VVP.VVP_SEGMOD  =   %Exp:cSegMod%
    	    AND VVP_DATPRC      =   (   SELECT MAX(VVP_DATPRC) VVP_DATPRC
    		                            FROM %Table:VVP% VVP1
    		                            WHERE   VVP1.%NotDel%
    		                                AND VVP1.VVP_FILIAL = VVP.VVP_FILIAL
    		                                AND VVP1.VVP_CODMAR = VVP.VVP_CODMAR
    		                                AND VVP1.VVP_MODVEI = VVP.VVP_MODVEI
    		                                AND VVP1.VVP_SEGMOD = VVP.VVP_SEGMOD
    		                                AND VVP1.VVP_FABMOD = %exp:cFabMod%
        	                            )
    EndSql
    //    GROUP BY VVP_BASEST,VVP_DATPRC
    //	ORDER BY VVP_BASEST,VVP_DATPRC

    //Se existir registro, retorna o mesmo
    If (cQuery)->(!Eof())
        VVP->(DbGoto((cQuery)->NREGVVP)) 
        //cSeq := (cQuery)->VVP_BASEST
    Else 
        VVP->(DbGoBottom())
        VVP->(DbSkip())  //fim do arquivo para não utilizar dados não encontrou
    Endif
    //dbSelectArea("VVP")
    //VVP->(dbSetOrder(1))
    //VVP->(MsSeek(FWxFilial("VVP")+VV2->VV2_CODMAR+VV2->VV2_MODVEI+VV2->VV2_SEGMOD+(cQuery)->VVP_DATPRC))
    //Fecha a query, boa pratica, tudo que vocÃª abriu, vocÃª fecha... E tambem existem limites de workareas abertas no Protheus
    //(cQuery)->(DBCloseArea())
    //Retorna a workarea corrente, protegido, pois um dbselectarea com valor vazio gera excecao
    //if !Empty(cAlias)
    //    DBSelectArea(cAlias)
    //endif
If Select(cQuery) <> 0
	(cQuery)->(DbCloseArea())
	Ferase(cQuery+GetDBExtension())
Endif
Return Nil


/*
=======================================================================================
Programa.:             fPedZero 
Autor....:             Reinaldo Rabelo 
Data.....:              
Descricao / Objetivo:  Verifico se tem itens pendentes no pedido 
16/05/2025 -  GAP228 -  Integração Faturamento Autoware 	- DAC Denilso
                        Ajuste para verificar IDItem
=======================================================================================
*/
User Function fPedZero( _cPed, _xIdItem, _cCodCli, _cLoja)
Local _cAliasPesq	:= GetNextAlias()						As Character
//Local cQuery        := ""                                   As Character
Local _cWhereVRK    := ""                                   As Character
Local _cWhereVRJ    := ""                                   As Character

Local _nTotalFat    := 0                                    As numeric

Local _lRet         := .T.                                  As Logical

Default _cPed       := ""
Default _xIdItem    := ""
Default _cCodCli    := ""
Default _cLoja      := ""
/*
    cQuery += "  Select    SUM(TOTAL) as TOTAL, "
    cQuery += "            SUM(TFAT)  as TFAT, "
    cQuery += "            SUM(TPED)  as TPED "
    cQuery += "  From ( "
    cQuery += "         SELECT 1 as TOTAL , "
    cQuery += "             CASE WHEN VRK.VRK_ITETRA <> ' ' THEN 1 ELSE 0 END as TFAT, "
    cQuery += "             CASE WHEN VRK.VRK_ITETRA =  ' ' THEN 1 ELSE 0 END as TPED "
    cQuery += "         FROM " + RetSqlName("VRK") + " VRK  "
//  GAP228 -  Integração Faturamento Autoware 
    //cQuery += "           WHERE  "
    //cQuery += "                 VRK.VRK_PEDIDO = (SELECT VRJ.VRJ_PEDIDO FROM " + RetSqlName("VRJ") + " VRJ WHERE  VRJ.VRJ_PEDCOM = '" + cPed + "') "
    //cQuery += "             AND VRK.VRK_PEDIDO = (SELECT VRJ.VRJ_PEDIDO FROM " + RetSqlName("VRJ") + " VRJ WHERE  VRJ.VRJ_PEDCOM = '" + cPed + "') "
    cQuery += "         WHERE VRK.D_E_L_E_T_ = ' '  "
    cQuery += "  	        AND VRK_FILIAL 		= '" + FWxFilial("VRK") + "'" 
    cQuery += "             AND VRK.VRK_PEDIDO = (  SELECT VRJ.VRJ_PEDIDO "
    cQuery += "                                     FROM " + RetSqlName("VRJ") + " VRJ "
    cQuery += "                                     WHERE   VRJ.D_E_L_E_T_  = ' '  " 
    cQuery += "  	                                    AND VRJ_FILIAL 		= '" + FWxFilial("VRJ") + "'" 
    cQuery += "                                         AND VRJ.VRJ_PEDCOM  = '" + cPed + "') "
    If !Empty(_xIdItem)
		If ValType(VRK->VRK_XID) == "N" 
			cQuery += "     AND VRK.VRK_XID  = " + _xIdItem
		Else 
			cQuery += "     AND VRK.VRK_XID  = '" + _xIdItem +"' "
		Endif
    Endif     
    cQuery += " ) "
    cQuery := ChangeQuery(cQuery)
    DbUseArea(.T.,"TOPCONN",TCGENQRY(,,cQuery),cTabela,.T.,.T.)
    If (cTabela)->(!EOF())
        lRet := (cTabela)->TFAT == 0
    endIf
    If Select(cTabela) > 0
        (cTabela)->(DbCloseArea())
    endif
*/
    //GAP228 -  Integração Faturamento Autoware 	- DAC Denilso
    _cWhereVRK := ""
    If !Empty(_xIdItem) 
		//isto porque anteriormente estava definido como numerico passando a caravter necessário avaliar pois esta sendo testado em varios ambientes
        If ValType(VRK->VRK_XID) == "C" 
		    _cWhereVRK += "     AND VRK.VRK_XID  = '" + _xIdItem +"' "
        Else 
            If ValType(_xIdItem) == "N"
                _xIdItem := AllTrim(Str(_xIdItem))
            Endif 
            _cWhereVRK += "     AND VRK.VRK_XID  = " + _xIdItem+" "
        Endif 
    Endif 
	_cWhereVRK := "%"+_cWhereVRK+"%"

    _cWhereVRJ := ""
    If !Empty(_cCodCli)
        _cWhereVRJ += "     AND VRJ.VRJ_CODLI  = '" + _cCodCli+"' "
    Endif 
    If !Empty(_cLoja)
        _cWhereVRJ += "     AND VRJ.VRJ_LOJA  = '" + _cLoja+"' "
    Endif 
	_cWhereVRJ := "%"+_cWhereVRJ+"%"


	BeginSql Alias _cAliasPesq //Define o nome do alias temporario 
        %NoParser%
        WITH PEDIDOS AS  (  SELECT COALESCE(COUNT(VRK.VRK_PEDIDO),0) AS NTOTAL
		                    FROM %Table:VRJ% VRJ
				            JOIN VRK010 VRK
					            ON 	VRK.%notDel%	 
			                    AND VRK.VRK_FILIAL = %xFilial:VRK%
                                AND VRK.VRK_PEDIDO = VRJ.VRJ_PEDIDO
                                %Exp:_cWhereVRK%
		                    WHERE   VRJ.%notDel%	 
			                    AND VRJ.VRJ_FILIAL = %xFilial:VRJ%
			                    AND VRJ.VRJ_PEDCOM = %Exp:_cPed% 
                                AND VRK_ITEPED     <> ' '
                                %Exp:_cWhereVRK%
		                )
        , FATURA    AS  (   SELECT COALESCE(COUNT(VRK.VRK_PEDIDO),0) AS NTOTALFAT
		                    FROM %Table:VRJ% VRJ
				            JOIN VRK010 VRK
					            ON 	VRK.%notDel%	 
			                    AND VRK.VRK_FILIAL = %xFilial:VRK%
                                AND VRK.VRK_PEDIDO = VRJ.VRJ_PEDIDO
                                %Exp:_cWhereVRK%
					            AND VRK.VRK_ITETRA <> ' '
		                    WHERE   VRJ.%notDel%	 
			                    AND VRJ.VRJ_FILIAL = %xFilial:VRJ%
			                    AND VRJ.VRJ_PEDCOM = %Exp:_cPed% 
                                AND VRJ.VRJ_CODCLI <> ' '
                                %Exp:_cWhereVRJ%
		                )
        SELECT  PEDIDOS.NTOTAL
                , FATURA.NTOTALFAT
        FROM    PEDIDOS
                , FATURA   
	EndSql
    If  (_cAliasPesq)->(!Eof())
        _nTotalFat := (_cAliasPesq)->NTOTALFAT
    Endif     
    
    _lRet := _nTotalFat == 0

If Select(_cAliasPesq) <> 0
	(_cAliasPesq)->(DbCloseArea())
	Ferase(_cAliasPesq+GetDBExtension())
Endif
Return _lRet

/*
=======================================================================================
Programa.:             Estor 
Autor....:             Reinaldo Rabelo 
Data.....:              
Descricao / Objetivo:  Realiza o estorno do chassi apos a exclusao da NF 
=======================================================================================
*/

Static Function Estor( oSay, _cWhere, _lCancelaNota )
Local cQuery            :=  ""                                          As Character
Local cTabela           := GetNextAlias()                               As Character
/*
Local _cStCancela 	    := SuperGetMV("CMV_TESTSG",.F.,"151")	        As Character
Local _cStatusDescarte  := SuperGetMV("CMV_TESTSG",.F.,"151")	        As Character
Local _cMens                                                            As Character
Local _cChassi                                                          As Character    
Local _cNumNota                                                         As Character
Local _cFilPrv                                                          As Character
Local _cCodPrv                                                          As Character
*/
Local lRet    := .F.                                                    As Logical     

//GAP167  Previsao de Faturamento
Default _cWhere         := ""
Default _lCancelaNota   := .F.

    cQuery += CrLf + " SELECT  '  ' C6_OK    , "
    cQuery += CrLf + "        ' '   C6_STATUS,  "
    cQuery += CrLf + "        SC6.C6_FILIAL,  "
    cQuery += CrLf + "        SC6.C6_NUM,  "
    cQuery += CrLf + "        SC6.C6_PEDCLI,  "
    cQuery += CrLf + "        SC5.C5_EMISSAO,  "
    cQuery += CrLf + "        SC5.C5_CLIENTE,  "
    cQuery += CrLf + "        SC5.C5_LOJACLI,  "
    cQuery += CrLf + "        SA1.A1_NOME,  "
    cQuery += CrLf + "        SC5.C5_CONDPAG,  "
    cQuery += CrLf + "        SC5.C5_NATUREZ,  "
    cQuery += CrLf + "        SC6.C6_ITEM,  "
    cQuery += CrLf + "        SC6.C6_PRODUTO,  "
    cQuery += CrLf + "        SB1.B1_DESC,  "
    cQuery += CrLf + "        SC6.C6_LOCAL,  "
    cQuery += CrLf + "        SC6.C6_CHASSI, "
    cQuery += CrLf + "        VRK.VRK_CHASSI,  "
    cQuery += CrLf + "        SC6.C6_NUMSERI,  "
    cQuery += CrLf + "        SC6.C6_LOCALIZ,  "
    cQuery += CrLf + "        SC6.C6_XCODMAR,  "
    cQuery += CrLf + "        SC6.C6_XDESMAR,  "
    cQuery += CrLf + "        SC6.C6_XGRPMOD,  "
    cQuery += CrLf + "        SC6.C6_XDGRMOD,  "
    cQuery += CrLf + "        SC6.C6_XMODVEI,  "
    cQuery += CrLf + "        SC6.C6_XDESMOD,  "
    cQuery += CrLf + "        SC6.C6_XSEGMOD,  "
    cQuery += CrLf + "        SC6.C6_XDESSEG,  "
    cQuery += CrLf + "        SC6.C6_XFABMOD,  "
    cQuery += CrLf + "        SC6.C6_XCORINT,  "
    cQuery += CrLf + "        SC6.C6_XCOREXT,  "
    cQuery += CrLf + "        SC6.C6_QTDVEN,  "
    cQuery += CrLf + "        SC6.C6_PRCVEN,  "
    cQuery += CrLf + "        SC6.C6_VALOR,  "
    cQuery += CrLf + "        SC6.C6_OPER,  "
    cQuery += CrLf + "        SC6.C6_TES,  "
    cQuery += CrLf + "        SC6.C6_XVLRVDA,  "
    cQuery += CrLf + "        SC6.C6_PRUNIT,  "
    cQuery += CrLf + "        SC6.C6_XPRCTAB,  "
    cQuery += CrLf + "        SC6.C6_XVLRPRD,  "
    cQuery += CrLf + "        SC6.C6_XVLRMVT,  "
    cQuery += CrLf + "        SC6.C6_XBASST,  "

    cQuery += CrLf + "        SC6.R_E_C_N_O_ AS NREGSC6,  "
    cQuery += CrLf + "        VRK.R_E_C_N_O_ AS NREGVRK,  "
    cQuery += CrLf + "        VRJ.R_E_C_N_O_ AS NREGVRJ,  "

    
    If SC6->(FieldPos("C6_XCODPVR")) > 0
        cQuery += CrLf + "        SC6.C6_XFILPVR,  " 
        cQuery += CrLf + "        SC6.C6_XCODPVR,  "
        cQuery += CrLf + "        SC6.C6_XFABMOD,  "  
        cQuery += CrLf + "        VRK.VRK_FABMOD,  "
        cQuery += CrLf + "        ZZN.ZZN_STATUS,  "
        cQuery += CrLf + "        ZZN.R_E_C_N_O_ AS NREGZZN,  "
    Endif
    cQuery += CrLf + "        SC5.C5_XTIPVEN,
    cQuery += CrLf +"         VRJ.VRJ_PEDIDO, "
    cQuery += CrLf +"         'F'  as lupd, "
    cQuery += CrLf + " 	      VRJ.VRJ_STATUS as VRJ_STATUS  ,  "
    cQuery += CrLf + "        ' ' as  D_E_L_E_T_  ,  "
    cQuery += CrLf + "        ROW_NUMBER() OVER (ORDER BY SC6.C6_FILIAL,SC5.C5_CLIENTE,SC5.C5_LOJACLI,SC6.C6_PRODUTO)  R_E_C_N_O_  "
    cQuery += CrLf + "  FROM " + RetSqlName("SC6") + " SC6  "

    cQuery += CrLf + "  JOIN " + RetSqlName("SC5") + " SC5  "
    cQuery += CrLf + "      ON  SC5.C5_FILIAL  = '" + FWxFilial("SC5") + "'  "
    cQuery += CrLf + "      AND SC5.C5_NUM     = SC6.C6_NUM  "
    cQuery += CrLf + "      AND SC5.C5_CLIENTE = SC6.C6_CLI  "
    cQuery += CrLf + "      AND SC5.C5_LOJACLI = SC6.C6_LOJA  "
    cQuery += CrLf + "      AND SC5.D_E_L_E_T_ = ' '  "

    cQuery += CrLf + "  JOIN " + RetSqlName("VRJ") + " VRJ  "
    cQuery += CrLf + "      ON  VRJ.VRJ_FILIAL = '" + FWxFilial("VRJ") + "'  "
    cQuery += CrLf + "      AND VRJ.VRJ_PEDCOM = SC6.C6_PEDCLI  "
    cQuery += CrLf + "      AND VRJ.VRJ_STATUS in ('A','F')  "
    cQuery += CrLf + "      AND VRJ.D_E_L_E_T_ = ' '  "

    cQuery += CrLf + "  JOIN " + RetSqlName("VRK") + " VRK  "
    cQuery += CrLf + "      ON  VRK.VRK_FILIAL = '" + FWxFilial("VRK") + "'  "
    cQuery += CrLf + "      AND VRK.VRK_PEDIDO = VRJ.VRJ_PEDIDO     "
    cQuery += CrLf + "      AND VRK.VRK_ITEPED = LPad(SC6.C6_ITEM,3,'0') "
    cQuery += CrLf + "      AND VRK.VRK_NUMTRA = ' ' "
    cQuery += CrLf + "      AND VRK.D_E_L_E_T_ = ' '  "
	//GAP228 -Integração Faturamento Autoware
    /* Analisar como utilizar
	If VRK->(FieldPos("VRK_XID")) > 0 
		cQuery += "    AND C6_XIDITEM  <> ' ' "
		If ValType(VRK->VRK_XID) == "N" 
			cQuery += " AND VRK.VRK_XID  =  SC6.C6_XIDITEM "
		Else 
			cQuery += " AND VRK.VRK_XID  =   SC6.C6_XIDITEM  "
		Endif
	Endif
    */ 
    cQuery += CrLf + "  JOIN " + RetSqlName("SA1") + " SA1  "
    cQuery += CrLf + "      ON  SA1.A1_FILIAL  = '" + FWxFilial("SA1") + "'  "
    cQuery += CrLf + "      AND SA1.A1_COD     = SC6.C6_CLI  "
    cQuery += CrLf + "      AND SA1.A1_LOJA    = SC6.C6_LOJA  "
    cQuery += CrLf + "      AND SA1.D_E_L_E_T_ = ' '  "

    cQuery += CrLf + "  JOIN " + RetSqlName("SB1") + " SB1  "
    cQuery += CrLf + "      ON  SB1.B1_FILIAL  = '" + FWxFilial("SB1") + "'  "
    cQuery += CrLf + "      AND SB1.B1_COD     = SC6.C6_PRODUTO  "
    cQuery += CrLf + "      AND SB1.B1_GRUPO   = 'VEIA'  "
    cQuery += CrLf + "      AND SB1.D_E_L_E_T_ = ' '  "

    cQuery += CrLf + "  JOIN " + RetSqlName("SF4") + " SF4  "
    cQuery += CrLf + "      ON  SF4.F4_FILIAL  =  '" + FWxFilial("SF4") + "'  "
    cQuery += CrLf + "      AND SF4.F4_CODIGO  = SC6.C6_TES  "
    cQuery += CrLf + "      AND SF4.F4_DUPLIC  = 'S'  "
    cQuery += CrLf + "      AND SF4.D_E_L_E_T_ = ' '  "

    If SC6->(FieldPos("C6_XCODPVR")) > 0
        cQuery += CrLf + "  LEFT JOIN " + RetSqlName("ZZN") + " ZZN  "
        cQuery += CrLf + "      ON  ZZN.ZZN_FILIAL  = SC6.C6_XFILPVR "
        cQuery += CrLf + "      AND ZZN.ZZN_CODPRV  = SC6.C6_XCODPVR "
        cQuery += CrLf + "      AND ZZN.D_E_L_E_T_ = ' '  "
    Endif    
    cQuery += CrLf + " WHERE   SC6.C6_FILIAL    =  '" + FWxFilial("SC6") + "'  "
    cQuery += CrLf + "     AND SC5.C5_TIPO      =  'N' "
    cQuery += CrLf + "     AND SC6.C6_PEDCLI    <> ' ' "
    cQuery += CrLf + "     AND SC6.C6_NOTA      =  ' ' "
    cQuery += CrLf + "     AND SC6.C6_BLQ       =  ' ' "
    cQuery += CrLf + "     AND SC6.D_E_L_E_T_   =  ' ' "
    cQuery += CrLf + "     AND SC6.C6_CHASSI    <> ' ' "
    cQuery += CrLf + _cWhere
    cQuery += CrLf + " ORDER BY SC6.C6_FILIAL,SC6.C6_PEDCLI,SC6.C6_ITEM,SC5.C5_CLIENTE,SC5.C5_LOJACLI,SC6.C6_PRODUTO "

    cQuery := ChangeQuery(cQuery)
    DbUseArea(.T.,"TOPCONN",TCGENQRY(,,cQuery),cTabela,.T.,.T.)

    While (cTabela)->(!EOF())
        //Caso esteja cancelando e esteja em Previsao tem que verificar se a Previsao esta faturada 
        //Previsao quando nao faturada e ou cancelada nao pode estornar
        SC6->(DbGoto((cTabela)->NREGSC6))
        If SC6->(FieldPos("C6_XCODPVR")) > 0 .And. !Empty((cTabela)->C6_XCODPVR) .And. !(cTabela)->ZZN_STATUS $ "F_C_B_X"
            (cTabela)->(DbSkip())
            Loop   
        Endif 
        If SC6->(FieldPos("C6_XIDITEM")) > 0 .And. !Empty(SC6->C6_XIDITEM)
            (cTabela)->(DbSkip())
            Loop   
        Endif 
        //_cChassi    := (cTabela)->VRK_CHASSI
        //_cNumNota   := ""
        if Empty((cTabela)->VRK_CHASSI) .And. Empty(SC6->C6_NOTA)
            fLimpaChassi(cTabela) // Limpa campo de Chassi da Tabela SC6, pois a casos do chassi ser estornado e ficar nao apagar o campo C6_CHASSI
            lRet := .T.
        EndIf
        /*
        //Caso seja cancelamento de notas 
        If _lCancelaNota .And. Empty(SC6->C6_NOTA)
            If (cTabela)->NREGVRK > 0 
                VRK->(DbGoto((cTabela)->NREGVRK))
	    	    If !Empty(VRK->VRK_NUMTRA)
                    _cNumNota := VRK->VRK_NUMTRA+"-"+VRK->VRK_ITETRA
	    	        If RecLock("VRK",.F.)
                        VRK->VRK_ITETRA  := ' '
                        VRK->VRK_NUMTRA  := ' '
                        VRK->(MsUnlock())
                    Endif    
		        Endif 
            Endif     
            If (cTabela)->NREGVRJ > 0
                VRJ->(DbGoto((cTabela)->NREGVRJ))
		        If RecLock("VRK",.F.)
		    	    VRJ.VRJ_STATUS  := 'A' 		
                    VRJ.VRJ_XINTEG  := ' ' 
                    VRJ->(MsUnlock())
		        Endif 
            Endif 

            If SC6->(FieldPos("C6_XCODPVR")) > 0 .And. (cTabela)->NREGSC6 > 0
                SC6->(DbGoto((cTabela)->NREGSC6))
                If RecLock("SC6",.F.)
			        _cFilPrv	    := SC6->C6_XFILPVR
			        _cCodPrv 	    := SC6->C6_XCODPVR
			        _cMens 		    := "Cancelamento da nota Fiscal "+_cNumNota+", Previsao: "+AllTrim(SC6->C6_XFILPVR)+" "+SC6->C6_XCODPVR+", chassi rtirado "+_cChassi
			        SC6->C6_XRESSTA := _cStCancela    //indica status de Cancelado a nota fiscal
			        SC6->C6_XFILPVR	:= "" 
			        SC6->C6_XCODPVR := ""
                    //Caso o item tenha perdido o chassi descartar
    			    If Empty(SC6->C6_CHASSI)
                        SC6->C6_XRESSTA  	:= _cStatusDescarte    	//INCLUÍDO STATUS DE rESIDUO NO SC6
    		    	    SC6->C6_BLQ  		:= _CodResiduo 			//Alterando para status de Residuo "R
                        _cMens += "Item Descartado Previsao : "
                        If !Empty(_cCodPrv)
                            _cMens += AllTrim(_cFilPrv)+"-"+_cCodPrv
                        Endif     
                    Endif 

			        SC6->C6_MOPC    	:= AllTrim(SC6->C6_MOPC) + CRLF + Upper(_cMens) + CRLF

			        SC6->(MsUnlock())
                Endif
		    Endif 
		    //Atualizar observação ZZN
            If SC6->(FieldPos("C6_XCODPVR")) > 0 .And. (cTabela)->NREGZZN > 0
                ZZN->(DbGot((cTabela)->NREGZZN))
		        If RecLock("ZZN",.F.)
        	        ZZN->ZZN_OBS    := AllTrim(ZZN->ZZN_OBS) +CrLf+  Upper(_cMens)
			        ZZN->ZZN_STATUS	:= "X"
			        ZZN->(MsUnlock())
		        Endif 
            Endif 
        Endif 
        */
        (cTabela)->(DbSkip())
    EndDo

    if  lRet ; lRet := Estor(oSay)      ; endif
    if !lRet ; fAtuEmp(oSay,cTabela,nil); endif
    if Select(cTabela) > 0; (cTabela)->(DbCloseArea()); endif

Return lRet


/*
=======================================================================================
Programa.:             fLimpaChassi 
Autor....:             Reinaldo Rabelo 
Data.....:              
Descricao / Objetivo:  Limpa o campo de Chassi da SC6  
=======================================================================================
*/
Static Function fLimpaChassi(cTabela)
Local cQuery := ""

cQuery := " UPDATE " + RetSqlName("SC6")
cQuery += " SET C6_LOCALIZ = '" + Criavar("C6_LOCALIZ") + "' "
cQuery += "    ,C6_CHASSI  = '" + Criavar("C6_CHASSI" ) + "' "
cQuery += "    ,C6_NUMSERI = '" + Criavar("C6_NUMSERI") + "' "
cQuery += " WHERE  C6_FILIAL   = '" + FWxFilial("SC6") + "' "
cQuery += "    AND C6_NUM      = '" + (cTabela)->C6_NUM + "' "
cQuery += "    AND C6_CHASSI   = '" + (cTabela)->C6_CHASSI + "' "
cQuery += "    AND C6_ITEM     = '" + (cTabela)->C6_ITEM   + "' "
cQuery += "    AND C6_CLI      = '" + (cTabela)->C5_CLIENTE + "' "
cQuery += "    AND C6_LOJA     = '" + (cTabela)->C5_LOJACLI + "' "
cQuery += "    AND D_E_L_E_T_  = ' ' "
nStatus := TCSqlExec(cQuery)
            
    If (nStatus < 0)
        MsgStop("TCSQLError() " + TCSQLError(), "Atualizacao Empenho SC6")
    EndIf
Return Nil


/*
=======================================================================================
Programa.:             fLimpaChassi 
Autor....:             Reinaldo Rabelo 
Data.....:              
Descricao / Objetivo:  Limpa o campo de Chassi da SC6  
Obs     :   Atualizado devido GAP226 irá ser chamada pela funcionalidade de importação Autoware  DAC 31/03/2025
=======================================================================================
*/
Static Function AtuMOv(nValorPre, cCoadMr, cModVei, cSegMod, nValTab, nValPre, nValMov, _cAliasPrc)
Local nVlrRet	:= nValorPre      //Valor Total vindo da tabela de preco
Local aArea		:= {SA1->(GetArea()),GetArea()}	
Local aExcecao	:= {}
Local cTESTSD	:= SuperGetMV("CMV_TESTSD",.F.,"")
Local cGrupo2	:= GetMv("MV_XVEI014",,"000003"	) // venda de caminhao HD80, base icms st deve estar zerada
Local cMarca2	:= GetMv("MV_XVEI015",,"HYU"	) // venda de caminhao HD80, base icms st deve estar zerada
Local lPassa	:= .T.
//Local oModel	:= FWModelActive()
Local nY		:= 1
Local _cAlias

Default _cAlias := If(ValType(_cAliasPrc) == "C" .And. !Empty(_cAliasPrc), _cAliasPrc, cCabAlias )
Default cCoadMr := (_cAlias)->C6_XCODMAR
Default cModVei := (_cAlias)->C6_XMODVEI
Default cSegMod := (_cAlias)->C6_XSEGMOD
Default nValTab := (_cAlias)->C6_XPRCTAB
Default nValPre := (_cAlias)->C6_XVLRPRD
Default nValMov := (_cAlias)->C6_XVLRMVT

    If SC5->C5_NUM <> (_cAlias)->C6_NUM
        SC5->(DbSetOrder(1))
        SC5->(MsSeek(FWxFilial("SC5")+(_cAlias)->C6_NUM))
    Endif 
    // venda para consumidor final dentro do mesmo estado, nao tem ST
    If SC5->C5_XTIPVEN $ "04"
    	SA1->(dbSetOrder(1))
    	//If SA1->(MsSeek(FWxFilial("SA1")+(_cAliasPrc)->C5_CLIENTE+(_cAliasPrc)->C5_LOJACLI))
    	If SA1->(MsSeek(FWxFilial("SA1")+SC5->C5_CLIENTE+SC5->C5_LOJACLI))
    		If Alltrim(GetMv("MV_ESTADO"))  == Alltrim(SA1->A1_EST) .And. Alltrim(GetMv("MV_ESTADO"))  == "GO" .And. ;
               SA1->A1_TIPO                 == "F"                  .And. Alltrim(SA1->A1_GRPTRIB)     == "VDD"
        		lPassa := .F.
        	Endif
    	Endif		
    Endif

    // Tratativa Venda Direta
    If SC5->C5_XTIPVEN  $ "02/03/04/06"
    	If !(Alltrim((_cAlias)->C6_XCODMAR) $ Alltrim(cMarca2) .And. Alltrim((_cAlias)->C6_XGRPMOD) $ Alltrim(cGrupo2))
    		If lPassa
                RecLock(_cAlias,.f.) //FWFldPut("VRK_XBASST", FWFldGet("VRK_VALPRE"))
                (_cAlias)->C6_XBASST := (_cAlias)->C6_XVLRVDA
                (_cAlias)->(MsUnlock())
                //ConOut("            Recalculando item fiscal - " + cValToChar(FWFldGet("ITEMFISCAL") ) )
    			//("",n)//FWFldGet("ITEMFISCAL"))
    		Endif	
    	Endif	
    EndIf

    //Venda PCD/Taxi nao tem reverso.
    If SC5->C5_XTIPVEN  $ "02/03/05"
    	aEval(aArea,{|x| RestArea(x)})
    	Return nVlrRet
    Endif

    SA1->(DbSetOrder(1)) ; SA1->(MsSeek(FWxFilial("SA1")+SC5->C5_CLIENTE+SC5->C5_LOJACLI))
    SB1->(DbSetOrder(1)) ; SB1->(MsSeek(FWxFilial("SB1")+(_cAlias)->C6_PRODUTO                        ))
    SF4->(DbSetOrder(1)) ; SF4->(MsSeek(FWxFilial("SF4")+(_cAlias)->C6_TES                            ))
    //MaFisIni((cCabAlias)->C5_CLIENTE, (cCabAlias)->C5_LOJACLI, 'C', 'N', SA1->A1_TIPO, MaFisRelImp("MATA460", {"SF2","SD2"})) //MaFisRelImp("VA060", {"VRJ","VRK"}) )
    //MaFisIni((cCabAlias)->C5_CLIENTE,;							// 01- Codigo Cliente/Fornecedor
    //		 (cCabAlias)->C5_LOJACLI,;							// 02- Loja do Cliente/Fornecedor
    MaFisIni(SC5->C5_CLIENTE,;							// 01- Codigo Cliente/Fornecedor
    		 SC5->C5_LOJACLI,;							// 02- Loja do Cliente/Fornecedor
    			 "C",;											// 03- C: Cliente / F: Fornecedor
    			 "N",;											// 04- Tipo da NF
    			 SA1->A1_TIPO,;									// 05- Tipo do Cliente/Fornecedor
    			 MaFisRelImp("MTR700",{"SC5","SC6"}),;			// 06- Relacao de Impostos que suportados no arquivo
    			 ,;												// 07- Tipo de complemento
    			 ,;												// 08- Permite incluir impostos no rodape (.T./.F.)
    			 "SB1",;										// 09- Alias do cadastro de Produtos - ("SBI" para Front Loja)
    			 "MTR700")	
    MaFisClear()
    MaFisAdd(SB1->B1_COD,;
            (_cAlias)->C6_TES,;
            1,;
            nValorPre,;
            0,;
            "",;
            "",,;
            0,0,0,0,;
            nValorPre ;
            ,0)
    
    aExcecao := MaExcecao(nY)

    u_RelImp()	

    nAlqIPI   := MaFisRet(nY,"IT_ALIQIPI")/100  			//Aliquota de IPI ja em Percentual  
    nAlqOpIcm := MaFisRet(nY,"IT_ALIQICM")/100  			//Aliquota de ICMS OP em Percentual
    nPerComs  := FatComis(MaFisRet(nY,"IT_PRODUTO"))/100	//Percentual de comissao conforme modelo do veÃ­culo
    If !(MaFisRet(nY,"IT_TES") $ cTESTSD)	//-- TES de faturamento p/ veÃ­culo test drive (nao tem comissao)
    	nValComs := ROUND(nVlrRet * nPerComs,2)
    EndIf
    MaFisRecal("",nY)  //Recalcula tudo com a tela atualizada
    u_RelImp()	
    (_cAlias)->(RecLock(cCabAlias),.F.)
        //(cCabAlias)->C6_XVLRPRD := MaFisRet(nY,"IT_VALMERC")
        (_cAlias)->C6_XVLRMVT := MaFisRet(nY,"IT_VALMERC")
        (_cAlias)->C6_XVLRVDA := MaFisRet(nY,"IT_TOTAL"  ) //nVlrUnit //
        (_cAlias)->C6_PRCVEN  := MaFisRet(nY,"IT_VALMERC")
        (_cAlias)->C6_VALOR   := MaFisRet(nY,"IT_VALMERC") //MaFisRet(nY,"IT_TOTAL")
    (_cAlias)->(MsUnLock())
    aEval(aArea,{|x| RestArea(x)})
Return Nil 


/*
=======================================================================================
Programa.:             AtuLinhaAtual()
Autor....:              
Data.....:              
Descricao / Objetivo:  Atualiza a Linha posicionada
=======================================================================================
*/
Static Function AtuLinhaAtual()
	Local nItemFiscal
	Local nPosAtu
	nItemFiscal := oModelVRK:GetValue("ITEMFISCAL")
	For nPosAtu := 1 to Len(aVRK_RelImp)
		oModelVRK:LoadValue(aVRK_RelImp[nPosAtu][2] , MaFisRet(nItemFiscal,aVRK_RelImp[nPosAtu][3]), .t.)
	Next nPosAtu
Return Nil


/*
=======================================================================================
Programa.:             fImp()
Autor....:              
Data.....:              
Descricao / Objetivo:  Calcula os Impostos da Linha x
=======================================================================================
*/
Static Function fImp(x)

DEFAULT x := 1

	aadd(aImp , {"PRODUTO"         ,MaFisRet(x,"IT_PRODUTO"  )})
	aadd(aImp , {"TES"             ,MaFisRet(x,"IT_TES"      )})
	aadd(aImp , {"VALOR MERCADORIA",MaFisRet(x,"IT_VALMERC"  )})    //62 Valor da Mercadoria
    aadd(aImp , {"UF DSTINO"       ,MaFisRet( ,"NF_UFDEST"   )})    //UF do Destinatario
    aadd(aImp , {"UF ORIGEM"       ,MaFisRet( ,"NF_UFORIGEM" )})    //UF de Origem
    
    aadd(aImp , {"ICM",;						                    //03 ICMS
	            MaFisRet(x,"IT_BASEICM"),;		                    //04 Base do ICMS
	            MaFisRet(x,"IT_ALIQICM"),;		                    //05 Aliquota do ICMS
	            MaFisRet(x,"IT_VALICM")	})		                    //06 Valor do ICMS
	aadd(aImp, {"IPI",;							                    //07 IPI
	            MaFisRet(x,"IT_BASEIPI"),;		                    //08 Base do IPI
	            MaFisRet(x,"IT_ALIQIPI"),;		                    //09 Aliquota do IPI
	            MaFisRet(x,"IT_VALIPI")})		                    //10 Valor do IPI
	aadd(aImp , {"PIS",;						                    //11 PIS/PASEP
	            MaFisRet(x,"IT_BASEPIS"),;		                    //12 Base do PIS
	            MaFisRet(x,"IT_ALIQPIS"),;		                    //13 Aliquota do PIS
	            MaFisRet(x,"IT_VALPIS")})		                    //14 Valor do PIS
	aadd(aImp , {"COF",;						                    //15 COFINS
	            MaFisRet(x,"IT_BASECOF"),;		                    //16 Base do COFINS
	            MaFisRet(x,"IT_ALIQCOF"),;		                    //17 Aliquota COFINS
	            MaFisRet(x,"IT_VALCOF")	})		                    //18 Valor do COFINS
	aadd(aImp , {"ISS",;						                    //19 ISS
	            MaFisRet(x,"IT_BASEISS"),;		                    //20 Base do ISS
	            MaFisRet(x,"IT_ALIQISS"),;		                    //21 Aliquota ISS
	            MaFisRet(x,"IT_VALISS")	})		                    //22 Valor do ISS
	aadd(aImp , {"IRR",;						                    //23 IRRF
	            MaFisRet(x,"IT_BASEIRR"),;		                    //24 Base do IRRF
	            MaFisRet(x,"IT_ALIQIRR"),;		                    //25 Aliquota IRRF
	            MaFisRet(x,"IT_VALIRR")	})		                    //26 Valor do IRRF
	aadd(aImp , {"INS",;						                    //27 INSS
	            MaFisRet(x,"IT_BASEINS"),;		                    //28 Base do INSS
	            MaFisRet(x,"IT_ALIQINS"),;		                    //29 Aliquota INSS
	            MaFisRet(x,"IT_VALINS")	})		                    //30 Valor do INSS
	aadd(aImp , {"CSL",;						                    //31 CSLL
	            MaFisRet(x,"IT_BASECSL"),;		                    //32 Base do CSLL
	            MaFisRet(x,"IT_ALIQCSL"),;		                    //33 Aliquota CSLL
	            MaFisRet(x,"IT_VALCSL")	})		                    //34 Valor do CSLL
	aadd(aImp , {"PS2",;						                    //35 PIS/Pasep - Via Apuracao
	            MaFisRet(x,"IT_BASEPS2"),;		                    //36 Base do PS2 (PIS/Pasep - Via Apuracao)
	            MaFisRet(x,"IT_ALIQPS2"),;		                    //37 Aliquota PS2 (PIS/Pasep - Via Apuracao)
	            MaFisRet(x,"IT_VALPS2")	})		                    //38 Valor do PS2 (PIS/Pasep - Via Apuracao)
	aadd(aImp , {"CF2",;						                    //39 COFINS - Via Apuracao
	            MaFisRet(x,"IT_BASECF2"),;		                    //40 Base do CF2 (COFINS - Via Apuracao)
	            MaFisRet(x,"IT_ALIQCF2"),;		                    //41 Aliquota CF2 (COFINS - Via Apuracao)
	            MaFisRet(x,"IT_VALCF2")	})		                    //42 Valor do CF2 (COFINS - Via Apuracao)
	aadd(aImp , {"ICC",;						                    //43 ICMS Complementar
	            MaFisRet(x,"IT_ALIQCMP"),;		                    //44 Base do ICMS Complementar
	            MaFisRet(x,"IT_ALIQCMP"),;		                    //45 Aliquota do ICMS Complementar
	            MaFisRet(x,"IT_VALCMP")})		                    //46 Valor do do ICMS Complementar
	aadd(aImp , {"ICA",;						                    //47 ICMS ref. Frete Autonomo
	            MaFisRet(x,"IT_BASEICA"),;		                    //48 Base do ICMS ref. Frete Autonomo
	            0,;								                    //49 Aliquota do ICMS ref. Frete Autonomo
	            MaFisRet(x,"IT_VALICA")})		                    //50 Valor do ICMS ref. Frete Autonomo
	aadd(aImp , {"TST",;						                    //51 ICMS ref. Frete Autonomo ST
	            MaFisRet(x,"IT_BASETST"),;		                    //52 Base do ICMS ref. Frete Autonomo ST
	            MaFisRet(x,"IT_ALIQTST"),;		                    //53 Aliquota do ICMS ref. Frete Autonomo ST
	            MaFisRet(x,"IT_VALTST")	})		                    //54 Valor do ICMS ref. Frete Autonomo ST
	aadd(aImp , {"ICMS-ST",;                                        //   ICMS-ST
                MaFisRet(x,"IT_BASESOL"),;		                    //55 Base do ICMS ST
	            MaFisRet(x,"IT_ALIQSOL"),;		                    //56 Aliquota do ICMS ST
	            MaFisRet(x,"IT_VALSOL")})		                    //57 Valor do ICMS ST
	aadd(aImp , {"DESCONTO", MaFisRet(x,"IT_DESCONTO")})	        //58 Valor do Desconto
	aadd(aImp , {"FRETE"   , MaFisRet(x,"IT_FRETE"   )})	        //59 Valor do Frete
	aadd(aImp , {"SEGURO"  , MaFisRet(x,"IT_SEGURO"  )})	        //60 Valor do Seguro
	aadd(aImp , {"DESPESA" , MaFisRet(x,"IT_DESPESA" )})	        //61 Valor das Despesas
	aadd(aImp , {"TOTAL"   , MaFisRet(x,"IT_TOTAL"   )})	        //61 Valor das Despesas
    /*	
    aadd(aImp , MaFisRet(1,"IT_DESCZF" )		                    //Valor de Desconto da Zona Franca de Manaus
	aadd(aImp , MaFisRet(1,"IT_BASESOL")	                        //Base do ICMS Solidario
	aadd(aImp , MaFisRet(1,"IT_ALIQSOL")	                        //Aliquota do ICMS Solidario
	aadd(aImp , MaFisRet(1,"IT_MARGEM" )		                    //Margem de lucro para calculo da Base do ICMS Sol.
    */
Return Nil


/*
=======================================================================================
Programa.:             RelImp()
Autor....:              
Data.....:              
Descricao / Objetivo:  Gera Relatorio de impostos
=======================================================================================
*/
User Function RelImp()
Local nY := 1
Local cTexto := ""
Private aImp := {}

    if !lDebug
        Return Nil
    EndIf

    fImp()
    For nY := 1 to len(aImp)
        if Len(aImp[nY]) == 2
            cTexto += PadR(aImp[nY,1],16,".")+":"
            if Valtype(aImp[nY,2]) == 'N'
                cTexto += Transform(aImp[nY,2],"@E 999,999,999.99")
            else
                cTexto += aImp[nY,2]
            endif
        elseif Len(aImp[nY]) == 4
            cTexto += PadR(aImp[nY,1],16,".")+":"
            cTexto += Transform(aImp[nY,2],"@E 999,999,999.99")+"|"
            cTexto += Transform(aImp[nY,3],"@E 999.99")+"|"
            cTexto += Transform(aImp[nY,4],"@E 999,999,999.99")
        EndIf
        cTexto += CrLf
    Next nY
    //FWAlertInfo(cTexto, "Impostos")
    u_zMsgLog(cTexto, "Impostos", 1, .f.)
Return Nil 


/*
=======================================================================================
Programa.:             zMsgLog()
Autor....:              
Data.....:              
Descricao / Objetivo:  Monta Tela de Log
=======================================================================================
*/
User Function zMsgLog(cMsg, cTitulo, nTipo, lEdit)
    Local lRetMens := .F.
    Local oDlgMens
    Local oBtnOk, cTxtConf := ""
    Local oBtnCnc, cTxtCancel := ""
    Local oBtnSlv
    Local oFntTxt := TFont():New("Lucida Console",,-015,,.F.,,,,,.F.,.F.)
    Local oMsg
    //Local nIni:=1
    //Local nFim:=50    
    Default cMsg    := "..."
    Default cTitulo := "zMsgLog"
    Default nTipo   := 1 // 1=Ok; 2= Confirmar e Cancelar
    Default lEdit   := .F.
     
    //Definindo os textos dos botoes
    If(nTipo == 1)
        cTxtConf:='&Ok'
    Else
        cTxtConf:='&Confirmar'
        cTxtCancel:='C&ancelar'
    EndIf
 
    //Criando a janela centralizada com os botoes
    DEFINE MSDIALOG oDlgMens TITLE cTitulo FROM 000, 000  TO 600, 500 COLORS 0, 16777215 PIXEL
        //Get com o Log
        @ 002, 004 GET oMsg VAR cMsg OF oDlgMens MULTILINE SIZE 300, 200 FONT oFntTxt COLORS 0, 16777215 HSCROLL PIXEL
        If !lEdit
            oMsg:lReadOnly := .T.
        EndIf
        //Se for Tipo 1, cria somente o botao OK
        If (nTipo==1)
            @ 210, 144 BUTTON oBtnOk  PROMPT cTxtConf   SIZE 051, 019 ACTION (lRetMens:=.T., oDlgMens:End()) OF oDlgMens PIXEL
        //Senao, cria os botoes OK e Cancelar
        ElseIf(nTipo==2)
            @ 127, 144 BUTTON oBtnOk  PROMPT cTxtConf   SIZE 051, 009 ACTION (lRetMens:=.T., oDlgMens:End()) OF oDlgMens PIXEL
            @ 137, 144 BUTTON oBtnCnc PROMPT cTxtCancel SIZE 051, 009 ACTION (lRetMens:=.F., oDlgMens:End()) OF oDlgMens PIXEL
        EndIf
        //Botao de Salvar em Txt
        @ 210, 004 BUTTON oBtnSlv PROMPT "&Salvar em .txt" SIZE 051, 019 ACTION (fSalvArq(cMsg, cTitulo)) OF oDlgMens PIXEL
    ACTIVATE MSDIALOG oDlgMens CENTERED
Return lRetMens

 /*
=======================================================================================
Programa.:             fSalvArq
Autor....:              
Data.....:              
Descricao / Objetivo:  Funcao para Gerar arquivo de Texto
=======================================================================================
*/
Static Function fSalvArq(cMsg, cTitulo)
    Local cFileNom :='\x_arq_'+dToS(Date())+StrTran(Time(),":")+".txt"
    Local cQuebra  := CRLF + "+=======================================================================+" + CRLF
    Local lOk      := .T.
    Local cTexto   := ""
     
    //Pegando o caminho do arquivo
    cFileNom := cGetFile( "Arquivo TXT *.txt | *.txt", "Arquivo .txt...",,'',.T., GETF_LOCALHARD)
    //Se o nome nao estiver em branco    
    If !Empty(cFileNom)
        //Teste de existÃªncia do diretorio
        If ! ExistDir(SubStr(cFileNom,1,RAt('\',cFileNom)))
            Alert("Diretorio nao existe:" + CRLF + SubStr(cFileNom, 1, RAt('\',cFileNom)) + "!")
            Return Nil
        EndIf
        //Montando a mensagem
        cTexto := "Funcao   - "+ FunName()       + CRLF
        cTexto += "Usuario  - "+ cUserName       + CRLF
        cTexto += "Data     - "+ dToC(dDataBase) + CRLF
        cTexto += "Hora     - "+ Time()          + CRLF
        cTexto += "Mensagem - "+ cTitulo + cQuebra  + cMsg + cQuebra
         
        //Testando se o arquivo ja existe
        If File(cFileNom)
            lOk := MsgYesNo("Arquivo ja existe, deseja substituir?", "Atencao")
        EndIf
         
        If lOk
            MemoWrite(cFileNom, cTexto)
            MsgInfo("Arquivo Gerado com Sucesso:"+CRLF+cFileNom,"Atencao")
        EndIf
    EndIf
Return Nil


/*
=======================================================================================
Programa.:             BASSTPortal()
Autor....:              
Data.....:              
Descricao / Objetivo:  Calcula os Impostos da Linha x
=======================================================================================
*/

User Function BASSTPortal()
Local cVRKCODMAR := (cCabAlias)->C6_XCODMAR
Local cVRKMODVEI := (cCabAlias)->C6_XMODVEI
Local cVRKSEGMOD := (cCabAlias)->C6_XSEGMOD
Local cVRKFABMOD := (cCabAlias)->C6_XFABMOD
Local cVRKGRUMOD := (cCabAlias)->C6_XGRPMOD
Local nBaseST    := 0
Local cGrupo     := GetMV("MV_XVEI014",,"000003") 	// Venda de caminhao HD80, base icms st deve estar zerada
Local cMarca     := GetMV("MV_XVEI015",,"HYU") 		// Venda de caminhao HD80, base icms st deve estar zerada
Local cQuery     := ""

    //caso necessite reposicionar SC5
    SC5->(DbSetOrder(1))
    If SC5->C5_NUM <> (cCabAlias)->C6_NUM
        If !SC5->(MsSeek(FWxFilial("SC5")+(cCabAlias)->C6_NUM))
            FWAlertError("Existe um problema, verificar com ADM Sistemas","ZFT19OTV")
            Break
        Endif 
    Endif 

    If (Alltrim(cVRKCODMAR) $ Alltrim(cMarca) .And. Alltrim(cVRKGRUMOD) $ Alltrim(cGrupo))
    	Return nBaseST
    EndIf 

    If SC5->C5_XTIPVEN $ "02/03/04/06"
    	nBaseST := (cCabAlias)->C6_XVLRPRD //FWFldGet("VRK_VALPRE")
    	If nBaseST == 0
    		nBaseST := (cCabAlias)->C6_XPRCTAB// FWFldGet("VRK_VALTAB")
    	EndIf
    	If SC5->C5_XTIPVEN $ "05/06" 			/// ALTERADO
    		nBaseST := 0
    	EndIf
    ElseIf SC5->C5_XTIPVEN $ "01"
    	cQuery := ;
    	          " SELECT   VVP.VVP_BASEST "                              + ; 
    	          " FROM     " + RetSqlName("VVP") + " VVP "               + ; 
    	          " WHERE    VVP.VVP_FILIAL  = '" + FWxFilial("VVP")  + "'"  + ;
    	          "   AND    VVP.VVP_CODMAR  = '" + cVRKCODMAR      + "' " + ;
    	          "   AND    VVP.VVP_MODVEI  = '" + cVRKMODVEI      + "' " + ;
    	          "   AND    VVP.VVP_SEGMOD  = '" + cVRKSEGMOD      + "' " + ;
    	          "   AND    VVP.VVP_FABMOD  = '" + cVRKFABMOD      + "' " + ;
    	          "   AND    VVP.VVP_DATPRC <= '" + dtos(dDataBase) + "'"  + ;
    	          "   AND    VVP.D_E_L_E_T_=' ' " +;
    	          " ORDER BY VVP.VVP_DATPRC DESC"
    	nBaseST := FM_SQL(cQuery)
    EndIf
Return nBaseST


/*
=======================================================================================
Programa.:             fTabBackup()
Autor....:              
Data.....:              
Descricao / Objetivo:  Faz Backup da Tebala para retornar os Valores originais ao
                      cancelar a geracao do Documento
=======================================================================================
*/
Static Function fTabBackup(aCabStru)
Local nX := 0
Local aLinha as Array
    (cCabAlias)->(DbGotop())

    While (cCabAlias)->(!Eof())
        aLinha := {}
        For nX := 1 to Len(aCabStru)
            aadd(aLinha ,(cCabAlias)->&(aCabStru[nX,1]))
        Next nX
        aadd(aCamBkp,aLinha)
        (cCabAlias)->(DbSkip())
    EndDo
    (cCabAlias)->(DbGotop())
Return Nil  

/////////////////////////////////////////////////////////////////////////////////////////////////////////

//GAP167  Previsao de Faturamento
//Separado parametro para que possa ser utilizado por outras funcionalidades
User Function XZFT19PA(_aRet, _lCarrega)
Local _aParamBox    := {}
Local _dDatIni      := Date() - 360
Local _dDatfin      := Date()
Local _nChassis     := 0
Local _bRet         := {||.T.}
//Local _bBloco     
//Local _bEnquanto  

Default _lCarrega   := .T.
Default _aRet       := {}

nLimChassi          := 0   //AdaptacÃ£o alteracÃ£o realizada pel Totvs DAC 14/05/2024

    Aadd(_aParamBox, {1, "Cliente De"          ,Space(TamSx3("C5_CLIENTE")[01]) , "@!",,"SA1"    ,, 050	, .F.	})      //01
    Aadd(_aParamBox, {1, "Loja De"             ,Space(TamSx3("C5_LOJACLI")[01]) , "@!",,         ,, 020	, .F.	})      //02
    Aadd(_aParamBox, {1, "Cliente Ate"         ,Space(TamSx3("C5_CLIENTE")[01]) , "@!",,"SA1"    ,, 050	, .F.	})      //03
    Aadd(_aParamBox, {1, "Loja Ate"            ,Space(TamSx3("C5_LOJACLI")[01]) , "@!",,         ,, 020	, .F.	})      //04
    Aadd(_aParamBox, {1, "Produto De"          ,Space(TamSx3("C6_PRODUTO")[01]) , "@!",,"SB1"    ,, 090	, .F.	})      //05
    Aadd(_aParamBox, {1, "Produto Ate"         ,Space(TamSx3("C6_PRODUTO")[01]) , "@!",,"SB1"    ,, 090	, .F.	})      //06
    Aadd(_aParamBox, {1, "Tipo de Cliente"     ,Space(TamSx3("C5_CLIENTE")[01]) , "@!",,         ,, 020	, .F.	})      //07
    Aadd(_aParamBox, {1, "Pedido Autoware De"  ,Space(TamSx3("C6_PEDCLI" )[01]) , "@!",,         ,, 050	, .F.	})      //06
    Aadd(_aParamBox, {1, "Pedido Autoware Ate" ,Space(TamSx3("C6_PEDCLI" )[01]) , "@!",,         ,, 050	, .F.	})      //09
    Aadd(_aParamBox, {1, "Marca De"            ,Space(TamSx3("C6_XCODMAR")[01]) , "@!",,"VE1"    ,, 040	, .F.	})      //10
    Aadd(_aParamBox, {1, "Marca Ate"           ,Space(TamSx3("C6_XCODMAR")[01]) , "@!",,"VE1"    ,, 040	, .F.	})      //11
    Aadd(_aParamBox, {1, "Grupo do Modelo De"  ,Space(TamSx3("C6_XGRPMOD")[01]) , "@!",,"VVR"    ,, 040	, .F.	})      //12
    Aadd(_aParamBox, {1, "Grupo do Modelo Ate" ,Space(TamSx3("C6_XGRPMOD")[01]) , "@!",,"VVR"    ,, 040	, .F.	})      //13
    Aadd(_aParamBox, {1, "Modelo De"           ,Space(TamSx3("C6_XMODVEI")[01]) , "@!",,"VV2"    ,, 040	, .F.	})      //14
    Aadd(_aParamBox, {1, "Modelo Ate"          ,Space(TamSx3("C6_XMODVEI")[01]) , "@!",,"VV2"    ,, 040	, .F.	})      //15
    //Aadd(_aParamBox, {1, "Segmento De"         ,Space(TamSx3("C6_XSEGMOD")[01]), "@!",,"VX5AUX",, 040	, .F.	})      //16
    //Aadd(_aParamBox, {1, "Segmento Ate"        ,Space(TamSx3("C6_XSEGMOD")[01]), "@!",,"VX5AUX",, 040	, .F.	})      //17
    Aadd(_aParamBox, {1, "Ano Fabr/Modelo De"  ,Space(TamSx3("C6_XFABMOD")[01]) , "@!",,         ,, 050	, .F.	})      //16
    Aadd(_aParamBox, {1, "Ano Fabr/Modelo Ate" ,Space(TamSx3("C6_XFABMOD")[01]) , "@!",,         ,, 050	, .F.	})      //17
    Aadd(_aParamBox, {1, "Cor Interna De"      ,Space(TamSx3("C6_XCORINT")[01]) , "@!",,         ,, 040	, .F.	})      //18
    Aadd(_aParamBox, {1, "Cor Interna Ate"     ,Space(TamSx3("C6_XCORINT")[01]) , "@!",,         ,, 040	, .F.	})      //19
    Aadd(_aParamBox, {1, "Cor Externa De"      ,Space(TamSx3("C6_XCOREXT")[01]) , "@!",,         ,, 040	, .F.	})      //20
    Aadd(_aParamBox, {1, "Cor Externa Ate"     ,Space(TamSx3("C6_XCOREXT")[01]) , "@!",,         ,, 040	, .F.	})      //21
    Aadd(_aParamBox, {1, "Opcional De"         ,Space(TamSx3("VRK_OPCION")[01]) , "@!",,         ,, 040	, .F.	})      //22
    Aadd(_aParamBox, {1, "Opcional Ate"        ,Space(TamSx3("VRK_OPCION")[01]) , "@!",,         ,, 040	, .F.	})      //23
    Aadd(_aParamBox, {1, "Data De"             ,_dDatIni                        , "@D",,         ,, 060	, .F.	})      //24
    Aadd(_aParamBox, {1, "Data Ate"            ,_dDatfin                        , "@D",,         ,, 060	, .F.	})      //25
    Aadd(_aParamBox, {1, "Quant.Chassi"       ,_nChassis                        , "@E 99999","Positivo()", ,".T.", 060 , .F.   }) // 26

    //Carregar e abrir perguntas
    If _lCarrega
        _bRet := ParamBox(_aParamBox, "Parametros para selecÃ£o dos dados"	, @_aRet, , , .T. /*lCentered*/, 0, 0, , , .T. /*lCanSave*/, .T. /*lUserSave*/)
        If !_bRet
            ApMsgStop("Rotina cancelada!", "Atencao")
            Return(.F.)
        EndIf
    Else 
    //somente retorna o resultado do paramentro zerado
        _aRet := _aParamBox
        _bRet := .T.
        //_bBloco     := {|x| nCnt++, Aadd(_aRet,_aParamBox[nCnt,2])}
        //_bEnquanto  := {||.T.}
        //_bRet       := DbEval(_bBloco, , _bEnquanto)
    Endif   
    nLimChassi := _aRet[26]  
Return _bRet



//GAP167  Previsao de Faturamento
//Funcionalidade Responsavel por retornar dados da Query podendo ser utilizada por outros fontes
//Utilizado no ZFAT025
User Function XZFT19QY(_cSelect, _cOrderTab, _aRet, _cWhere, _cWhereAll, _cJoin, _cGroup)
Local _cQuery   := ""
//Local _lPrevFat := FWIsInCallStack("U_ZFATF025") 

Default _cSelect    := "*"
Default _cOrderTab  := "" 
Default _aRet       := {} 
Default _cWhere     := ""
Default _cWhereAll  := ""
Default _cJoin      := ""
Default _cGroup     := ""

    //Tem que existir parametro
    If Len(_aRet) == 0 
        Return _cQuery
    Endif
    
	//_cQuery := CrLf +_cSelect 
	//_cQuery := CrLf +" WITH PEDIDOS_FAT AS ( "
	_cQuery += CrLf + _cSelect 
    _cQuery += CrLf + " FROM " + RetSqlName("SC6") + " SC6 "
    _cQuery += CrLf + " JOIN " + RetSqlName("SC5") + " SC5 
    _cQuery += CrLf + "     ON  SC5.C5_FILIAL  = '" + FWxFilial("SC5") + "' "
    _cQuery += CrLf + "     AND SC5.C5_NUM     = SC6.C6_NUM "
    _cQuery += CrLf + "     AND SC5.C5_CLIENTE = SC6.C6_CLI "
    _cQuery += CrLf + "     AND SC5.C5_LOJACLI = SC6.C6_LOJA "
    _cQuery += CrLf + "     AND SC5.D_E_L_E_T_ = ' ' "

    _cQuery += CrLf + " JOIN " + RetSqlName("VRJ") + " VRJ "
    _cQuery += CrLf + "     ON  VRJ.VRJ_FILIAL = '" + FWxFilial("VRJ") + "' "
    _cQuery += CrLf + "     AND VRJ.VRJ_PEDCOM = SC6.C6_PEDCLI "
    _cQuery += CrLf + "     AND VRJ.VRJ_STATUS in ('A','F') "
    _cQuery += CrLf + "     AND VRJ.D_E_L_E_T_ = ' ' "

    _cQuery += CrLf + " JOIN " + RetSqlName("VRK") + " VRK "
    _cQuery += CrLf + "     ON  VRK.VRK_FILIAL = '" + FWxFilial("VRK") + "' "
    _cQuery += CrLf + "     AND VRK.VRK_PEDIDO = VRJ.VRJ_PEDIDO "
    //Verificar forma de tentar controlar pois o item na SC6 pode estar diferente da VRK
    _cQuery += CrLf + "     AND VRK.VRK_ITEPED = LPad(SC6.C6_ITEM,3,'0') "
    //Estava saindo itens deletados conforme montilha e deletado no VRK e nÃ£o no SC6 Criando condicÃ£o para validar o cod produto
    _cQuery += CrLf + "     AND TRIM(VRK.VRK_MODVEI)||TRIM(VRK.VRK_SEGMOD) = TRIM(SC6.C6_PRODUTO) "
    _cQuery += CrLf + "     AND VRK.VRK_CHASSI = SC6.C6_CHASSI "
    _cQuery += CrLf + "     AND VRK.VRK_ITETRA = ' ' "
    _cQuery += CrLf + "     AND VRK.D_E_L_E_T_ = ' ' "

    _cQuery += CrLf + " JOIN " + RetSqlName("SA1") + " SA1 "
    _cQuery += CrLf + "     ON  SA1.A1_FILIAL  = '" + FWxFilial("SA1") + "' "
    _cQuery += CrLf + "     AND SA1.A1_COD     = SC6.C6_CLI "
    _cQuery += CrLf + "     AND SA1.A1_LOJA    = SC6.C6_LOJA "
    _cQuery += CrLf + "     AND SA1.D_E_L_E_T_ = ' ' "

    _cQuery += CrLf + " JOIN " + RetSqlName("SB1") + " SB1 "
    _cQuery += CrLf + "     ON  SB1.B1_FILIAL  = '" + FWxFilial("SB1") + "' "
    _cQuery += CrLf + "     AND SB1.B1_COD     = SC6.C6_PRODUTO "
    _cQuery += CrLf + "     AND SB1.B1_GRUPO   = 'VEIA' "
    _cQuery += CrLf + "     AND SB1.D_E_L_E_T_ = ' ' "

    _cQuery += CrLf + " JOIN " + RetSqlName("SF4") + " SF4 "
    _cQuery += CrLf + "     ON  SF4.F4_FILIAL  =  '" + FWxFilial("SF4") + "' "
    _cQuery += CrLf + "     AND SF4.F4_CODIGO  = SC6.C6_TES "
    _cQuery += CrLf + "     AND SF4.F4_DUPLIC  = 'S' "
    _cQuery += CrLf + "     AND SF4.D_E_L_E_T_ = ' ' "

    _cQuery += CrLf + " JOIN " + RetSqlName("VV2") + "  VV2 "
    _cQuery += CrLf + "     ON  VV2.VV2_FILIAL  = '" + FWxFilial("VV2") + "' "
    _cQuery += CrLf + "     AND VV2.VV2_PRODUT  = SC6.C6_PRODUTO "
    //_cQuery += CrLf + "     AND VV2.VV2_OPCION  = VRK.VRK_OPCION "
    //_cQuery += CrLf + "     AND VV2.VV2_CORINT  = VRK.VRK_CORINT "
    //_cQuery += CrLf + "     AND VV2.VV2_COREXT  = VRK.VRK_COREXT " 
    _cQuery += CrLf + "     AND VV2.D_E_L_E_T_  = ' '

    _cQuery += CrLf + " LEFT JOIN " + RetSqlName("VE1") + " VE1  "
    _cQuery += CrLf + "     ON  VE1.VE1_FILIAL  = '" + FWxFilial("VE1") + "'  "
    _cQuery += CrLf + "     AND VE1.VE1_CODMAR  = VRK.VRK_CODMAR   "
    _cQuery += CrLf + "     AND VE1.D_E_L_E_T_  = ' ' "

    _cQuery += CrLf + " LEFT JOIN " + RetSqlName("VVX") + " VVX  "
    _cQuery += CrLf + "     ON  VVX.VVX_FILIAL  = '" + FWxFilial("VVX") + "' "
    _cQuery += CrLf + "     AND VVX.VVX_CODMAR  = VRK.VRK_CODMAR "
    _cQuery += CrLf + "     AND VVX.VVX_SEGMOD  = VRK.VRK_SEGMOD "
    _cQuery += CrLf + "     AND VVX.D_E_L_E_T_  = ' ' "

    If !Empty(_cJoin)
        _cQuery += _cJoin
    Endif
    //CASO PASSE ESTE PARAMETRO DESPRESO AS CONDICOES WHERE ABAIXO E ASSUMO DO PARAMETRO
    If !Empty(_cWhereAll)
        _cQuery += _cWhereAll
    Else
        _cQuery += CrLf + " WHERE   SC6.D_E_L_E_T_   = ' ' "
        _cQuery += CrLf + " 	AND SC6.C6_FILIAL    = '" + FWxFilial("SC6") + "' "
        _cQuery += CrLf + "     AND SC6.C6_CLI       BETWEEN '" +      _aRet[01]  + "' AND '" +      _aRet[03]  + "' "
        _cQuery += CrLf + "     AND SC6.C6_LOJA      BETWEEN '" +      _aRet[02]  + "' AND '" +      _aRet[04]  + "' "
        _cQuery += CrLf + "     AND SC6.C6_PRODUTO   BETWEEN '" +      _aRet[05]  + "' AND '" +      _aRet[06]  + "' "
        _cQuery += CrLf + "     AND SC6.C6_PEDCLI    BETWEEN '" +      _aRet[08]  + "' AND '" +      _aRet[09]  + "' "
        If !Empty(_aRet[10]) .Or. !("ZZ" $ _aRet[11])      
            _cQuery += CrLf + "     AND VRK.VRK_CODMAR   BETWEEN '" +      _aRet[10]  + "' AND '" +      _aRet[11]  + "' "
        Endif
        If !Empty(_aRet[12]) .Or. !("ZZ" $ _aRet[13])      
            _cQuery += CrLf + "     AND VRK.VRK_GRUMOD   BETWEEN '" +      _aRet[12]  + "' AND '" +      _aRet[13]  + "' "
        Endif
        If !Empty(_aRet[14]) .Or. !("ZZ" $ _aRet[15])      
            _cQuery += CrLf + "     AND VRK.VRK_MODVEI   BETWEEN '" +      _aRet[14]  + "' AND '" +      _aRet[15]  + "' "
        Endif 
        If !Empty(_aRet[16]) .Or. !("ZZ" $ _aRet[17])      
            _cQuery += CrLf + "     AND VRK.VRK_FABMOD   BETWEEN '" +      _aRet[16]  + "' AND '" +      _aRet[17]  + "' "
        Endif 
        //somente fazer a distincÃ£o se estiver informado codigo especifico
        If !Empty(_aRet[18]) .Or. !("ZZ" $ _aRet[19])      
            _cQuery += CrLf + "     AND VRK.VRK_CORINT   BETWEEN '" +      _aRet[18]  + "' AND '" +      _aRet[19]  + "' "
        Endif 
        If !Empty(_aRet[20]) .Or. !("ZZ" $ _aRet[21])      
            _cQuery += CrLf + "     AND VRK.VRK_COREXT   BETWEEN '" +      _aRet[20]  + "' AND '" +      _aRet[21]  + "' "
        Endif
        If !Empty(_aRet[22]) .Or. !("ZZ" $ _aRet[23])      
            //_cQuery += CrLf + "     AND SC6.C6_XSEGMOD   BETWEEN '" +      _aRet[16]  + "' AND '" +      _aRet[17]  + "' "
            _cQuery += CrLf + "     AND VRK.VRK_OPCION   BETWEEN '" +      _aRet[22]  + "' AND '" +      _aRet[23]  + "' "
        Endif
        _cQuery += CrLf + "     AND SC5.C5_EMISSAO   BETWEEN '" + DtoS(_aRet[24]) + "' AND '" + DtoS(_aRet[25]) + "' "
        _cQuery += CrLf + fMkSQLFil("SC5.C5_EMISSAO"    ,  DtoS(_aRet[24]), DtoS(_aRet[25]))
        _cQuery += CrLf + "     AND SC6.C6_QTDVEN    > SC6.C6_QTDENT "
        _cQuery += CrLf + "     AND SC5.C5_TIPO      = 'N' "
        _cQuery += CrLf + "     AND SC6.C6_PEDCLI    <> ' ' "
        _cQuery += CrLf + "     AND SC6.C6_NOTA      = ' ' "
        _cQuery += CrLf + "     AND SC6.C6_BLQ       = ' ' "
        //Verifica se existe mais condicionais para where
        If !Empty(_cWhere)
            _cQuery += CrLf + _cWhere 
        Endif

    Endif
    //Group By verifica se existe group BY
    If !Empty(_cGroup)
	    _cQuery += CrLf + "GROUP BY " + _cGroup
    Endif     
    //Order By verifica decificÃ£o de ordem do select
    If !Empty(_cOrderTab)
	    _cQuery += CrLf + "ORDER BY " + _cOrderTab 
    Endif    
	
    //_cQuery += CrLf + ")"
	//_cQuery += CrLf + "SELECT PEDIDOS_FAT.* "     
	//_cQuery += CrLf + "FROM  PEDIDOS_FAT "     

   // _cQuery += CrLf + " ORDER BY " + cOrderTab 
Return _cQuery


//Campos a serem retornados por Select
User Function XZFT19CP()
Local _aCab
    _aCab  := { "C6_OK"     ,"CC_STATUS" ,"C6_FILIAL" ,"C6_NUM"    ,"C6_PEDCLI" ,"C5_EMISSAO","C5_CLIENTE","C5_LOJACLI",;
                "A1_NOME"   ,"C5_CONDPAG","C5_NATUREZ","C5_XMENSER","C6_ITEM"   ,"C6_PRODUTO","B1_DESC"   ,"C6_LOCAL"  ,;
                "C6_CHASSI" ,"C6_NUMSERI","C6_LOCALIZ","C6_XCODMAR","C6_XDESMAR","C6_XGRPMOD","C6_XDGRMOD","C6_XMODVEI",;
                "C6_XDESMOD","C6_XSEGMOD","C6_XDESSEG","C6_XFABMOD","C6_XCORINT","C6_XCOREXT","C6_QTDVEN" ,"C6_PRCVEN" ,;
                "C6_VALOR"  ,"C6_OPER"   ,"C6_TES"    ,"C6_XVLRVDA","C6_PRUNIT" ,"C6_XPRCTAB","C6_XVLRPRD","C6_XVLRMVT",;
                "C6_XBASST" ,"C9_SEQUEN" ,"C9_NFISCAL","C9_SERIENF","C5_XTIPVEN","VRJ_PEDIDO","VRK_FABMOD","VRK_CHASSI",;
                "VRK_CORINT","VRK_COREXT","VRK_MODVEI","VRK_SEGMOD","VV2_DESMOD","VE1_DESMAR","VVX_DESSEG","VRK_CODMAR",;
                "VRK_VALTAB","VRK_VALPRE","VRK_VALMOV","VRK_XBASST","VRK_VALVDA","VRJ_STATUS" ; 
                }
Return _aCab



//GAP167  Previsao de Faturamento
//Localizacao Chassi
User Function XZFT19CH(_cProduto, _cLocal, _cNumSerie, cChassi, cFabMod, _aCampos)
Local _cQuery 		:= ""
Local _nPos 

Default _cProduto 	:= "" 
Default _cLocal 	:= "VN "
Default _cNumSerie	:= ""
Default _aCampos    := { 	"VV1.VV1_FILIAL",;
							"SBF.BF_PRODUTO",;
							"VV1.VV1_CHASSI",;
							"VV1.VV1_CODMAR",;
							"VV1.VV1_MODVEI",;
							"VV1.VV1_SEGMOD",;
							"VV1.VV1_FABMOD",;
							"VV1.VV1_CORVEI",;
							"SBF.BF_LOCAL"	,;
							"SBF.BF_LOCALIZ",;
							"SBF.BF_QUANT"	;
						}
    _cQuery := ""

    _cQuery += CrLf + " SELECT A.* "
    _cQuery += CrLf + "  FROM (  "
    _cQuery += CrLf + "      SELECT "

    For _nPos := 1 To Len(_aCampos)
        _cQuery += CrLf + If(_nPos > 1,"    , ","     ")+_aCampos[_nPos]
    Next

	_cQuery += CrLf + "     , SUM(SBF.BF_QUANT) OVER (ORDER BY BF_PRODUTO) AS QTDETOT " 	

    //GAP167  Previsao de Faturamento
    //Query sera utilizada tambem para Previsao  DAC 16/05/2024
    
    //Atualizacao realizada pela Totvs, acrescentada na logica DAC 14/05/2024
    _cQuery += CrLf + "     , (SELECT MAX(SDB.DB_NUMSEQ) "
    _cQuery += CrLf + "          FROM " + RetSqlName("SDB") + " SDB"
    _cQuery += CrLf + "          WHERE  SDB.DB_FILIAL       = '"+FWxFilial("SDB")+"'"
    _cQuery += CrLf + "             AND SDB.DB_ESTORNO      = ' '"
    _cQuery += CrLf + "             AND SDB.DB_ATUEST       = 'S'"
    _cQuery += CrLf + "             AND SDB.DB_LOCAL        = SBF.BF_LOCAL"
    _cQuery += CrLf + "             AND SDB.DB_LOCALIZ      = SBF.BF_LOCALIZ"
    _cQuery += CrLf + "             AND SDB.DB_NUMSERI      = SBF.BF_NUMSERI"
    _cQuery += CrLf + "             AND SDB.DB_PRODUTO      = SBF.BF_PRODUTO"
    _cQuery += CrLf + "             AND SDB.D_E_L_E_T_      = ' ') DB_NUMSEQ,"
    _cQuery += CrLf + "             NVL((SELECT VB0_DATDES FROM " + RetSqlName("VB0") + "  VB0 "
    _cQuery += CrLf + "                  WHERE VB0.VB0_DATBLO||VB0.VB0_HORBLO =( "
    _cQuery += CrLf + "                                                     SELECT max(VB0A.VB0_DATBLO||VB0A.VB0_HORBLO) as DATBLOQ "
    _cQuery += CrLf + "                                                     FROM " + RetSqlName("VB0") + "  VB0A "
    _cQuery += CrLf + "                                                        WHERE VB0A.VB0_FILIAL = VB0.VB0_FILIAL "
    _cQuery += CrLf + "                                                          AND VB0A.vb0_chaint = VB0.VB0_CHAINT "
    _cQuery += CrLf + "                                                          AND VB0A.D_E_L_E_T_ = ' ') "
    _cQuery += CrLf + "                 AND VB0.VB0_FILIAL = '" + FWxFilial("VB0") + "' "
    _cQuery += CrLf + "                 AND VB0.VB0_CHAINT = VV1.VV1_CHAINT "
    _cQuery += CrLf + "                 AND VB0.D_E_L_E_T_ = ' '),'99999999') AS VB0_DATDES "
    _cQuery += CrLf + "     , NVL(VRK.VRK_CHASSI,'OK' ) AS CHASSI
//    _cQuery += CrLf + "     , NVL(VV1.VV1_CHASSI,'OK' ) AS CHASSI
    _cQuery += CrLf + " FROM " + RetSqlName("VV1") + " VV1 "
    _cQuery += CrLf + "      INNER JOIN " + RetSqlName("SBF") + " SBF "
    _cQuery += CrLf + "          ON  SBF.BF_FILIAL  = '" + FWxFilial("SBF") + "'"
    _cQuery += CrLf + "          AND SBF.BF_NUMSERI = VV1.VV1_CHASSI "
    _cQuery += CrLf + "          AND SBF.D_E_L_E_T_ = VV1.D_E_L_E_T_ "
    _cQuery += CrLf + "          AND SBF.BF_QUANT   > 0 "
    _cQuery += CrLf + "          AND SBF.BF_EMPENHO = 0 "
    //_cQuery += CrLf + "          AND SBF.BF_PRODUTO = '" + (cCabAlias)->C6_PRODUTO + "' "
    //_cQuery += CrLf + "          AND SBF.BF_LOCAL   = '" + (cCabAlias)->C6_LOCAL   + "' "
	If !Empty(_cProduto)
		_cQuery += CrLf + "		    AND SBF.BF_PRODUTO = '" +_cProduto+"' "	
	Endif	
	If !Empty(_cLocal)
    	_cQuery += CrLf + "         AND SBF.BF_LOCAL   = '" +_cLocal+ "' "					
    Endif	
    If !Empty(Alltrim(_cNumSerie))
        _cQuery += CrLf + "         AND SBF.BF_NUMSERI      = '" + _cNumSerie + "' "
    EndIf
	_cQuery += CrLf + "      LEFT JOIN " + RetSqlName("VRK") + " VRK "
    _cQuery += CrLf + "          ON  VRK.VRK_FILIAL  = '" + FWxFilial("VRK") + "' "
    _cQuery += CrLf + "          AND VRK.VRK_CHASSI  = VV1.VV1_CHASSI "
    _cQuery += CrLf + "          AND VRK.D_E_L_E_T_ = ' ' "
 
    _cQuery += CrLf + "      WHERE   VV1.VV1_FILIAL      = '" + FWxFilial("VV1") + "' "
    //_cQuery += CrLf + "          AND VV1.VV1_CHASSI      = '" +cChassi+ "' "
    _cQuery += CrLf + "          AND VV1.VV1_SITVEI      = '0' "
    _cQuery += CrLf + "          AND VV1.VV1_IMOBI       = '0' "
    _cQuery += CrLf + "          AND VV1.VV1_FABMOD      = '" + cFabMod + "' "
    _cQuery += CrLf + "          AND VV1.D_E_L_E_T_      = ' ') A "
    _cQuery += CrLf + " WHERE A.VB0_DATDES > '        ' "
    _cQuery += CrLf + "   AND A.CHASSI     = 'OK' " 
    _cQuery += CrLf + " ORDER BY A.VV1_FILIAL,A.BF_PRODUTO,A.DB_NUMSEQ,A.VV1_CHASSI "
Return _cQuery



//GAP167  Previsao de Faturamento
//Realiza o empenho
//GAP228 -Integração Faturamento Autoware DAC 02/10/2024
//controlar a quantidade para empenho 
User Function XZFT19EP(_cAlias, _nQtdeItem)
Local _aPrevisao := {}
Local _oSay

Default _nQtdeItem  := 0
	FwMsgRun(,{ |_oSay| fAtuPeds(_cAlias, _oSay, /*cCabTable*/,/*oCabTable*/,/*cNumPed*/,/*cChassi*/, @_aPrevisao, _nQtdeItem  ) }, "Empenhando registros", "Aguarde...")  
Return _aPrevisao



//GAP167  Previsao de Faturamento
//Chamada do Estorno podendo ser xamado de outras funcoes
User Function XZFT19ET(_cAlias, _nQtdeItem)
Local _oSay

Default _nQtdeItem  := 0

	//FwMsgRun(,{ |_oSay| Estor( _cAlias, _oSay ) }, "Estornando registros", "Aguarde...")  
	FwMsgRun(,{ |_oSay| fAtuEmp(_oSay, _cAlias, /*cIteAlias*/, /*lOk*/, _nQtdeItem ) }, "Estornando registros", "Aguarde...")  
Return Nil



//GAP167  Previsao de Faturamento
//Chamada do FaturamentoEstorno podendo ser chamado de outras funcoes
Function U_XZFT19FT(_cFilPrev, _cCodPrev, _oSay)
Local _aRet         := {}
Local _aParam       := {}
Local _cWhere       := ""
Local _cJoin        := ""
Local _cOrderTab    := ""

Local _nPos

Default _cCodPrev   := ""
Default _cFilPrev   := FWxFilial("ZZP")

Private _aMsgPrev   := {}  //carregar informacoes do processo

Begin Sequence
	_oSay:SetText("Aguarde Preparando parametros - Hora: "+Time())
	ProcessMessage()
     If Empty(_cCodPrev)
	    ApMsgStop("Nao informada Previsao", "Previsao Faturamento")
        Break
    Endif

	If !U_XZFT19PA(@_aParam, .F. /*nao carregar tela*/) .Or. Len(_aParam) == 0
        Break
	Endif
    
    For _nPos := 1 To Len(_aParam)
        _xVar := ""
        If At(Upper(" Ate"), Upper(_aParam[_nPos, 2])) > 0
            If ValType(_aParam[_nPos, 3]) == "C"
                _xVar := Replicate("Z",Len(_aParam[_nPos, 3]))
            ElseIf ValType(_aParam[_nPos, 3]) == "N"
                _xVar := Replicate(9,Len(_aParam[_nPos, 3]))
            ElseIf ValType(_aParam[_nPos, 3]) == "D"
                _xVar := Date()
            Else 
                _xVar := _aParam[_nPos, 3]    
            Endif 
        Else 
            _xVar := _aParam[_nPos, 3]    
        Endif
       Aadd(_aRet,_xVar)
    Next

    //colocar validacao do ZZP tem que estar com qtde liberada
	_cWhere := "     AND SC6.C6_XFILPVR =  '" + _cFilPrev + "' " + CrLf 
	_cWhere += "     AND SC6.C6_XCODPVR =  '" + _cCodPrev + "' " + CrLf
	_cWhere += "     AND SC6.C6_CHASSI  <> '" + Space(Len(SC6->C6_CHASSI)) + "' " 

    /*
    _cJoin := CrLf + " JOIN " + RetSqlName("ZZP") + "  ZZP "
    _cJoin += CrLf + "      ON  ZZP.ZZP_FILIAL  = '" + _cFilPrev + "' "
    _cJoin += CrLf + "      AND ZZP.ZZP_CODPRV  = '" + _cCodPrev + "' "
    */

    /*
    _cQuery += CrLf + "     AND VV2.VV2_PRODUT  = SC6.C6_PRODUTO "
    _cQuery += CrLf + "     and VV2.VV2_OPCION  BETWEEN '" + _aRet[16] + "' AND '" + _aRet[17] + "' "
    _cQuery += CrLf + "     AND VV2.VV2_CORINT  BETWEEN '" + _aRet[20] + "' AND '" + _aRet[21] + "' "
    _cQuery += CrLf + "     AND VV2.VV2_COREXT  BETWEEN '" + _aRet[22] + "' AND '" + _aRet[23] + "' " 
    _cQuery += CrLf + "     AND VV2.D_E_L_E_T_  = ' '
    */
    _cOrderTab:= "SC6.C6_FILIAL,SC5.C5_CLIENTE,SC5.C5_LOJACLI,SC6.C6_PEDCLI,SC6.C6_ITEM,SC6.C6_PRODUTO "    

	_oSay:SetText("Aguarde Selecionando registros - Hora: "+Time())
	ProcessMessage()

    //Funcionalidade para gerar o Faturamente
    fLibPed(_oSay, _aRet, _cWhere, _cJoin, _cOrderTab)
    //GAP228 -  Integração Faturamento Autoware
    //          Atualiza itens selecionados os que não foram faturados serão descartados indicado como residuo
        //apos o Faturamento atualizar tabela ZZN

End Sequence
Return Nil


/*
// GAP167  Previsao de Faturamento 
//Atualizar dados do Faturamento em Previsao e tabelas caso necessario
Aadd(_aPrev,{   SC6->C6_XFILPVR, ;  //01
                SC6->C6_XCODPVR, ;  //02
                SF2->F2_CLIENTE,;   //03
                SF2->F2_LOJA,;      //04
                SD2->D2_COD,;       //05
                SC6->C6_XMODVEI,;   //06
                SC6->C6_XFABMOD,;   //07  
                SF2->F2_DOC,;       //08
                SF2->F2_SERIE,;     //09
                SD2->D2_QUANT,;     //10
                _nRegSC6;           //11
            })
//DAC 09/05/2024
*/
Static Function XZFAT9ATPV(_aPrev)
Local _cAliasPesq       := GetNextAlias()
Local _lRet             := .T.
Local _aMsg             := {} 
Local _cMens            := ""
Local _cStatus          := "F"  //Status a pesquisar no ZZP nao podera existir
Local _cStatusNew       := "F"  //Status a alterar no ZZN
Local _nOper            := 1    //Faturamento
Local _cStatusOK2       := "101"
Local _cFilPrev         := ""
Local _cCodPrev         := ""
Local _nStatus
Local _nPos 
Local _lGravou          := .F.

Default _aPrev := {}

Begin Sequence
    If Len(_aPrev) == 0 
        ApMsgStop("Informado Previsao mas nao encontrado nenhum registro com referencia a previsao, verificar com ADM Sistemas ", "Previsao Faturamento")
        _lRet :=  .F.    
        Break 
    Endif 

    For _nPos := 1 To Len(_aPrev) 
        _lGravou := _aPrev[_nPos,2]
        
        //posicionar  registro inicial
        SC6->(DbGoto(_aPrev[_nPos,01]))
        If Empty(_cCodPrev)
            _cFilPrev   := SC6->C6_XFILPVR
            _cCodPrev   := SC6->C6_XCODPVR 
        Endif

        If !_lGravou 
            _cMens := Upper("Ocorreram inconsistencias no faturamento este item nao foi Faturado")  
            _cMens := _aPrev[_nPos,3] 
            AAdd(_aMsg, _cMens)
            Loop
        ElseIf Empty(SC6->C6_XCODPVR) 
            _cMens := "Produto "+SC6->C6_PRODUTO+" referente ao Pedido "+SC6->C6_NUM+" nao possui previsao " 
            If Len(_aPrev[_nPos]) > 2 .aND. !Empty(_aPrev[_nPos,3])
                _cMens += CrLf+ _aPrev[_nPos,3]
            Endif     
            AAdd(_aMsg, _cMens)
            Loop
        ElseIf Empty(SC6->C6_NOTA)
            _cMens      := "Produto "+AllTrim(SC6->C6_PRODUTO)+" referente ao Pedido "+SC6->C6_NUM+" nao foi faturado,  Previsao "+SC6->C6_XCODPVR+" Previsao sera¡ retirada deste Pedido" 
            If Len(_aPrev[_nPos]) > 2 .aND. !Empty(_aPrev[_nPos,3])
                _cMens += CrLf+ _aPrev[_nPos,3]
            Endif     
            If RecLock("SC6",.F.)
                SC6->C6_XFILPVR := " "
                SC6->C6_XCODPVR := " "
                SC6->C6_XRESSTA := _cStatusOK2
                SC6->(MsUnlock())
            Endif 
            AAdd(_aMsg, _cMens)
            Loop
        Endif    
        _cMens := "Pedido "+SC6->C6_NUM+", produto "+AllTrim(SC6->C6_PRODUTO)+", qtde "+AllTrim(Str(SC6->C6_QTDVEN))+" faturado doc "+SC6->C6_NOTA+" serie "+SC6->C6_SERIE
        AAdd(_aMsg,_cMens)
    Next _nPos

    If !Empty(_cCodPrev)
        //Atualiza Status dos registros que ficaram no ZZP para liberado Faturamento
        _cQuery := " UPDATE " + RetSqlName("ZZP")+ " ZZP "
        _cQuery += " SET ZZP.ZZP_STATUS 	= 'F' "
	    _cQuery += " 	,ZZP.ZZP_QTEFAT 	=  ZZP.ZZP_QTELIB " + CrLf
        //_cQuery += " 	,	ZZP.ZZP_??? 	=  RAWTOHEX('"+_cObs+ chr(13) + chr(10) +"' ||  NVL(UTL_RAW.CAST_TO_VARCHAR2(dbms_lob.substr(ZZP.ZZP_OBS , 2000, 1)),' ') )" + CRLF   
        _cQuery += " WHERE ZZP.D_E_L_E_T_  	= ' ' "
	    _cQuery += " 	AND ZZP.ZZP_FILIAL 	= '" + _cFilPrev + "' "
        _cQuery += "    AND ZZP.ZZP_CODPRV	= '" + _cCodPrev + "' "
        _cQuery += "   	AND ZZP.ZZP_QTELIB	> 0 "
        _cQuery += "   	AND ZZP.ZZP_STATUS 	= 'L' "
	    _nStatus := TCSqlExec(_cQuery)
	    If (_nStatus < 0)
        	MsgStop("TCSQLError() " + TCSQLError(), "Atualizacao Previsao "+_cCodPrev)
            _lRet := .F. 
            Break
	    EndIf
        //apos o Faturamento atualizar tabela ZZN
        XZFAT9ZZNC(_cStatus, _cStatusNew, _cFilPrev, _cCodPrev, _nOper, _aMsg, .T. /*_lMens*/)
    Endif 
End Sequence 
If Select((_cAliasPesq)) <> 0
	(_cAliasPesq)->(DbCloseArea())
	Ferase(_cAliasPesq+GetDBExtension())
Endif 
Return _lRet  

/*
//Efetuar a atualizacao da Previsao apos o cancelamento da Nota  DAC 05/06/2024
 _aPrevisao, { SC6->C6_XFILPVR, ;
              SC6->C6_XCODPVR, ;
              SC6->C6_CLI, ;
              SC6->C6_LOJA, ;
              SC6->C6_PRODUTO, ; 
              SC6->C6_XFABMOD, ;
              SC6->C6_QTDVEN, ;
              SC6->C6_NUM, ;
              SC6->C6_ITEM, ; 
              SC6->C6_PEDCLI,; 
              SC6->(Recno())} )
*/
Static Function XZFAT9CPRV(_aPrevisao)
Local _cChave   := ""       As Character 
Local _cFilPrev := ""       As Character
Local _cCodPrev := ""       As Character
Local _cCodCli  := ""       As Character
Local _cLoja    := ""       As Character
Local _cCodProd := ""       As Character
Local _cFabMod  := ""       As Character
Local _nQtde    := 0        As Numeric
Local _nPos
Local _aRegSC6  := {}       As Array

Begin Sequence 
    //Organizo para cria uma chave e atualizacao para tabela ZPP
	aSort( _aPrevisao , , , { |x,y| x[1]+x[2]+x[3]+x[4]+x[5]+x[6] > y[1]+y[2]+y[3]+y[4]+y[5]+y[6] } )  //para organiar previsao
    //Carrego pois vai ser validado no inico
    For _nPos := 1 To Len(_aPrevisao)   
        If _cChave <> _aPrevisao[_nPos,1]+_aPrevisao[_nPos,2]+_aPrevisao[_nPos,3]+_aPrevisao[_nPos,4]+_aPrevisao[_nPos,5]+_aPrevisao[_nPos,6]
            If !Empty(_cChave)  //primeira vez que efetua a carga nao executar a funcionalidade
                XZFAT9CPV2(_nQtde, _cFilPrev, _cCodPrev, _cCodCli, _cLoja, _cCodProd, _cFabMod, _aRegSC6) //atualizar zzpp
                _nQtde      := 0
                _aRegSC6    := {}
            Endif  
            _cChave     := _aPrevisao[_nPos,1]+_aPrevisao[_nPos,2]+_aPrevisao[_nPos,3]+_aPrevisao[_nPos,4]+_aPrevisao[_nPos,5]+_aPrevisao[_nPos,6]
            _cFilPrev   := _aPrevisao[_nPos,1]
            _cCodPrev   := _aPrevisao[_nPos,2]
            _cCodCli    := _aPrevisao[_nPos,3]
            _cLoja      := _aPrevisao[_nPos,4]
            _cCodProd   := _aPrevisao[_nPos,5]
            _cFabMod    := _aPrevisao[_nPos,6]
        Endif    
        _nQtde  += _aPrevisao[_nPos,7]
        Aadd(_aRegSC6,_aPrevisao[_nPos,11])
    Next 
    //Tem que executar pois o ultimo sai do next sem validar chave
    XZFAT9CPV2(_nQtde, _cFilPrev, _cCodPrev, _cCodCli, _cLoja, _cCodProd, _cFabMod, _aRegSC6) //atualizar zzpp
End Sequence 
Return Nil


//Atualizar tabela ZZP quando do cancelamento DAC 05/06/2024
Static Function XZFAT9CPV2(_nQtde, _cFilPrev, _cCodPrev, _cCodCli, _cLoja, _cCodProd, _cFabMod, _aRegSC6, _lMens ) //atualizar zzpp
Local _cAliasPesq   := GetNextAlias()
Local _lRet         := .T.
Local _nOper        := 2    //Cancelamento
Local _nCancela     := 0
Local _aObs         := {}
Local _cStatus      := "C"  //Status a pesquisar no ZZP nao podera existir CANCELAR
Local _cStatusNew   := "C"  //Status a alterar no ZZN
Local _lDiverge     := .F.
Local _cMens
Local _nPos 
Local _nCount

Default _lMens      := .F.

Begin Sequence 
	BeginSql Alias _cAliasPesq //Define o nome do alias temporario 
        SELECT  ZZP.R_E_C_N_O_ AS NREGZZP 
                , COALESCE(SUM(ZZP.ZZP_QTELIB) OVER (ORDER BY ZZP.ZZP_CODPRV), 0) AS QTDE_LIB
	    FROM %Table:ZZP% ZZP
	    WHERE   ZZP.%notDel%	 
	        AND ZZP.ZZP_FILIAL = %Exp:_cFilPrev%
            AND ZZP.ZZP_CODPRV = %Exp:_cCodPrev% 
            AND ZZP.ZZP_CODCLI = %Exp:_cCodCli%
	        AND ZZP.ZZP_LOJCLI = %Exp:_cLoja%
            AND ZZP.ZZP_CODPRD = %Exp:_cCodProd%
            AND ZZP.ZZP_FABMOD = %Exp:_cFabMod%
            AND ZZP.ZZP_QTELIB > 0
 	EndSql
    (_cAliasPesq)->(DbGotop())
    If  (_cAliasPesq)->(Eof())
        _cMens := "Nao encontrada Tabela ZZP Previsao "+_cFilPrev+"-"+_cCodPrev+", verificar com ADM Sistemas "
        Conout("*** ZFATF019 - XZFAT9CPV2 "+_cMens)
        If _lMens
            ApMsgStop(_cMens, "ZFATF019 - XZFAT9CPV2")
        Endif     
        _lRet :=  .F.    
        Break
    Endif    
    
    If _nQtde <= (_cAliasPesq)->QTDE_LIB  //Limpeza total
        _nCancela := _nQtde
    ElseIf _nQtde > (_cAliasPesq)->QTDE_LIB  //a quantidade calculada foi maior que a quantidade apurada pela funcao de cancelamento teoricamente nao deveria acontecer
        _nCancela := (_cAliasPesq)->QTDE_LIB
        _lDiverge := .T.
    Endif
    _cMens :=   "Cancelamento de Nota, estornando as previsoes para Canceladas em "+DtoC(Date())+" as "+SubsTr(Time(),1,5)+" Usuario "+RetCodUsr()    
    _cMens +=   "Na funcionalidade de Cancelamento de Notas foi cancelado itens da Previsso "+_cFilPrev+"-"+_cCodPrev+" "
    _cMens +=   "Qtde do cancelamento notas "+AllTrim(Str(_nQtde))+", Qtde Previsao cancelada "+AllTrim(Str(_nCancela))+" "
    _cMens +=   If(_lDiverge,"Com divergencia quantidade cancelada maior que a da previsao ","") 
    _cMens +=   "Chave de cancelamento "+_cFilPrev+"|"+ _cCodPrev+"|"+_cCodCli+"|"+_cLoja+"|"+_cCodProd+"|"+_cFabMod+"| "
    _nCount := _nCancela
    While (_cAliasPesq)->(!Eof())
        ZZP->(DbGoto((_cAliasPesq)->NREGZZP))
        If ZZP->( RecLock( "ZZP",.F. ))
            If  ZZP->ZZP_QTELIB >  _nCount 
                ZZP->ZZP_QTELIB -= _nCount   //BAIXO PARCIAL         
                _cMens += "Registro "+AllTrim(Str((_cAliasPesq)->NREGZZP))+" cancelado parcialmente, valor anterior "+AllTrim(Str(ZZP->ZZP_QTELIB))    
            Else //Baixo total 
                ZZP->ZZP_STATUS     := _cStatus  //Cancela total registro
                _cMens += "Registro "+AllTrim(Str((_cAliasPesq)->NREGZZP))+" cancelado total, valor anterior "+AllTrim(Str(ZZP->ZZP_QTELIB))    
            Endif 
            ZZP->ZZP_OBS    := ZZP->ZZP_OBS +CrLf+ Upper(_cMens)
            ZZP->(MsUnlock()) 
        Endif 
        _nCount -= ZZP->ZZP_QTELIB
        //Cancelar ate a qundidade de linhas
        If _nCount <= 0
            Exit 
        Endif     
        (_cAliasPesq)->(DbSkip())
    EndDo

    //Atualizo o SC6 pelo numero de registros do mesmo
    For _nPos := 1 To Len(_aRegSC6)
        SC6->(DbGoto(_aRegSC6[_nPos]))
        If SC6->( RecLock( "SC6",.F. ))
            SC6->C6_XFILPVR  := " "
            SC6->C6_XCODPVR  := " "
            SC6->(MsUnlock())
        Endif 
        _cMens := "Liberado Pedido "+SC6->C6_NUM+" pedido Cliente "+SC6->C6_PEDCLI+"iTEM "+SC6->C6_ITEM+" Produto "+AllTrim(SC6->C6_PRODUTO)+ " "
        _cMens += "Devido cancelamento da Nota Fiscal conforme Previsao "+_cCodPrev+" "
        Aadd(_aObs, _cMens)
    Next
End Sequence
If Select((_cAliasPesq)) <> 0
	(_cAliasPesq)->(DbCloseArea())
	Ferase(_cAliasPesq+GetDBExtension())
Endif 
//Chamar funcionalidade para verificar se encerrara aPrevisao ZZN
XZFAT9ZZNC(_cStatus, _cStatusNew, _cFilPrev, _cCodPrev, _nOper, _aObs, _lMens)
Return _lRet


//Funcao para verificar os Status ZZP se estao finalizados e atualizar ZZN
//apos o Faturamento atualizar tabela ZZN
//apos o cancelamento de nota atualizar tabela ZZN
//_nOper : 1=Faturamento, 2= Cancelamento de Nota, 3=Devolucao de Nota
Static Function XZFAT9ZZNC( _cStatus, _cStatusNew, _cFilPrev,_cCodPrev, _nOper, _aObs, _lMens )
Local _cAliasPesq   := GetNextAlias()
Local _lRet         := .T.
Local _lAtualiza    := .T.
Local _cObs
Local _cOper
Local _nPos

Default _lMens      := .F.
Default _nOper      := 0
Default _aObs       := {}
Default _cStatus    := ""
Default _cStatusNew := ""

Begin Sequence
    If Empty(_cStatus) .Or. Empty(_cStatusNew) .Or. _nOper == 0
        _cMens := "Problemas encontrados nos parametros para atualizar Previsao "+_cFilPrev+"-"+_cCodPrev+", verificar com ADM Sistemas "
        Conout("*** ZFATF019 - XZFAT9ZZNC "+_cMens)
        If _lMens
            ApMsgStop(_cMens, "ZFATF019 - XZFAT9ZZNC")
        Endif     
        _lRet :=  .F.    
        Break
    Endif
	BeginSql Alias _cAliasPesq //Define o nome do alias temporario 
        %NoParser%
        WITH PREVSQL AS (   SELECT COALESCE(COUNT(ZZP.ZZP_STATUS),0) AS NTOTZZP
		                    FROM %Table:ZZP% ZZP
		                    WHERE   ZZP.%notDel%	 
			                    AND ZZP.ZZP_FILIAL = %Exp:_cFilPrev%
			                    AND ZZP.ZZP_CODPRV = %Exp:_cCodPrev% 
		                        AND ZZP.ZZP_STATUS <> %Exp:_cStatus%
		                )
        SELECT  PREVSQL.NTOTZZP
                , ZZN.R_E_C_N_O_ AS NREGZZN
        FROM    PREVSQL
                , %Table:ZZN% ZZN   
        WHERE   ZZN.%notDel% 
            AND ZZN.ZZN_FILIAL 	= %Exp:_cFilPrev%
			AND ZZN.ZZN_CODPRV  = %Exp:_cCodPrev%
	EndSql
    (_cAliasPesq)->(DbGotop())
    If  (_cAliasPesq)->(Eof())
        _cMens := "Nao encontrada Tabela ZZN Previsao "+_cFilPrev+"-"+_cCodPrev+", verificar com ADM Sistemas "
        Conout("*** ZFATF019 - XZFAT9ZZNC "+_cMens)
        If _lMens
            ApMsgStop(_cMens, "ZFATF019 - XZFAT9ZZNC")
        Endif     
        _lRet :=  .F.    
        Break
    Endif    
    //Se atuualizou todo  o ZPP ira retornar zerado posso gravar como Faturado
    If  (_cAliasPesq)->NTOTZZP > 0
        _lAtualiza := .F.  
    Endif 
    //posicionar 
    ZZN->(DbGoto((_cAliasPesq)->NREGZZN))
     //Preparo as mensagens obs caso seja enviado para Gravar
    _cObs := ""
    If Len(_aObs) > 0
        For _nPos := 1 To Len(_aObs)
            _cObs += CrLf + Upper(AllTrim(_aObs[_nPos])) 
        Next _nPos
    Endif 
    //Informar o processo
    _cOper := ""
    If _nOper == 1
        _cOper := "Faturamento"
    ElseIf _nOper == 2
        _cOper := "Cancelamento"
    ElseIf _nOper == 3
        _cOper := "Devolucao/Cancelamento"
    Endif
    If !Empty( _cOper )
        _cOper += " realizado em "+DtoC(Date())+" as "+Substr(time(),1,5)+" Usuario "+RetCodUsr()   
        _cObs := _cOper +CrLf+ _cObs
    Endif 
    //Caso nao conseguiu finalizar
    If !_lAtualiza
        _cOper := "Nao foi finalizado Processo existem registros na tabela item Previsao (ZZP) em aberto"
        _cObs := _cOper +CrLf+ _cObs
    Endif

    If !RecLock("ZZN",.F.) 
        _lRet   := .F.
        Break 
    Endif
    If !Empty(_cObs)
        ZZN->ZZN_OBS    := AllTrim(ZZN->ZZN_OBS) +CrLf+  Upper(_cObs)
    Endif
    //somente finalizar se atualiza esta ok
    If _lAtualiza 
        ZZN->ZZN_STATUS      := _cStatusNew
    Endif    
    ZZN->(MsUnlock())
End Sequence
If Select((_cAliasPesq)) <> 0
	(_cAliasPesq)->(DbCloseArea())
	Ferase(_cAliasPesq+GetDBExtension())
Endif 
Return _lRet
 

/*
=====================================================================================
Programa.:              XZFT9VRK
Autor....:              CAOA - Projeto Implementação Montadora
Data.....:              
Descricao / Objetivo:   Grava o pedido
Doc. Origem:            
Solicitante:            
Uso......:              
Obs......:
=====================================================================================
*/
User Function ZFT19VRK(  aCpoVRJ, aCpoVRK )
Local _lRet          	:= .T.
Local _aArea         	:= GetArea()
Local _aRotAnt 			:= Nil //aRotina
Local aErro				:= {}
Local cErro				:= ""
Local cBkpFunName 		:= FunName()
Local nBkpModulo  		:= nModulo

Private _oModel      
Private _oModelVRK
Private aRotina         := {}
Private aHeader         := {}
Private aCols           := {}
Private N               := 1
Private BREFRESH        := { || .T. }
Private ASAIDACONSOLE   := {}
Private lMsHelpAuto     := .T.
Private lMsErroAuto     := .F.

SetFunName('VEIA060')
nModulo := 11

_oModel  	:= FWLoadModel('VEIA060')
aRotina 	:= FWLoadMenuDef('VEIA060')

Begin Transaction 
	FWMVCRotAuto(_oModel				,; //Model
				"VRJ"					,; //Alias
				MODEL_OPERATION_INSERT	,; //Operacao
				{{'MODEL_VRJ', aCpoVRJ},;
				 {"MODEL_VRK", aCpoVRK}})
	If lMsErroAuto .And. Upper(Alltrim(VRJ->VRJ_PEDCOM)) != Upper(Alltrim(aCpoVRJ[2][2]))
		aErro   := _oModel:GetErrorMessage()
		cErro +=  "Id do formulario de origem:" + ' [' + AllToChar( aErro[1]  ) + ']'+CRLF 
		cErro +=  "Id do campo de origem:     " + ' [' + AllToChar( aErro[2]  ) + ']'+CRLF
		cErro +=  "Id do formulario de erro:  " + ' [' + AllToChar( aErro[3]  ) + ']'+CRLF
		cErro +=  "Id do campo de erro:       " + ' [' + AllToChar( aErro[4]  ) + ']'+CRLF
		cErro +=  "Id do erro:                " + ' [' + AllToChar( aErro[5]  ) + ']'+CRLF
		cErro +=  "Mensagem do erro:          " + ' [' + AllToChar( aErro[6]  ) + ']'+CRLF
		cErro +=  "Mensagem da solucao:       " + ' [' + AllToChar( aErro[7]  ) + ']'+CRLF
		cErro +=  "Valor atribuido:           " + ' [' + AllToChar( aErro[8]  ) + ']'+CRLF
		cErro +=  "Valor anterior:            " + ' [' + AllToChar( aErro[9]  ) + ']'+CRLF
		lRet := .F.
       _cMens := "Problemas na gravaçao Ped Veiculo  ZTF30VRKGR: " +AllToChar( aErro[6])+ " , verificar com ADM Sistemas"
		U_ZRETMsgJson("erropad",_cMens)
        _lRet := .F.
	EndIf
	_oModel:DeActivate()

End Transaction
SetFunName(cBkpFunName)
nModulo	:= nBkpModulo

RestArea(_aArea)
aRotina 	:= _aRotAnt
//_lRet 		:= !lMsErroAuto
Return _lRet


//Recalcular valores DAC***
Function U_ZFT19OTV( _cAlias, _cCampo, _xConteudo, _cOper, _cTes, _nPrcTab, _nValMov, _lAtualiza, _aMsg )
Local _cCodCli      := ""           As Character
Local _cLoja        := ""           As Character
Local _cCodMar      := ""           As Character
Local _cModVei      := ""           As Character
Local _cSegMod      := ""           As Character
Local _lRet         := .F.          As Logical
Local _lCalMov      := .F.          As Logical
Local _lJob         := IsBlind()    As Logical
Local _nValTab      := 0            As Numeric     
Local _nPos                         As Numeric  

Default _lFatura    := .F.      //As Logical 
Default _cOper      := ""       //As Character
Default _cTes       := ""       //As Character
Default _nPrcTab    := 0        //As Numeric
Default _nValMov    := 0        //As Numeric
Default _lAtualiza  := .F. 
Default _aMsg       := {}       //    As Array

Private aHeader     := {}       As Array
Private aCols       := {}       As Array

Begin Sequence 
    //caso necessite reposicionar SC5
    SC5->(DbSetOrder(1))
    If SC5->C5_NUM <> (_cAlias)->C6_NUM
        If !SC5->(MsSeek(FWxFilial("SC5")+(_cAlias)->C6_NUM))
            AAdd(_aMsg, "Existe um problema, verificar com ADM Sistemas SC5")
            Break
        Endif 
    Endif 
    _cCodCli    := SC5->C5_CLIENTE 
    _cLoja      := SC5->C5_LOJACLI
    _cTes       := If(Upper(Alltrim(_cCampo)) $ "C6_TES" , _xConteudo, (_cAlias)->C6_TES )
    SC6->(DbSetOrder(1)) ; SC6->(MsSeek(FWxFilial("SC6")+(_cAlias)->C6_NUM+(_cAlias)->C6_ITEM))

    aHeader := {}
    aHeader := aClone(aHeaderAux)
    aCols   := {{}}
    For _nPos := 1 to Len(aHeader)
        //aadd(aCols[1],(cCabAlias)->&(aHeader[nX,1]) )
        aadd(aCols[1],(cCabAlias)->(FieldGet(FieldPos(aHeader[_nPos,1]))) )
    Next _nPos
    Aadd(aCols[1],.T. )
    N := 1

    If Upper(Alltrim(_cCampo)) == "C6_OPER"
        _cOper   := _xConteudo 
        If !ExistCpo("SX5","DJ"+_cOper)
            AAdd(_aMsg, "Não localizado operação "+_cOper+" na tabela DJ(SX5)")
            Break
        Endif     
        //Dbselectarea("SC5")
        _cTes := ""
        _cTes := SC5->(MaTesInt(2,_cOper, SC5->C5_CLIENTE, SC5->C5_LOJACLI,"C", SC6->C6_PRODUTO))
        If Empty(_cTes)
            AAdd(_aMsg, "Nao foi encontrado TES para o tipo de operacao "+_cOper+" informado. Pedido "+SC5->C5_NUM+" nao sera alterado.")
            Break
       Endif 
        (_cAlias)->(RecLock(_cAlias),.F.)
        (_cAlias)->C6_OPER := _cOper
        (_cAlias)->C6_TES  := _cTes
        (_cAlias)->(MsUnLock())
    Endif 
    
    //Neste ponto TES tem que estar preenchida
    If Empty(_cTes)
        FWAlertWarning(,"ATENÇÃO")
        AAdd(_aMsg, "Nao foi encontrado TES "+_cTes+" para o tipo de operacao "+_cOper+" informado. Pedido nao sera alterado.")
        Break
    Endif 
    If !SF4->(MsSeek(FWxFilial("SF4") + _cTes ))
        AAdd(_aMsg, "Nao foi encontrado TES "+_cTes+" para o tipo de operacao "+_cOper+" no cadastro de TES. Pedido nao sera alterado.")
        Break
    Endif

    _nPrcTab := If(Upper(Alltrim(_cCampo)) $ "C6_XVLRPRD" , _xConteudo, _nPrcTab )
    (_cAlias)->(RecLock(_cAlias),.F.)
    (_cAlias)->C6_XVLRPRD := _nPrcTab
    (_cAlias)->(MsUnLock())
    _nValPre := If(Upper(Alltrim(_cCampo)) $ "C6_XVLRPRD" , _xConteudo, (_cAlias)->C6_XVLRPRD )

    If Upper(Alltrim(_cCampo)) $ "C6_TES|C6_OPER"
        _cCodMar    := (_cAlias)->C6_XCODMAR
        _cModVei    := (_cAlias)->C6_XMODVEI
        _cSegMod    := (_cAlias)->C6_XSEGMOD
        _nValTab    := (_cAlias)->C6_XPRCTAB
        _nValMov    := _nPrcTab
        _lCalMov    := Upper(Alltrim(_cCampo)) == "C6_XVLRMVT"         //ReadVar() == "C6_XVLRMVT"
        if !_lCalMov 
            VlrPret(_cCodMar, _cModVei, _cSegMod, @_nValTab, @_nValPre, @_nValMov, _cAlias,;
            _lCalMov, Upper(Alltrim(_cCampo)), (_cAlias)->C6_OPER, (_cAlias)->C6_NUM )
        Else
            AtuMOv(@_nValMov)
        Endif
        /*
        If _lAtualiza
            //nValPre :=  (_cAlias)->C6_XPRCTAB
            (_cAlias)->(reclock(_cAlias,.f.))
            (_cAlias)->C6_XPRCTAB   := _nValTab
            (_cAlias)->C6_XVLRPRD   := _nValMov //_nValPre
            (_cAlias)->C6_XVLRMVT   := _nValMov
            (_cAlias)->(MsUnlock())
        Endif
        */ 
    EndIf
    _lRet := .T. 
End Sequence

If Len(_aMsg) > 0
    For _nPos := 1 To Len(_aMsg)
        If !_lJob 
            FWAlertError(_aMsg[_nPos],"ZFT19OTV")
        Endif 
        U_ZGenConOut( _aMsg[_nPos], "ZFT19OTV")
    Next 
Endif
Return _lRet    


//Funcionalidade reponsavel por validar id e retornar o mesmo para montagem SQL
Static Function ZRSQLIDVRK(_xIdItem, _cAlias)
Local _cRet := ""

Default _xIdItem := ""
Default _cAlias  := "VRK"
    If !Empty(_xIdItem)
		If ValType(VRK->VRK_XID) == "N" 
			cQuery += "     AND "+AllTrim(_cAlias)+".VRK_XID  = " + _xIdItem
		Else 
			cQuery += "     AND "+AllTrim(_cAlias)+".VRK_XID  = '" + _xIdItem +"' "
		Endif
    Endif     
Return _cRet     

//Cabecalho
/*
//-------------------------------------------------------------------
    Calcula do Cabecalho do Documento
    MaFisRet( ,<cParametro>)

 Os Parametros Abaixo deve estar entre ' ou " pois tem que ser passado
 como caracter.   
// -------------------------------------------------------------------
// Campos utilizados para retorno dos impostos calculado Cabecalho
// -------------------------------------------------------------------
NF_TIPONF               //Tipo : N , I , C , P
NF_OPERNF               //E-Entrada | S Â– Saida
NF_CLIFOR               //C-Cliente | F Â– Fornecedor
NF_TPCLIFOR             //Tipo do destinatario R,F,S,X
NF_LINSCR               //Indica se o destino possui inscricao estadual
NF_GRPCLI               //Grupo de Tributacao
NF_UFDEST               //UF do Destinatario
NF_UFORIGEM             //UF de Origem
NF_DESCONTO             //Valor Total do Deconto
NF_FRETE                //Valor Total do Frete
NF_DESPESA              //Valor Total das Despesas Acessorias
NF_SEGURO               //Valor Total do Seguro
NF_AUTONOMO             //Valor Total do Frete Autonomo
NF_ICMS                 //Array contendo os valores de ICMS
NF_BASEICM              //Valor da Base de ICMS
NF_VALICM               //Valor do ICMS Normal
NF_BASESOL              //Base do ICMS Solidario
NF_VALSOL               //Valor do ICMS Solidario
NF_BICMORI              //Base do ICMS Original
NF_VALCMP               //Valor do Icms Complementar
NF_BASEICA              //Base do ICMS sobre o Frete Autonomo
NF_VALICA               //Valor do ICMS sobre o Frete Autonomo
NF_IPI                  //Array contendo os valores de IPI
NF_BASEIPI              //Valor da Base do IPI
NF_VALIPI               //Valor do IPI
NF_BIPIORI              //Valor da Base Original do IPI
NF_TOTAL                //Valor Total da NF
NF_VALMERC              //Total de Mercadorias
NF_FUNRURAL             //Valor Total do FunRural
NF_CODCLIFOR            //Codigo do Cliente/Fornecedor
NF_LOJA                 //Loja do Cliente/Fornecedor
NF_LIVRO                //Array contendo o Demonstrativo Fiscal
NF_ISS                  //Array contendo os Valores de ISS
NF_BASEISS              //Base de Calculo do ISS
NF_VALISS               //Valor do ISS
NF_IR                   //Array contendo os valores do Imposto de renda
NF_BASEIRR              //Base do Imposto de Renda do item
NF_VALIRR               //Valor do IR do item
NF_INSS                 //Array contendo os valores de INSS
NF_BASEINS              //Base de calculo do INSS
NF_VALINS               //Valor do INSS do item
NF_NATUREZA             //Codigo da natureza a ser gravado nos titulos do ?Financeiro.
NF_VALEMB               //Valor da Embalagem
NF_RESERV1              //Array contendo as Bases de Impostos ( ?Argentina,Chile,Etc)
NF_RESERV2              //Array contendo os valores de Impostos ( ?Argentina,Chile,Etc)
NF_IMPOSTOS             //Array contendo todos os impostos calculados na banks with coinstar Coinstar Money Transfer, BURKINA FASO, BOBO DIOULASSO funcao ?Fiscal com quebra por impostos+aliquotas
IMP_COD                 //Codigo do imposto no ArrayNF_IMPOSTOS
IMP_DESC                //Descricao do imposto no Array NF_IMPOSTOS
IMP_BASE                //Base de Calculo do Imposto no Array NF_IMPOSTOS
IMP_ALIQ                //Aliquota de calculo do imposto
IMP_VAL                 //Valor do Imposto no Array NF_IMPOSTOS
IMP_NOME                //Nome de referencia aos Impostos do cabecalho
NF_BASEDUP              //Base de calculo das duplicatas geradas no financeiro
NF_RELIMP               //Array contendo a relacao de impostos que podem ser ?alterados
NF_IMPOSTOS2            //Array contendo todos os impostos calculados na funcao ?Fiscal com quebras por impostos
NF_DESCZF               //Valor Total do desconto da Zona Franca
NF_SUFRAMA              // Indica se o Cliente pertence a SUFRAMA
NF_BASEIMP              //Array contendo as Bases de Impostos Variaveis
NF_BASEIV1              //Base de Impostos Variaveis 1
NF_BASEIV2              //Base de Impostos Variaveis 2
NF_BASEIV3              //Base de Impostos Variaveis 3
NF_BASEIV4              //Base de Impostos Variaveis 4
NF_BASEIV5              //Base de Impostos Variaveis 5
NF_BASEIV6              //Base de Impostos Variaveis 6
NF_BASEIV7              //Base de Impostos Variaveis 7
NF_BASEIV8              //Base de Impostos Variaveis 8
NF_BASEIV9              //Base de Impostos Variaveis 9
NF_VALIMP               //Array contendo os valores de Impostos ?Agentina/Chile/Etc.
NF_VALIV1               //Valor do Imposto Variavel 1
NF_VALIV2               //Valor do Imposto Variavel 2
NF_VALIV3               //Valor do Imposto Variavel 3
NF_VALIV4               //Valor do Imposto Variavel 4
NF_VALIV5               //Valor do Imposto Variavel 5
NF_VALIV6               //Valor do Imposto Variavel 6
NF_VALIV7               //Valor do Imposto Variavel 7
NF_VALIV8               //Valor do Imposto Variavel 8
NF_VALIV9               //Valor do Imposto Variavel 96
NF_TPCOMP               //Tipo de complemento Â– F Frete , D Despesa Imp.
NF_INSIMP               //Flag de Controle : Indica se podera inserir Impostos ?no Rodape.
NF_PESO                 //Peso Total das mercadorias da NF
NF_ICMFRETE             //Valor do ICMS relativo ao frete
NF_BSFRETE              //Base do ICMS relativo ao frete
NF_BASECOF              //Base de calculo do COFINS
NF_VALCOF               //Valor do COFINS
NF_BASECSL              //Base de calculo do CSLL
NF_VALCSL               //Valor do CSLL
NF_BASEPIS              //Base de calculo do PIS
NF_VALPIS               //Valor do PIS
NF_ROTINA               //Nome da rotina que esta utilizando a funcao
NF_AUXACUM              //Campo auxiliar para acumulacao no calculo de impostos
NF_ALIQIR               //Aliquota de IRF do Cliente
NF_VNAGREG              //Valor da Mercadoria nao agregada.

*/
/*
//-------------------------------------------------------------------
Calcula dos Itens 

MaFisRet(< n > , <cParametro>)
n          --> Numerico, numero da Linha do Item 
cParametro --> Caracter, Parametros Abaixo
*Observacao: para alguns parametros deve ter as variaveis aCols e Aheader
             declarada como Private e preenchida simulando a Grid dos itens
// -------------------------------------------------------------------
// Campos utilizados para retorno dos impostos calculado
// -------------------------------------------------------------------
IT_GRPTRIB				//Grupo de Tributacao
IT_EXCECAO				//Array da EXCECAO Fiscal
IT_ALIQICM				//Aliquota de ICMS
IT_ICMS					//Array contendo os valores de ICMS
IT_BASEICM				//Valor da Base de ICMS
IT_VALICM				//Valor do ICMS Normal
IT_BASESOL				//Base do ICMS Solidario
IT_ALIQSOL				//Aliquota do ICMS Solidario
IT_VALSOL				//Valor do ICMS Solidario
IT_MARGEM				//Margem de lucro para calculo da Base do ICMS Sol.
IT_BICMORI				//Valor original da Base de ICMS
IT_ALIQCMP				//Aliquota para calculo do ICMS Complementar
IT_VALCMP				//Valor do ICMS Complementar do item
IT_BASEICA				//Base do ICMS sobre o frete autonomo
IT_VALICA				//Valor do ICMS sobre o frete autonomo
IT_DEDICM				//Valor do ICMS a ser deduzido
IT_VLCSOL				//Valor do ICMS Solidario calculado sem o credito aplicado
IT_PAUTIC				//Valor da Pauta do ICMS Proprio
IT_PAUTST				//Valor da Pauta do ICMS-ST
IT_PREDIC				//%Reducao da Base do ICMS
IT_PREDST				//%Reducao da Base do ICMS-ST
IT_MVACMP				//Margem do complementar
IT_PREDCMP				//%Reducao da Base do ICMS-CMP
IT_ALIQIPI				//Aliquota de IPI
IT_IPI					//Array contendo os valores de IPI
IT_BASEIPI				//Valor da Base do IPI
IT_VALIPI				//Valor do IPI
IT_BIPIORI				//Valor da Base Original do IPI
IT_PREDIPI				//%Reducao da Base do IPI
IT_PAUTIPI				//Valor da Pauta do IPI
IT_NFORI				//Numero da NF Original
IT_SERORI				//Serie da NF Original
IT_RECORI				//RecNo da NF Original (SD1/SD2)
IT_DESCONTO				//Valor do Desconto
IT_FRETE				//Valor do Frete
IT_DESPESA				//Valor das Despesas Acessorias
IT_SEGURO				//Valor do Seguro
IT_AUTONOMO				//Valor do Frete Autonomo
IT_VALMERC				//Valor da mercadoria
IT_PRODUTO				//Codigo do Produto
IT_TES					//Codigo da TES
IT_TOTAL				//Valor Total do Item
IT_CF					//Codigo Fiscal de Operacao
IT_FUNRURAL				//Aliquota para calculo do Funrural
IT_PERFUN				//Valor do Funrural do item
IT_DELETED				//Flag de controle para itens deletados
IT_LIVRO				//Array contendo o Demonstrativo Fiscal do Item
IT_ISS					//Array contendo os valores de ISS
IT_ALIQISS				//Aliquota de ISS do item
IT_BASEISS				//Base de Calculo do ISS
IT_VALISS				//Valor do ISS do item
IT_CODISS				//Codigo do ISS
IT_CALCISS				//Flag de controle para calculo do ISS
IT_RATEIOISS			//Flag de controle para calculo do ISS
IT_CFPS					//Codigo Fiscal de Prestacao de Servico
IT_PREDISS				//Reducao da base de calculo do ISS
IT_VALISORI				//Valor do ISS do item sem aplicar o arredondamento
IT_IR					//Array contendo os valores do Imposto de renda
IT_BASEIRR				//Base do Imposto de Renda do item
IT_REDIR				//Percentual de Reducao da Base de calculo do IR
IT_ALIQIRR				//Aliquota de Calculo do IR do Item
IT_VALIRR				//Valor do IR do Item
IT_INSS					//Array contendo os valores de INSS
IT_BASEINS				//Base de calculo do INSS
IT_REDINSS				//Percentual de Reducao da Base de Calculo do INSS
IT_ALIQINS				//Aliquota de Calculo do INSS
IT_VALINS				//Valor do INSS
IT_ACINSS				//Acumulo INSS
IT_VALEMB				//Valor da embalagem
IT_BASEIMP				//Array contendo as Bases de Impostos Variaveis
IT_BASEIV1				//Base de Impostos Variaveis 1
IT_BASEIV2				//Base de Impostos Variaveis 2
IT_BASEIV3				//Base de Impostos Variaveis 3
IT_BASEIV4				//Base de Impostos Variaveis 4
IT_BASEIV5				//Base de Impostos Variaveis 5
IT_BASEIV6				//Base de Impostos Variaveis 6
IT_BASEIV7				//Base de Impostos Variaveis 7
IT_BASEIV8				//Base de Impostos Variaveis 8
IT_BASEIV9				//Base de Impostos Variaveis 9
IT_ALIQIMP				//Array contendo as Aliquotas de Impostos Variaveis
IT_ALIQIV1				//Aliquota de Impostos Variaveis 1
IT_ALIQIV2				//Aliquota de Impostos Variaveis 2
IT_ALIQIV3				//Aliquota de Impostos Variaveis 3
IT_ALIQIV4				//Aliquota de Impostos Variaveis 4
IT_ALIQIV5				//Aliquota de Impostos Variaveis 5
IT_ALIQIV6				//Aliquota de Impostos Variaveis 6
IT_ALIQIV7				//Aliquota de Impostos Variaveis 7
IT_ALIQIV8				//Aliquota de Impostos Variaveis 8
IT_ALIQIV9				//Aliquota de Impostos Variaveis 9
IT_VALIMP				//Array contendo os valores de Impostos Agentina/Chile/Etc.
IT_VALIV1				//Valor do Imposto Variavel 1
IT_VALIV2				//Valor do Imposto Variavel 2
IT_VALIV3				//Valor do Imposto Variavel 3
IT_VALIV4				//Valor do Imposto Variavel 4
IT_VALIV5				//Valor do Imposto Variavel 5
IT_VALIV6				//Valor do Imposto Variavel 6
IT_VALIV7				//Valor do Imposto Variavel 7
IT_VALIV8				//Valor do Imposto Variavel 8
IT_VALIV9				//Valor do Imposto Variavel 9
IT_BASEDUP				//Base das duplicatas geradas no financeiro
IT_DESCZF				//Valor do desconto da Zona Franca do item
IT_DESCIV				//Array contendo a descricao dos Impostos Variaveis
IT_DESCIV1				//Array contendo a Descricao dos IV 1
IT_DESCIV2				//Array contendo a Descricao dos IV 2
IT_DESCIV3				//Array contendo a Descricao dos IV 3
IT_DESCIV4				//Array contendo a Descricao dos IV 4
IT_DESCIV5				//Array contendo a Descricao dos IV 5
IT_DESCIV6				//Array contendo a Descricao dos IV 6
IT_DESCIV7				//Array contendo a Descricao dos IV 7
IT_DESCIV8				//Array contendo a Descricao dos IV 8
IT_DESCIV9				//Array contendo a Descricao dos IV 9
IT_QUANT				//Quantidade do Item
IT_PRCUNI				//Preco Unitario do Item
IT_VIPIBICM				//Valor do IPI Incidente na Base de ICMS
IT_PESO					//Peso da mercadoria do item
IT_ICMFRETE				//Valor do ICMS Relativo ao Frete
IT_BSFRETE				//Base do ICMS Relativo ao Frete
IT_BASECOF				//Base de calculo do COFINS
IT_ALIQCOF				//Aliquota de calculo do COFINS
IT_VALCOF				//Valor do COFINS
IT_BASECSL				//Base de calculo do CSLL
IT_ALIQCSL				//Aliquota de calculo do CSLL
IT_VALCSL				//Valor do CSLL
IT_BASEPIS				//Base de calculo do PIS
IT_ALIQPIS				//Aliquota de calculo do PIS
IT_VALPIS				//Valor do PIS
IT_RECNOSB1				//RecNo do SB1
IT_RECNOSF4				//RecNo do SF4
IT_VNAGREG				//Valor da Mercadoria nao agregada.
IT_TIPONF				//Tipo da nota fiscal
IT_REMITO				//Remito
IT_BASEPS2				//Base de calculo do PIS 2
IT_ALIQPS2				//Aliquota de calculo do PIS 2
IT_VALPS2				//Valor do PIS 2
IT_BASECF2				//Base de calculo do COFINS 2
IT_ALIQCF2				//Aliquota de calculo do COFINS 2
IT_VALCF2				//Valor do COFINS 2
IT_ABVLINSS				//Abatimento da base do INSS em valor 
IT_ABVLISS				//Abatimento da base do ISS em valor 
IT_REDISS				//Percentual de reducao de base do ISS ( opcional, utilizar normalmente TS_BASEISS ) 
IT_ICMSDIF				//Valor do ICMS diferido
IT_DESCZFPIS			//Desconto do PIS
IT_DESCZFCOF			//Desconto do Cofins
IT_BASEAFRMM			//Base de calculo do AFRMM ( Item )
IT_ALIQAFRMM			//Aliquota de calculo do AFRMM ( Item )
IT_VALAFRMM				//Valor do AFRMM ( Item )
IT_PIS252				//Decreto 252 de 15/06/2005 - PIS no item para retencao aquisicao a aquisicao - sem considerar R# 5.000,00 da Lei 10925
IT_COF252				//Decreto 252 de 15/06/2005 - COFINS no item para retencao aquisicao a aquisicao - sem considerar R# 5.000,00 da Lei 10925
IT_CRDZFM				//Credito Presumido - Zona Franca de Manaus
IT_CNAE					//Codigo da Atividade Economica da Prestacao de Servicos
IT_ITEM					//Numero Item
IT_SEST					//Array contendo os valores do SEST
IT_BASESES				//Base de calculo do SEST
IT_ALIQSES				//Aliquota de calculo do SEST
IT_VALSES				//Valor do INSS
IT_BASEPS3				//Base de calculo do PIS Subst. Tributaria
IT_ALIQPS3				//Aliquota de calculo do PIS Subst. Tributaria
IT_VALPS3				//Valor do PIS Subst. Tributaria
IT_BASECF3				//Base de calculo da COFINS Subst. Tributaria
IT_ALIQCF3				//Aliquota de calculo da COFINS Subst. Tributaria
IT_VALCF3				//Valor da COFINS Subst. Tributaria
IT_VLR_FRT				//Valor do Frete de Pauta
IT_BASEFET				//Base do Fethab   
IT_ALIQFET				//Aliquota do Fethab
IT_VALFET				//Valor do Fethab   
IT_ABSCINS				//Abatimento do Valor do INSS em Valor - SubContratada
IT_SPED					//SPED
IT_ABMATISS				//Abatimento da base do ISS em valor referente a material utilizado 
IT_RGESPST				//Indica se a operacao, mesmo sem calculo de ICMS ST, faz parte do Regime Especial de Substituicao Tributaria
IT_PRFDSUL				//Percentual de UFERMS para o calculo do Fundersul - Mato Grosso do Sul
IT_UFERMS				//Valor da UFERMS para o calculo do Fundersul - Mato Grosso do Sul
IT_VALFDS				//Valor do Fundersul - Mato Grosso do Sul
IT_ESTCRED				//Valor do Estorno de Credito/Debito
IT_CODIF				//Codigo de autorizacao CODIF - Combustiveis
IT_BASETST				//Base do ICMS de transporte Substituicao Tributaria
IT_ALIQTST				//Aliquota do ICMS de transporte Substituicao Tributaria
IT_VALTST				//Valor do ICMS de transporte Substituicao Tributaria
IT_CRPRSIM				//Valor Credito Presumido Simples Nacional - SC, nas aquisicoes de fornecedores que se enquadram no simples
IT_VALANTI				//Valor Antecipacao ICMS                       
IT_DESNTRB				//Despesas Acessorias nao tributadas - Portugal
IT_TARA					//Tara - despesas com embalagem do transporte - Portugal
IT_PROVENT				//Provincia de entrega
IT_VALFECP				//Valor do FECP
IT_VFECPST				//Valor do FECP ST
IT_ALIQFECP				//Aliquota FECP
IT_CRPRESC				//Credito Presumido SC 
IT_DESCPRO				//Valor do desconto total proporcionalizado
IT_ANFORI2				//IVA Ajustado
IT_UFORI				//UF Original da Nota de Entrada para o calculo do IVA Ajustado( Opcional )
IT_ALQORI				//Aliquota Original da Nota de Entrada para o calculo do IVA Ajustado ( Opcional )
IT_PROPOR				//Quantidade proporcional na venda para o calculo do IVA Ajustado( Opcional )
IT_ALQPROR				//Aliquota proporcional na venda para o calculo do IVA Ajustado( Opcional )
IT_ANFII				//Array contendo os valores do Imposto de Importacao
IT_ALIQII				//Aliquota do Imposto de Importacao
IT_VALII				//Valor do Imposto de Importacao (Digitado direto na Nota Fiscal)
IT_PAUTPIS				//Valor da Pauta do PIS
IT_PAUTCOF				//Valor da Pauta do Cofins
IT_ALIQDIF				//Aliquota interna do estado para calculo do Diferencial de aliquota do Simples Nacional
IT_CLASFIS				//Valor do Imposto de Importacao (Digitado direto na Nota Fiscal)
IT_VLRISC				//Valor do imposto ISC (Localizado Peru) por unidade  "PER"
IT_CRPREPE				//Credito Presumido - Art. 6 Decreto  n28.247
IT_CRPREMG				//Credito Presumido MG 
IT_SLDDEP				//Valor de desconto de depedendente fornecedor
*/



/*/{Protheus.doc} fLibSB2
Valida se o registro SB2 do produto esta disponi­vel para alteracao.
@type function
@version 1.00
@author felizardo.luiz
@since 15/09/2025
@param cProd, character, Codigo do Produto
@param cLocal, character, Codigo do Armazem
@return logical, True - Liberado para atualizacao
                 False - Bloqueado por outro processso
/*/
Static Function fLibSB2(cProd, cLocal)

    Local   nTentaB2  := 0
    Local   nLimTenta := SuperGetMV("CA_VEILB2", .F., 4) //Pari¢metro para definir o limite de tentativas
    Local   lSB2Lib   := .F.

    Default cProd     := CriaVar("B2_COD"  )
    Default cLocal    := CriaVar("B2_LOCAL")

    SB2->(DBSetOrder(1)) //B2_FILIAL+B2_COD+B2_LOCAL
    If !(SB2->(MsSeek(FWxFilial("SB2") + cProd + cLocal)))
        Return .T.
    EndIf

    While nTentaB2 < nLimTenta

        If RecLocK("SB2", .F.)
            SB2->(MsUnLock())
            lSB2Lib := .T.
            Exit
        EndIf

        Sleep(500)

        nTentaB2++
    End
Return lSB2Lib

/*/{Protheus.doc} fMkSQLFil
Cria um filtro SQL para ser utilizado em consultas com BETWEEN
@type function
@version 1.00
@author felizardo.luiz
@since 07/10/2025
@param cCampo, character, Campo que sera filtrado
@param cValor1, character, Valor 1
@param cValor2, character, Valor 2
@return variant, Filtro SQL
/*/
Static Function fMkSQLFil(cCampo, cValor1, cValor2)
    Local cSQL := ""
    
    If !Empty(cValor1) .And. !Empty(cValor2)
        If cValor1 = cValor2
            cSQL := " AND " + cCampo + " = '" + cValor1 + "' "
        Else
            cSQL := " AND " + cCampo + " BETWEEN '" + cValor1 + "' AND '" + cValor2 + "' "
        EndIf
    ElseIf !Empty(cValor1) .And. Empty(cValor2)
        cSQL := " AND " + cCampo + " >= '" + cValor1 + "' "
    ElseIf Empty(cValor1) .And. !Empty(cValor2)
        If AllTrim(cValor2) != Replicate("Z", Len(AllTrim(cValor2)))
            cSQL := " AND " + cCampo + " <= '" + cValor2 + "' "
        EndIf        
    EndIf

Return cSQL
