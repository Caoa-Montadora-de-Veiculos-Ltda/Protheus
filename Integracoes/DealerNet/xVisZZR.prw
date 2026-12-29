#Include "TOTVS.ch"
#INCLUDE "FWMVCDEF.CH"
#INCLUDE "TOPCONN.CH"
#INCLUDE "PROTHEUS.CH"

/*/{Protheus.doc} xVisZZR
			
@type 		User Function
@author 	TOTVS
@since 		05/05/2025
@version 	12.1.2410
/*/
User Function xVisZZR() 

    Local aColunas          := {}    
    Local aCoors            := FwGetDialogSize()
    Local aTabSM0		    := {}
	Local nAux			    := 0
    Local lprocessa         := .T.
    Local lDoMonitor        := .F.
	
    Private oDlgFch          
    Private aDados          := {}
    Private aErros          := {}
    Private nLinePos        := 0    
    Private nLineHst        := 0
    Private aPergs          := {}
    Private aRetCTB         := {}
    Private aItensCTB	    := {}
    Private aRetCt          := {}
    Private cEmpBkp         := ""
    Private cFilBkp         := ""

    lDoMonitor := FwIsInCallStack("U_F0110910")

    If lDoMonitor
        If Select("P46") == 0 .Or. P46->(Eof())
            MsgAlert("Selecione um registro de caixa para visualizar.", "Monitor de Integracoes")
            Return
        EndIf
        aPergs := {P46->P46_EMP, P46->P46_DIVIS, P46->P46_FIL, P46->P46_DTCAIX, P46->P46_DTCAIX}
    ElseIf !PergParam(@aPergs) //Chama a tela de parametros
        Return
    Endif

    aTabSM0 := FWLoadSM0()
	
	//Garante que a Empresa, Filial e Divisão estao de acordo com os parametros (CAOA)
	If (nAux      := aScan(aTabSM0,{|x|x[1]==cEmpAnt .And. x[3]==AllTrim(aPergs[1]) .And. x[5]==AllTrim(aPergs[3]) .And. Right(x[18],4)==AllTrim(aPergs[2])})) > 0

		If cFilAnt   <> aTabSM0[nAux][02] //Se a filial logada for diferente da filial escolhida nos parametros troco a filial 
            fAltFil( , aTabSM0[nAux][02])
        Endif
    Else
        MsgInfo("Empresa: "+AllTrim(aPergs[1])+ " - Filial: "+AllTrim(aPergs[3])+" - Divisão:"+AllTrim(aPergs[2])+" inválidas.")
        lprocessa := .F.
	EndIf

    If lprocessa

        MsAguarde({|| aDados := MontaDados(aPergs)}, "Filtrando Dados", "Aguarde...") 

        If Empty(aDados)
            Alert("Não existem dados para os parâmetros informados")
            Return
        Endif

        oDlgFch := TDialog():New(aCoors[1],aCoors[2],aCoors[3],aCoors[4],,,,,,,,,,.T.)

        oFwLayer := FwLayer():New()
        oFwLayer:init(oDlgFch,.F.)

        //----HEADER----------------------------------------------------------------
        oFWLayer:addLine("HEADER", 30, .F.)
        oFWLayer:addCollumn("RIGHT", 60, .T., "HEADER")
        oFWLayer:addCollumn("LEFT", 40, .T., "HEADER")

        oFWLayer:addWindow("RIGHT", "WINH_R", "Ações", 100, .F., .T., {||},"HEADER",)
        oFWLayer:addWindow("LEFT", "WINH_L", "Erro de fechamento", 100, .F., .T., {||},"HEADER",)

        oHeader_R := oFWLayer:getWinPanel("RIGHT", "WINH_R", "HEADER")
        oHeader_L := oFWLayer:getWinPanel("LEFT", "WINH_L", "HEADER")

        oSay:= TSay():New(00,00,{|| IIF(nLinePos = 0,"", IIF(nLinePos > Len(aDados), "",aDados[nLinePos][Len(aDados[nLinePos])])   ) },oHeader_L,,,,,,.T.,,,200,50)

        If !lDoMonitor
            oButton1 := TButton():New(  002, 002, "Fechar/Reproc. Caixa"        ,oHeader_R ,{|| FecharCx()                      ,;
                                                                                 oFwBrwMaster:Refresh(.T.)        ;
                                                                                    }                                   ,;
                                         135,10,,,.F.,.T.,.F.,,.F.,,,.F.                                                   ;
                                    )
            oButton2 := TButton():New(  022, 002, "Processa Retorno"            ,oHeader_R ,{|| MsAguarde({|| fEnvRet(aDados,.T.) }, "Aguarde...", "Processando Registros...")   ,;
                                                                                 oFwBrwMaster:Refresh(.T.)        ;
                                                                                    }                                   ,;
                                        65,10,,,.F.,.T.,.F.,,.F.,,,.F.                                                   ;
                                    )
            oButton3 := TButton():New(  042, 002, "Anular Lancamentos"   ,oHeader_R ,{|| AnulaReg()                     ,;
                                                                                    oFwBrwMaster:Refresh(.T.)         ;
                                                                                    }                                  ,;
                                        65,10,,,.F.,.T.,.F.,,.F.,,,.F.                                                   ;
                                    )
            oButton4 := TButton():New(  022, 072, "Analisar Envios"      ,oHeader_R ,{|| AnalizEnv()                    ,;
                                                                                        oFwBrwMaster:Refresh(.T.)        ;
                                                                                    }                                   ,;
                                        65,10,,,.F.,.T.,.F.,,.F.,,,.F.                                                   ;
                                    )
            oButton5 := TButton():New( 042, 072, "Sair"             ,oHeader_R,{|| oDlgFch:end()}   ,65,10,,,.F.,.T.,.F.,,.F.,,,.F.  )
        Else
            oButton4 := TButton():New(  002, 002, "Analisar Envios"      ,oHeader_R ,{|| AnalizEnv()                    ,;
                                                                                        oFwBrwMaster:Refresh(.T.)        ;
                                                                                    }                                   ,;
                                        65,10,,,.F.,.T.,.F.,,.F.,,,.F.                                                   ;
                                    )
            oButton5 := TButton():New( 022, 002, "Sair"             ,oHeader_R,{|| oDlgFch:end()}   ,65,10,,,.F.,.T.,.F.,,.F.,,,.F.  )
        EndIf   
        //--------------------------------------------------------------------------

        //----BODY------------------------------------------------------------------
        oFWLayer:addLine("BODY", 70, .F.)
        oFWLayer:addCollumn("FULL", 100, .T., "BODY")

        oFWLayer:addWindow("FULL", "WINB", "Grid", 100, .F., .T., {||},"BODY",)
        oBody := oFWLayer:getWinPanel("FULL", "WINB", "BODY")
        //--------------------------------------------------------------------------
    
        oFwBrwMaster := FWBrowse():New(oBody)
        oFwBrwMaster:DisableFilter()
        oFwBrwMaster:DisableConfig()
        oFwBrwMaster:DisableReport()
        oFwBrwMaster:DisableSeek()
        oFwBrwMaster:DisableSaveConfig()

        oFwBrwMaster:SetDataArrayoBrowse()  //Define utilização de array

        oFwBrwMaster:SetArray(aDados)

        /*Apto a Processar
        //Regra 
        //  [Se Coluna Erro vazia       e Status <> ""  -> Válido    ]   - VERDE
        //  [Se Coluna Erro preenchida  e Status <> ""  -> Inválido  ]   - VERMELHO    
        */
        cRegra1a    := "Empty(aDados[oFwBrwMaster:nAt][Len(aDados[oFwBrwMaster:nAt])] ) .and. !Empty(aDados[oFwBrwMaster:nAt][Len(aDados[oFwBrwMaster:nAt]) - 1])"
        cRegra1b    := "!Empty(aDados[oFwBrwMaster:nAt][Len(aDados[oFwBrwMaster:nAt])]) .and. !Empty(aDados[oFwBrwMaster:nAt][Len(aDados[oFwBrwMaster:nAt]) - 1] )"

        oFwBrwMaster:AddLegend( cRegra1a        ,"GREEN"    ,"Valido"               ,"001" )
        oFwBrwMaster:AddLegend( cRegra1b        ,"RED"      ,"Não Valido"           ,"001" )
        //Coluna
        oFwBrwMaster:aColumns[1]:cTitle := "Apto a Processar"

        /*Proc. com Sucesso
        //Regra
        //  [Se Coluna Status = "N" -> Não Processado]   - AMARELO
        //  [Se Coluna Status = "F" -> Processado    ]   - VERDE
        //  [Se Coluna Status = "E" -> Processado    ]   - VERMELHO 
        */
        oFwBrwMaster:AddLegend( "aDados[oFwBrwMaster:nAt][Len(aDados[oFwBrwMaster:nAt]) - 1] = 'N'"     ,"YELLOW"  ,"Não Processado"      ,"002" )
        oFwBrwMaster:AddLegend( "aDados[oFwBrwMaster:nAt][Len(aDados[oFwBrwMaster:nAt]) - 1] = 'F'"     ,"GREEN"   ,"Processado"          ,"002" )  
        oFwBrwMaster:AddLegend( "aDados[oFwBrwMaster:nAt][Len(aDados[oFwBrwMaster:nAt]) - 1] = 'E'"     ,"RED"     ,"Erro Processamento"  ,"002" )
        //Coluna
        oFwBrwMaster:aColumns[2]:cTitle := "Proc. com Sucesso"

        if Len(aDados) > 0
            oFwBrwMaster:SetBlkBackColor({|| IIF(aDados[oFwBrwMaster:nAt][5] = 'Total',RGB(245,222,179),RGB(220,220,220)) })
        Endif

        oFwBrwMaster:SetChange( {|| nLinePos := oFwBrwMaster:nAt,AtuErrMstr("MASTER") } )

        aColunas := fMontaHead("MASTER")

        oFwBrwMaster:Activate()
        oDlgFch:Activate(,,,.T.)
    Endif

    If !Empty(cEmpBkp) .AND. !Empty(cFilBkp) 
        fAltFil( , , .T.) //Se foi alterada restaura filial
    Endif

Return
/*/{Protheus.doc} MontaDados
			
@type 		static function
@author 	TOTVS
@since 		05/05/2025
@version 	12.1.2410
/*/
Static Function MontaDados(aPergs)
    Local aRet          := {}
    Local cQuery        := ""    
    Local aTotais       := {0,0,0}
    Local nPosAnt       := 0
    Local cKey          := ""
    Local cAliasP46     := ""
    Local oQryP46

    //---
    cQuery += " SELECT P46_EMP, P46_DIVIS, P46_FIL, P46_DTCAIX, P46_MODALI, SUM(VALCX) AS VALCX, SUM(VALPAR) AS VALPAR                      "
    cQuery += " FROM (                                                                                                                      "
    cQuery += "           SELECT P46_EMP, P46_DIVIS, P46_FIL, P46_DTCAIX, P46_TPDCCX, P46_MODALI, SUM(P46_VALPAR) AS VALCX, 0 AS VALPAR     "
    cQuery += "           FROM "+RetSqlName("P46")+" P46                                                                                    "
    cQuery += "           WHERE P46.D_E_L_E_T_      = ''                                                                                    "
    cQuery += "             AND P46_EMP             = ?                                                                                     "
    cQuery += "             AND P46_DIVIS           = ?                                                                                     "
    cQuery += "             AND P46_FIL             = ?                                                                                     "
    cQuery += "             AND P46_DTCAIX          >= ?                                                                                    " 
    cQuery += "             AND P46_DTCAIX          <= ?                                                                                    "
    cQuery += "             AND P46_TPDCCX          = 'CX'                                                                                  "
    cQuery += "             AND P46_FILIAL          = '" + aPergs[1] + "'                                                                   "
    cQuery += "             AND (       P46_STATUS              = '1'                                                                       "   
    cQuery += "                   OR    P46_STATUS              = 'F'                                                                       "   
    cQuery += "                   OR    P46_STATUS              = 'E' )                                                                     "   
    cQuery += "           GROUP BY P46_EMP, P46_DIVIS, P46_FIL, P46_DTCAIX, P46_TPDCCX, P46_MODALI                                          "
    cQuery += "        UNION ALL                                                                                                            "
    cQuery += "           SELECT P46_EMP, P46_DIVIS, P46_FIL, P46_DTCAIX, P46_TPDCCX, P46_MODALI, 0 as VALCX, SUM(P46_VALPAR) as VALPAR     "
    cQuery += "           FROM "+RetSqlName("P46")+" P46                                                                                    "
    cQuery += "           WHERE P46.D_E_L_E_T_          = ' '                                                                               "
    cQuery += "             AND P46_EMP                 = ?                                                                                 "
    cQuery += "             AND P46_DIVIS               = ?                                                                                 "
    cQuery += "             AND P46_FIL                 = ?                                                                                 "
    cQuery += "             AND P46_DTCAIX              >= ?                                                                                " 
    cQuery += "             AND P46_DTCAIX              <= ?                                                                                "        
    cQuery += "             AND P46_TPDCCX              = 'LC'                                                                              "
    cQuery += "             AND P46_FILIAL              = '" + aPergs[1] + "'                                                               "
    cQuery += "             AND (       P46_STATUS              = '1'                                                                       "   
    cQuery += "                   OR    P46_STATUS              = 'F'                                                                       "   
    cQuery += "                   OR    P46_STATUS              = 'E' )                                                                     "   
    cQuery += "           GROUP BY P46_EMP, P46_DIVIS, P46_FIL, P46_DTCAIX, P46_TPDCCX, P46_MODALI                                          "
    cQuery += "      )  P46TMP                                                                                                              "
    cQuery += " GROUP BY P46_EMP, P46_DIVIS, P46_FIL, P46_DTCAIX, P46_MODALI                                                                "
    cQuery += " ORDER BY P46_EMP, P46_DIVIS, P46_FIL, P46_DTCAIX, P46_MODALI                                                                "

    cQuery 		:= ChangeQuery( cQuery )

    if Valtype(aPergs[4]) =="D"
        aPergs[4]   := DtoS( aPergs[4] )   
    Endif
    if Valtype(aPergs[5]) =="D"
        aPergs[5]   := DtoS( aPergs[5] )
    Endif
    
    //---

	oQryP46		:= FWPreparedStatement():New( cQuery )
	
	oQryP46:SetString( 01	,aPergs[1]	)
    oQryP46:SetString( 02	,aPergs[2]	)
    oQryP46:SetString( 03	,aPergs[3]	)
    oQryP46:SetString( 04	,aPergs[4]	)
    oQryP46:SetString( 05	,aPergs[5]	)    
    oQryP46:SetString( 06	,aPergs[1]	)
    oQryP46:SetString( 07	,aPergs[2]	)
    oQryP46:SetString( 08	,aPergs[3]	)
    oQryP46:SetString( 09	,aPergs[4]	)
    oQryP46:SetString( 10	,aPergs[5]	)

	cAliasP46	:= MPSYSOpenQuery( oQryP46:GetFixQuery() )

    aTotais := {0,0,0}
    nPosAnt := Len(aRet) + 1

    cKey := (cAliasP46)->(P46_EMP + P46_DIVIS + P46_FIL + P46_DTCAIX  )

    While (cAliasP46)->(!EOF())

        cErro:= ""
        
        cErro := iIf( (cAliasP46)->VALCX <> (cAliasP46)->VALPAR                                 ,;
                            "Erro: Valor de fechamento não bate com os recebimentos do dia..."  ,;
                            ""                                                                   ;
                    )
        
        if Empty( cErro )
        
            cStatus := GetStsZZR(   (cAliasP46)->P46_EMP    ,;
                                    (cAliasP46)->P46_DIVIS  ,;
                                    (cAliasP46)->P46_FIL    ,;
                                    (cAliasP46)->P46_DTCAIX ,;
                                    (cAliasP46)->P46_MODALI  ;
                            )
        Else
            cStatus := "E"
        Endif

        aAdd( aRet  ,   {  (cAliasP46)->P46_EMP             ,;  //1
                            (cAliasP46)->P46_DIVIS          ,;  //2
                            (cAliasP46)->P46_FIL            ,;  //3
                            StoD((cAliasP46)->P46_DTCAIX)   ,;  //4
                            (cAliasP46)->P46_MODALI         ,;  //5
                            (cAliasP46)->VALCX              ,;  //6                           
                            (cAliasP46)->VALPAR             ,;  //7                           
                            0                               ,;  //8
                            cStatus                         ,;  //9
                            cErro                            ;  //10
                        }                                    ;
            )

        If (cAliasP46)->(P46_EMP + P46_DIVIS + P46_FIL + P46_DTCAIX) <> cKey    

            cErro := iIf( aTotais[1] <> aTotais[2]                                              ,;
                            "Erro: Valor de fechamento não bate com os recebimentos do dia..."  ,;
                            ""                                                                   ;
                        )

            aAdd( aRet  ,   {   ""                            ,;
                                ""                            ,;
                                ""                            ,;
                                StoD((cAliasP46)->P46_DTCAIX) ,;
                                "Total"                       ,;
                                aTotais[1]                    ,;
                                aTotais[2]                    ,;
                                0                             ,;
                                ""                            ,;
                                cErro                          ;
                            }                                  ;
                )


            aTotais := {0,0,0}

        ELSE
            aTotais[1] += (cAliasP46)->VALCX
            aTotais[2] += (cAliasP46)->VALPAR
            aTotais[3] := stod((cAliasP46)->P46_DTCAIX)
        Endif

        (cAliasP46)->(DbSkip())
    EndDo

    cErro := iIf( aTotais[1] <> aTotais[2]                                              ,;
                    "Erro: Valor de fechamento não bate com os recebimentos do dia..."  ,;
                    ""                                                                   ;
                )

    aAdd( aRet  ,   {   ""                            ,;
                        ""                            ,;
                        ""                            ,;
                        aTotais[3]                    ,;
                        "Total"                       ,;
                        aTotais[1]                    ,;
                        aTotais[2]                    ,;
                        0                             ,;
                        ""                            ,;
                        cErro                          ;
                    }                                  ;
        )

    (cAliasP46)->( dbCloseArea() )
    FreeObj(oQryP46)

Return(aRet)
/*/{Protheus.doc} fMontaHead
			
@type 		static function
@author 	TOTVS
@since 		05/05/2025
@version 	12.1.2410
/*/
Static Function fMontaHead(cOption)
    Local nAtual
    Local aHeadAux := {}
    Local nAdd :=  IIf(cOption == "MASTER",0,0)

    //Adicionando colunas
    //[1] - Campo da Temporaria
    //[2] - Titulo
    //[3] - Tipo
    //[4] - Tamanho
    //[5] - Decimais
    //[6] - Máscara
    //[7] - Editável? .T. = sim, .F. = não

    If cOption = "MASTER"

        aAdd(aHeadAux, {"M_ZZR_EMP",GetSX3Cache("P46_EMP","X3_TITULO"),GetSX3Cache("P46_EMP","X3_TIPO"),TamSX3("P46_EMP")[1],TamSX3("P46_EMP")[2],PesqPict( "P46", "P46_EMP"),.F.})  
        aAdd(aHeadAux, {"M_ZZR_DIVIS",GetSX3Cache("P46_DIVIS","X3_TITULO"),GetSX3Cache("P46_DIVIS","X3_TIPO"),TamSX3("P46_DIVIS")[1],TamSX3("P46_DIVIS")[2],PesqPict( "P46", "P46_DIVIS"),.F.})
        aAdd(aHeadAux, {"M_ZZR_FIL",GetSX3Cache("P46_FIL","X3_TITULO"),GetSX3Cache("P46_FIL","X3_TIPO"),TamSX3("P46_FIL")[1],TamSX3("P46_FIL")[2],PesqPict( "P46", "P46_FIL"),.F.})
        aAdd(aHeadAux, {"M_ZZR_DTCAIX",GetSX3Cache("P46_DTCAIX","X3_TITULO"),GetSX3Cache("P46_DTCAIX","X3_TIPO"),TamSX3("P46_DTCAIX")[1],TamSX3("P46_DTCAIX")[2],PesqPict( "P46", "P46_DTCAIX"),.F.})
        aAdd(aHeadAux, {"M_ZZR_MODALI",GetSX3Cache("P46_MODALI","X3_TITULO"),GetSX3Cache("P46_MODALI","X3_TIPO"),TamSX3("P46_MODALI")[1],TamSX3("P46_MODALI")[2],PesqPict( "P46", "P46_MODALI"),.F.})
        aAdd(aHeadAux, {"M_VLR_FECHAMENTO","Valor Fechamento Cx",GetSX3Cache("P46_VALPAR","X3_TIPO"),TamSX3("P46_VALPAR")[1],TamSX3("P46_VALPAR")[2],PesqPict( "P46", "P46_VALPAR"),.F.})
        aAdd(aHeadAux, {"M_VLR_RECEBIMENTO","Valor Recebimento",GetSX3Cache("P46_VALPAR","X3_TIPO"),TamSX3("P46_VALPAR")[1],TamSX3("P46_VALPAR")[2],PesqPict( "P46", "P46_VALPAR"),.F.})
        aAdd(aHeadAux, {"M_VLR_CONCILIACAO","Valor Conc. Cartoes",GetSX3Cache("P46_VALPAR","X3_TIPO"),TamSX3("P46_VALPAR")[1],TamSX3("P46_VALPAR")[2],PesqPict( "P46", "P46_VALPAR"),.F.})

    Elseif cOption = "DETAIL_REC"

        aAdd(aHeadAux, {"DR_ZZR_EMP",GetSX3Cache("P46_EMP","X3_TITULO"),GetSX3Cache("P46_EMP","X3_TIPO"),TamSX3("P46_EMP")[1],TamSX3("P46_EMP")[2],PesqPict( "P46", "P46_EMP"),.F.})  
        aAdd(aHeadAux, {"DR_ZZR_DIVIS",GetSX3Cache("P46_DIVIS","X3_TITULO"),GetSX3Cache("P46_DIVIS","X3_TIPO"),TamSX3("P46_DIVIS")[1],TamSX3("P46_DIVIS")[2],PesqPict( "P46", "P46_DIVIS"),.F.})
        aAdd(aHeadAux, {"DR_ZZR_FIL",GetSX3Cache("P46_FIL","X3_TITULO"),GetSX3Cache("P46_FIL","X3_TIPO"),TamSX3("P46_FIL")[1],TamSX3("P46_FIL")[2],PesqPict( "P46", "P46_FIL"),.F.})
        aAdd(aHeadAux, {"DR_ZZR_CGC",GetSX3Cache("P46_CGC","X3_TITULO"),GetSX3Cache("P46_CGC","X3_TIPO"),TamSX3("P46_CGC")[1],TamSX3("P46_CGC")[2],"",.F.})
        aAdd(aHeadAux, {"DR_ZZR_DTCAIX",GetSX3Cache("P46_DTCAIX","X3_TITULO"),GetSX3Cache("P46_DTCAIX","X3_TIPO"),TamSX3("P46_DTCAIX")[1],TamSX3("P46_DTCAIX")[2],PesqPict( "P46", "P46_DTCAIX"),.F.})
        aAdd(aHeadAux, {"DR_ZZR_NUMDOC",GetSX3Cache("P46_NUMDOC","X3_TITULO"),GetSX3Cache("P46_NUMDOC","X3_TIPO"),TamSX3("P46_NUMDOC")[1],TamSX3("P46_NUMDOC")[2],PesqPict( "P46", "P46_NUMDOC"),.F.})
        aAdd(aHeadAux, {"DR_ZZR_VLRDOC",GetSX3Cache("P46_VLRDOC","X3_TITULO"),GetSX3Cache("P46_VLRDOC","X3_TIPO"),TamSX3("P46_VLRDOC")[1],TamSX3("P46_VLRDOC")[2],PesqPict( "P46", "P46_VLRDOC"),.F.})
        aAdd(aHeadAux, {"DR_ZZR_NUMATR",GetSX3Cache("P46_NUMATR","X3_TITULO"),GetSX3Cache("P46_NUMATR","X3_TIPO"),TamSX3("P46_NUMATR")[1],TamSX3("P46_NUMATR")[2],PesqPict( "P46", "P46_NUMATR"),.F.})
        aAdd(aHeadAux, {"DR_ZZR_MODALI",GetSX3Cache("P46_MODALI","X3_TITULO"),GetSX3Cache("P46_MODALI","X3_TIPO"),TamSX3("P46_MODALI")[1],TamSX3("P46_MODALI")[2],PesqPict( "P46", "P46_MODALI"),.F.})
        aAdd(aHeadAux, {"DR_ZZR_PARCEL",GetSX3Cache("P46_PARCEL","X3_TITULO"),GetSX3Cache("P46_PARCEL","X3_TIPO"),TamSX3("P46_PARCEL")[1],TamSX3("P46_PARCEL")[2],PesqPict( "P46", "P46_PARCEL"),.F.})
        aAdd(aHeadAux, {"DR_ZZR_VALPAR",GetSX3Cache("P46_VALPAR","X3_TITULO"),GetSX3Cache("P46_VALPAR","X3_TIPO"),TamSX3("P46_VALPAR")[1],TamSX3("P46_VALPAR")[2],PesqPict( "P46", "P46_VALPAR"),.F.})
        aAdd(aHeadAux, {"DR_ZZR_HIST"  ,GetSX3Cache("P46_HIST","X3_TITULO")  ,GetSX3Cache("P46_HIST","X3_TIPO")  ,TamSX3("P46_HIST")[1]  ,TamSX3("P46_HIST")[2]  ,PesqPict( "P46", "P46_HIST"),.F.})
        aAdd(aHeadAux, {"DR_ZZR_IDRET" ,GetSX3Cache("P46_IDRET","X3_TITULO") ,GetSX3Cache("P46_IDRET","X3_TIPO") ,TamSX3("P46_IDRET")[1] ,TamSX3("P46_IDRET")[2] ,PesqPict( "P46", "P46_IDRET"),.F.})

    Elseif cOption = "DETAIL_CX"

        aAdd(aHeadAux, {"CX_ZZR_EMP"    ,GetSX3Cache("P46_EMP","X3_TITULO"    ) ,GetSX3Cache("P46_EMP","X3_TIPO"    )   ,TamSX3("P46_EMP")[1]       ,TamSX3("P46_EMP")[2]       ,PesqPict( "P46", "P46_EMP")    ,.F. } )  
        aAdd(aHeadAux, {"CX_ZZR_DIVIS"  ,GetSX3Cache("P46_DIVIS","X3_TITULO"  ) ,GetSX3Cache("P46_DIVIS","X3_TIPO"  )   ,TamSX3("P46_DIVIS")[1]     ,TamSX3("P46_DIVIS")[2]     ,PesqPict( "P46", "P46_DIVIS")  ,.F. } )
        aAdd(aHeadAux, {"CX_ZZR_FIL"    ,GetSX3Cache("P46_FIL","X3_TITULO"    ) ,GetSX3Cache("P46_FIL","X3_TIPO"    )   ,TamSX3("P46_FIL")[1]       ,TamSX3("P46_FIL")[2]       ,PesqPict( "P46", "P46_FIL")    ,.F. } )
        aAdd(aHeadAux, {"CX_ZZR_CGC"    ,GetSX3Cache("P46_CGC","X3_TITULO"    ) ,GetSX3Cache("P46_CGC","X3_TIPO"    )   ,TamSX3("P46_CGC")[1]       ,TamSX3("P46_CGC")[2]       ,""                             ,.F. } )
        aAdd(aHeadAux, {"CX_ZZR_DTCAIX" ,GetSX3Cache("P46_DTCAIX","X3_TITULO" ) ,GetSX3Cache("P46_DTCAIX","X3_TIPO" )   ,TamSX3("P46_DTCAIX")[1]    ,TamSX3("P46_DTCAIX")[2]    ,PesqPict( "P46", "P46_DTCAIX") ,.F. } )
        aAdd(aHeadAux, {"CX_ZZR_NUMDOC" ,GetSX3Cache("P46_NUMDOC","X3_TITULO" ) ,GetSX3Cache("P46_NUMDOC","X3_TIPO" )   ,TamSX3("P46_NUMDOC")[1]    ,TamSX3("P46_NUMDOC")[2]    ,PesqPict( "P46", "P46_NUMDOC") ,.F. } )
        aAdd(aHeadAux, {"CX_ZZR_NUMATR" ,GetSX3Cache("P46_NUMATR","X3_TITULO" ) ,GetSX3Cache("P46_NUMATR","X3_TIPO" )   ,TamSX3("P46_NUMATR")[1]    ,TamSX3("P46_NUMATR")[2]    ,PesqPict( "P46", "P46_NUMATR") ,.F. } )
        aAdd(aHeadAux, {"CX_ZZR_MODALI" ,GetSX3Cache("P46_MODALI","X3_TITULO" ) ,GetSX3Cache("P46_MODALI","X3_TIPO" )   ,TamSX3("P46_MODALI")[1]    ,TamSX3("P46_MODALI")[2]    ,PesqPict( "P46", "P46_MODALI") ,.F. } )
        aAdd(aHeadAux, {"CX_ZZR_VALPAR" ,GetSX3Cache("P46_VALPAR","X3_TITULO" ) ,GetSX3Cache("P46_VALPAR","X3_TIPO" )   ,TamSX3("P46_VALPAR")[1]    ,TamSX3("P46_VALPAR")[2]    ,PesqPict( "P46", "P46_VALPAR") ,.F. } )
        aAdd(aHeadAux, {"CX_ZZR_IDLOTE" ,GetSX3Cache("P46_IDLOTE","X3_TITULO" ) ,GetSX3Cache("P46_IDLOTE","X3_TIPO" )   ,TamSX3("P46_IDLOTE")[1]    ,TamSX3("P46_IDLOTE")[2]    ,PesqPict( "P46", "P46_IDLOTE") ,.F. } )
        aAdd(aHeadAux, {"CX_ZZR_TXTCXC" ,GetSX3Cache("P46_TXTCXC","X3_TITULO" ) ,GetSX3Cache("P46_TXTCXC","X3_TIPO" )   ,TamSX3("P46_TXTCXC")[1]    ,TamSX3("P46_TXTCXC")[2]    ,PesqPict( "P46", "P46_TXTCXC") ,.F. } )
        aAdd(aHeadAux, {"CX_ZZR_HIST"   ,GetSX3Cache("P46_HIST","X3_TITULO"   ) ,GetSX3Cache("P46_HIST","X3_TIPO"   )   ,TamSX3("P46_HIST")[1]      ,TamSX3("P46_HIST")[2]      ,PesqPict( "P46", "P46_HIST"  ) ,.F. } )
        aAdd(aHeadAux, {"CX_ZZR_IDRET"  ,GetSX3Cache("P46_IDRET","X3_TITULO"  ) ,GetSX3Cache("P46_IDRET","X3_TIPO"   )  ,TamSX3("P46_IDRET")[1]     ,TamSX3("P46_IDRET")[2]     ,PesqPict( "P46", "P46_IDRET" ) ,.F. } )

    Elseif cOption = "HIST"

        aAdd(aHeadAux, {"MRK_TPDCCX" ,"Tp Reg."                                 ,GetSX3Cache("P46_TPDCCX"   ,"X3_TIPO" )    ,GetSX3Cache("P46_TPDCCX"    ,"X3_TAMANHO" )    ,GetSX3Cache("P46_TPDCCX"     ,"X3_DECIMAL" )   ,GetSX3Cache("P46_TPDCCX"   ,"X3_PICTURE" ) ,.F.  } )
        aAdd(aHeadAux, {"MRK_EMP"    ,GetSX3Cache("P46_EMP"      ,"X3_TITULO" ) ,GetSX3Cache("P46_EMP"      ,"X3_TIPO" )    ,GetSX3Cache("P46_EMP"       ,"X3_TAMANHO" )    ,GetSX3Cache("P46_EMP"        ,"X3_DECIMAL" )   ,GetSX3Cache("P46_EMP"      ,"X3_PICTURE" ) ,.F.  } )
        aAdd(aHeadAux, {"MRK_DIVIS"  ,GetSX3Cache("P46_DIVIS"    ,"X3_TITULO" ) ,GetSX3Cache("P46_DIVIS"    ,"X3_TIPO" )    ,GetSX3Cache("P46_DIVIS"     ,"X3_TAMANHO" )    ,GetSX3Cache("P46_DIVIS"      ,"X3_DECIMAL" )   ,GetSX3Cache("P46_DIVIS"    ,"X3_PICTURE" ) ,.F.  } )
        aAdd(aHeadAux, {"MRK_FIL"    ,GetSX3Cache("P46_FIL"      ,"X3_TITULO" ) ,GetSX3Cache("P46_FIL"      ,"X3_TIPO" )    ,GetSX3Cache("P46_FIL"       ,"X3_TAMANHO" )    ,GetSX3Cache("P46_FIL"        ,"X3_DECIMAL" )   ,GetSX3Cache("P46_FIL"      ,"X3_PICTURE" ) ,.F.  } )
        aAdd(aHeadAux, {"MRK_DATA"   ,GetSX3Cache("P46_DATA"     ,"X3_TITULO" ) ,GetSX3Cache("P46_DATA"     ,"X3_TIPO" )    ,GetSX3Cache("P46_DATA"      ,"X3_TAMANHO" )    ,GetSX3Cache("P46_DATA"       ,"X3_DECIMAL" )   ,GetSX3Cache("P46_DATA"     ,"X3_PICTURE" ) ,.F.  } )
        aAdd(aHeadAux, {"MRK_CGC"    ,GetSX3Cache("P46_CGC"      ,"X3_TITULO" ) ,GetSX3Cache("P46_CGC"      ,"X3_TIPO" )    ,GetSX3Cache("P46_CGC"       ,"X3_TAMANHO" )    ,GetSX3Cache("P46_CGC"        ,"X3_DECIMAL" )   ,""                                         ,.F.  } )
        aAdd(aHeadAux, {"MRK_CCTRAN" ,GetSX3Cache("P46_CCTRAN"   ,"X3_TITULO" ) ,GetSX3Cache("P46_CCTRAN"   ,"X3_TIPO" )    ,GetSX3Cache("P46_CCTRAN"    ,"X3_TAMANHO" )    ,GetSX3Cache("P46_CCTRAN"     ,"X3_DECIMAL" )   ,""                                         ,.F.  } )
        aAdd(aHeadAux, {"MRK_NUMDOC" ,GetSX3Cache("P46_NUMDOC"   ,"X3_TITULO" ) ,GetSX3Cache("P46_NUMDOC"   ,"X3_TIPO" )    ,GetSX3Cache("P46_NUMDOC"    ,"X3_TAMANHO" )    ,GetSX3Cache("P46_NUMDOC"     ,"X3_DECIMAL" )   ,GetSX3Cache("P46_NUMDOC"   ,"X3_PICTURE" ) ,.F.  } )
        aAdd(aHeadAux, {"MRK_VLRDOC" ,GetSX3Cache("P46_VLRDOC"   ,"X3_TITULO" ) ,GetSX3Cache("P46_VLRDOC"   ,"X3_TIPO" )    ,GetSX3Cache("P46_VLRDOC"    ,"X3_TAMANHO" )    ,GetSX3Cache("P46_VLRDOC"     ,"X3_DECIMAL" )   ,GetSX3Cache("P46_VLRDOC"   ,"X3_PICTURE" ) ,.F.  } )
        aAdd(aHeadAux, {"MRK_NUMATR" ,GetSX3Cache("P46_NUMATR"   ,"X3_TITULO" ) ,GetSX3Cache("P46_NUMATR"   ,"X3_TIPO" )    ,GetSX3Cache("P46_NUMATR"    ,"X3_TAMANHO" )    ,GetSX3Cache("P46_NUMATR"     ,"X3_DECIMAL" )   ,GetSX3Cache("P46_NUMATR"   ,"X3_PICTURE" ) ,.F.  } )
        aAdd(aHeadAux, {"MRK_MODALI" ,GetSX3Cache("P46_MODALI"   ,"X3_TITULO" ) ,GetSX3Cache("P46_MODALI"   ,"X3_TIPO" )    ,GetSX3Cache("P46_MODALI"    ,"X3_TAMANHO" )    ,GetSX3Cache("P46_MODALI"     ,"X3_DECIMAL" )   ,GetSX3Cache("P46_MODALI"   ,"X3_PICTURE" ) ,.F.  } )
        aAdd(aHeadAux, {"MRK_PARCEL" ,GetSX3Cache("P46_PARCEL"   ,"X3_TITULO" ) ,GetSX3Cache("P46_PARCEL"   ,"X3_TIPO" )    ,GetSX3Cache("P46_PARCEL"    ,"X3_TAMANHO" )    ,GetSX3Cache("P46_PARCEL"     ,"X3_DECIMAL" )   ,GetSX3Cache("P46_PARCEL"   ,"X3_PICTURE" ) ,.F.  } )
        aAdd(aHeadAux, {"MRK_VALPAR" ,GetSX3Cache("P46_VALPAR"   ,"X3_TITULO" ) ,GetSX3Cache("P46_VALPAR"   ,"X3_TIPO" )    ,GetSX3Cache("P46_VALPAR"    ,"X3_TAMANHO" )    ,GetSX3Cache("P46_VALPAR"     ,"X3_DECIMAL" )   ,GetSX3Cache("P46_VALPAR"   ,"X3_PICTURE" ) ,.F.  } )
        aAdd(aHeadAux, {"MRK_HIST"   ,GetSX3Cache("P46_HIST"     ,"X3_TITULO" ) ,GetSX3Cache("P46_HIST"     ,"X3_TIPO" )    ,GetSX3Cache("P46_HIST"      ,"X3_TAMANHO" )    ,GetSX3Cache("P46_HIST"       ,"X3_DECIMAL" )   ,GetSX3Cache("P46_HIST"     ,"X3_PICTURE" ) ,.F.  } )       
        aAdd(aHeadAux, {"MRK_RECP46" ,"R_E_C_N_O_"               ,"N"                                        ,16                                             ,0                                              ,"999999999"                                ,.F.  } )               
        aAdd(aHeadAux, {"MRK_IDRET"  ,GetSX3Cache("P46_IDRET"    ,"X3_TITULO" ) ,GetSX3Cache("P46_IDRET"    ,"X3_TIPO" )    ,GetSX3Cache("P46_IDRET"     ,"X3_TAMANHO" )    ,GetSX3Cache("P46_IDRET"      ,"X3_DECIMAL" )   ,GetSX3Cache("P46_IDRET"    ,"X3_PICTURE" ) ,.F.  } )       

    Endif

    For nAtual := (1 + nAdd) To (Len(aHeadAux) + nAdd)
        oColumn := FWBrwColumn():New()

        oColumn:SetTitle(aHeadAux[nAtual-nAdd][2])
        oColumn:SetType(aHeadAux[nAtual-nAdd][3])
        oColumn:SetSize(aHeadAux[nAtual-nAdd][4])
        oColumn:SetDecimal(aHeadAux[nAtual-nAdd][5])
        oColumn:SetPicture(aHeadAux[nAtual-nAdd][6])

        If aHeadAux[nAtual-nAdd][1] $ "M_VLR_FECHAMENTO/M_VLR_RECEBIMENTO"
            oColumn:SetDoubleClick( &("{|| fDupClique(aHeadAux[" + Str(nAtual-nAdd) + "][1]) }" )) 
        Endif

        If cOption = "MASTER"
            oFwBrwMaster:SetColumns({oColumn})
            oColumn:SetData( &("{|| aDados[oFwBrwMaster:nAt]["+Str(nAtual)+"]}") )
        Elseif cOption $ "DETAIL_REC/DETAIL_CX"
            oFwBrwDR:SetColumns({oColumn})
            oColumn:SetData( &("{|| aDetails[oFwBrwDR:nAt]["+Str(nAtual)+"]}") )
        Elseif cOption $ "HIST"
            oFwBrwHist:SetColumns({oColumn})
            oColumn:SetData( &("{|| aHistReg[oFwBrwHist:nAt]["+Str(nAtual)+"]}") )
        Endif
    Next

Return( aHeadAux )
/*/{Protheus.doc} fDupClique
			
@type 		static function
@author 	TOTVS
@since 		05/05/2025
@version 	12.1.2410
/*/
Static Function fDupClique(cCol,aCols)
    Local aCoors        as array
    Local cDesc         as character
    Local oDlgDet       as object
    Local oFwLayerDet   as object    
    Local oHeaderDet    as object    
    Local oBtnExcel     as object
    Local oBtnSair      as object
    Local oBodyDet      as object
   

    Private aColDetails := {}
    Private aDetails := getDetails(cCol)

    aCoors := FwGetDialogSize()
    cDesc  := IIF(cCol = 'M_VLR_RECEBIMENTO', "Detalhes dos Recebimentos", "Detalhes do Fechamento")

    oDlgDet := TDialog():New(aCoors[1],aCoors[2],aCoors[3]/1.3,aCoors[4]/1.3,cDesc,,,,,,,,,.T.)

    oFwLayerDet := FwLayer():New()
    oFwLayerDet:init(oDlgDet,.F.)

    //----HEADER----------------------------------------------------------------
    oFwLayerDet:addLine("HEADER", 20, .F.)
    oFwLayerDet:addCollumn("FULL", 100, .T., "HEADER")
    oFwLayerDet:addWindow("FULL", "WINH", "Ações", 100, .F., .T., {||},"HEADER",)
    oHeaderDet := oFwLayerDet:getWinPanel("FULL", "WINH", "HEADER")

    oBtnExcel   := TButton():New( 002, 002, "Exportar"  ,oHeaderDet,{|| ExpExcel(aColDetails,aDetails)  }   ,60,10,,,.F.,.T.,.F.,,.F.,,,.F. ) 
    oBtnSair    := TButton():New( 022, 002, "Sair"      ,oHeaderDet,{|| oDlgDet:End()                   }   ,60,10,,,.F.,.T.,.F.,,.F.,,,.F. ) 
    //----BODY------------------------------------------------------------------
    oFwLayerDet:addLine("BODY", 80, .F.)
    oFwLayerDet:addCollumn("FULL", 100, .T., "BODY")

    oFwLayerDet:addWindow("FULL", "WINB", "Grid", 100, .F., .T., {||},"BODY",)
    oBodyDet := oFwLayerDet:getWinPanel("FULL", "WINB", "BODY")

    oFwBrwDR := FWBrowse():New(oBodyDet)

    If cCol = 'M_VLR_RECEBIMENTO'
        aColDetails := fMontaHead("DETAIL_REC")
        
    Elseif cCol = 'M_VLR_FECHAMENTO'
        aColDetails := fMontaHead("DETAIL_CX")
    ELSE
        Return
    Endif

    oFwBrwDR:DisableFilter()
    oFwBrwDR:DisableConfig()
    oFwBrwDR:DisableReport()
    oFwBrwDR:DisableSeek()
    oFwBrwDR:DisableSaveConfig()

    oFwBrwDR:SetDataArrayoBrowse()  //Define utilização de array

    oFwBrwDR:SetArray(aDetails)

    oFwBrwDR:Activate()
    oDlgDet:Activate(,,,.T.)

Return
/*/{Protheus.doc} getDetails
			
@type 		static function
@author 	TOTVS
@since 		05/05/2025
@version 	12.1.2410
/*/
Static Function getDetails(cCol)
    Local aRet      := {}
    Local cQuery    := ""
    Local oQryRCS     
    Local cAliasRCS := ""

    If cCol = 'M_VLR_RECEBIMENTO'

        cQuery      := " SELECT     P46_EMP     ,P46_DIVIS  ,P46_FIL    ,P46_DTCAIX ,P46_CGC   ,P46_NUMDOC  ,P46_VLRDOC     ,       "
        cQuery      += "            P46_NUMATR  ,P46_MODALI ,P46_PARCEL ,P46_VALPAR ,P46_HIST, P46_IDRET                            "

        cQuery      += " FROM " +   RetSqlName("P46") + " P46                                                                       "

        cQuery      += " WHERE      P46_FILIAL      =   ?                                                                           "
        cQuery      += "        AND P46_EMP         =   ?                                                                           "
        cQuery      += "        AND P46_DIVIS       =   ?                                                                           "
        cQuery      += "        AND P46_TPDCCX      =   ?                                                                           "
        cQuery      += "        AND P46_FIL         =   ?                                                                           "
        cQuery      += "        AND P46_DTCAIX      =   ?                                                                           "
        cQuery      += "        AND P46_MODALI      =   ?                                                                           "
        cQuery      += "        AND P46_STAREC      =   '1'                                                                         "
        cQuery      += "        AND P46_STATUS      <>  'A'                                                                         "
        cQuery      += "        AND P46_TPDCCX      =   'LC'                                                                        "
        cQuery      += "        AND P46.D_E_L_E_T_  =   ' '                                                                         "

        cQuery      += " ORDER BY   P46_EMP ,P46_DIVIS  ,P46_FIL    ,P46_DTCAIX ,P46_TPDCCX ,P46_MODALI ,P46_NUMDOC ,P46_PARCEL     "

        cQuery 	    := ChangeQuery( cQuery )

	    oQryRCS 	:= FWPreparedStatement():New( cQuery )

        oQryRCS:SetString( 1	,aDados[oFwBrwMaster:nAt][1]	    )
	    oQryRCS:SetString( 2	,aDados[oFwBrwMaster:nAt][1]	    )
        oQryRCS:SetString( 3	,aDados[oFwBrwMaster:nAt][2]	    )
        oQryRCS:SetString( 4	,"LC"	                            )
        oQryRCS:SetString( 5	,aDados[oFwBrwMaster:nAt][3]	    )
        oQryRCS:SetString( 6	,DTOS(aDados[oFwBrwMaster:nAt][4])	)
        oQryRCS:SetString( 7	,aDados[oFwBrwMaster:nAt][5]        )

	    cAliasRCS   := MPSYSOpenQuery( oQryRCS:GetFixQuery()        )
      
        While (cAliasRCS)->(!EOF())
            
            AADD( aRet  ,{  (cAliasRCS)->P46_EMP            ,;
                            (cAliasRCS)->P46_DIVIS          ,;
                            (cAliasRCS)->P46_FIL            ,;
                            StoD( (cAliasRCS)->P46_DTCAIX ) ,;
                            (cAliasRCS)->P46_CGC            ,;
                            (cAliasRCS)->P46_NUMDOC         ,;
                            (cAliasRCS)->P46_VLRDOC         ,;
                            (cAliasRCS)->P46_NUMATR         ,;
                            (cAliasRCS)->P46_MODALI         ,;
                            (cAliasRCS)->P46_PARCEL         ,;
                            (cAliasRCS)->P46_VALPAR         ,;
                            (cAliasRCS)->P46_HIST           ,;
                            (cAliasRCS)->P46_IDRET           ;
                         }                                   ;
                )


            (cAliasRCS)->(DbSkip())
        EndDo

        (cAliasRCS)->(DbCloseArea())
        FreeObj( oQryRCS )

    Elseif cCol = 'M_VLR_FECHAMENTO'

        cQuery      := " SELECT     P46_EMP     ,P46_DIVIS  ,P46_FIL    ,P46_DTCAIX ,P46_CGC    ,P46_NUMDOC ,P46_NUMATR     ,   "
        cQuery      += "            P46_MODALI  ,P46_VALPAR ,P46_IDLOTE ,P46_TXTCXC ,P46_HIST   ,P46_IDRET                      "   
    
        cQuery      += " FROM " +   RetSqlName("P46") + " P46                                                                   "

        cQuery      += " WHERE       P46_FILIAL     =   ?                                                                       "
        cQuery      += "         AND P46_EMP        =   ?                                                                       "
        cQuery      += "         AND P46_DIVIS      =   ?                                                                       "
        cQuery      += "         AND P46_TPDCCX     =   ?                                                                       "
        cQuery      += "         AND P46_FIL        =   ?                                                                       "
        cQuery      += "         AND P46_DTCAIX     =   ?                                                                       "
        cQuery      += "         AND P46_MODALI     =   ?                                                                       "
        cQuery      += "        AND P46_STAREC      =   '1'                                                                     "
        cQuery      += "        AND P46_STATUS      <>  'A'                                                                     "
        cQuery      += "        AND P46_TPDCCX      =   'CX'                                                                    "
        cQuery      += "         AND P46.D_E_L_E_T_ =   ' '                                                                     "

        cQuery      += " ORDER BY    P46_EMP ,P46_DIVIS  ,P46_FIL    ,P46_DTCAIX ,P46_TPDCCX ,P46_MODALI                        "

        cQuery      := ChangeQuery( cQuery )

	    oQryCX      := FWPreparedStatement():New( cQuery )

        oQryCX:SetString( 1	,aDados[oFwBrwMaster:nAt][1]	    )
	    oQryCX:SetString( 2	,aDados[oFwBrwMaster:nAt][1]	    )
        oQryCX:SetString( 3	,aDados[oFwBrwMaster:nAt][2]	    )
        oQryCX:SetString( 4	,"CX"	                            )
        oQryCX:SetString( 5	,aDados[oFwBrwMaster:nAt][3]	    )
        oQryCX:SetString( 6	,IIF(Valtype(aDados[oFwBrwMaster:nAt][4]) == "D", DTOS(aDados[oFwBrwMaster:nAt][4]),aDados[oFwBrwMaster:nAt][4]	))
        oQryCX:SetString( 7	,aDados[oFwBrwMaster:nAt][5]	    )

	    cAliasCX    := MPSYSOpenQuery( oQryCX:GetFixQuery()     )

        While (cAliasCX)->(!EOF())

            AADD( aRet  ,{  (cAliasCX)->P46_EMP              ,;
                            (cAliasCX)->P46_DIVIS            ,; 
                            (cAliasCX)->P46_FIL              ,;
                            StoD( (cAliasCX)->P46_DTCAIX )   ,;
                            (cAliasCX)->P46_CGC              ,;
                            (cAliasCX)->P46_NUMDOC           ,;
                            (cAliasCX)->P46_NUMATR           ,;
                            (cAliasCX)->P46_MODALI           ,;
                            (cAliasCX)->P46_VALPAR           ,;
                            (cAliasCX)->P46_IDLOTE           ,;
                            (cAliasCX)->P46_TXTCXC           ,;
                            (cAliasCX)->P46_HIST             ,;
                            (cAliasCX)->P46_IDRET             ;
                         }                               ;
                )


            (cAliasCX)->(DbSkip())
        EndDo

        (cAliasCX)->( DbCloseArea() )
        FreeObj( oQryCX )

    Endif

Return aRet
/*/{Protheus.doc} ExpExcel
			
@type 		static function
@author 	TOTVS
@since 		05/05/2025
@version 	12.1.2410
/*/
Static Function ExpExcel(aColTits,aDetails)
    Local nX            := 0
    Local nY            := 0
    Local nTipo         := 0
    Local aDados        := aDetails
    Local aHeader       :=  aColTits
    Local cArquivo      := GetTempPath()+GetNextAlias()+'.xml'
    Local aRow          := {}
    Local oFWMsExcel
    Local oExcel

    If !MsgYesNo("Deseja exportar os dados para o Excel?")
        Return()
    Endif

    oFWMsExcel          := FWMSExcel():New()
        
    oFWMsExcel:AddworkSheet("Detalhe")
    oFWMsExcel:AddTable("Detalhe","Detalhe")

    For nX := 1 to Len(aHeader)
        nTipo := IIF(aHeader[nX][3] == "N", 2, 1) //1 = Texto, 2 = Numérico
        oFWMsExcel:AddColumn("Detalhe","Detalhe",aHeader[nX][2],nTipo,nTipo) //1 = Modo Texto 
    Next

    For nX := 1 to Len(aDados)
        aRow := {}
        For nY := 1 to Len(aHeader)
            aAdd(aRow, IIF(aHeader[nY][3] == "D",DTOC(StoD(aDados[nX][nY])),aDados[nX][nY]))
        Next
        oFWMsExcel:AddRow("Detalhe","Detalhe",aRow)
    Next

    oFWMsExcel:Activate()
    oFWMsExcel:GetXMLFile(cArquivo)

    oExcel := MsExcel():New()             //Abre uma nova conexão com Excel
    oExcel:WorkBooks:Open(cArquivo)     //Abre uma planilha
    oExcel:SetVisible(.T.)                 //Visualiza a planilha
    oExcel:Destroy()  

    FreeObj(oFWMsExcel)
    FreeObj(oExcel)
Return
/*/{Protheus.doc} PergParam
			
@type 		static function
@author 	TOTVS
@since 		05/05/2025
@version 	12.1.2410
/*/
Static Function PergParam(aRet)
    Local aPergs     := {}
    Local cEMP       := Space(TamSX3("P46_EMP")[1])
    Local cDIV       := Space(TamSX3("P46_DIVIS")[1])
    Local cFIL       := Space(TamSX3("P46_FIL")[1])
    Local dDtIni     := StoD('')
    Local dDtFim     := StoD('')
    Local lRet       := .F.

    aAdd( aPergs ,{1    ,"Empresa .: "  ,cEMP   ,"@!"   ,'.T.'  ,'' ,'.T.'  ,50 ,.F.}   )  
    aAdd( aPergs ,{1    ,"Divisao .: "  ,cDIV   ,"@!"   ,'.T.'  ,'' ,'.T.'  ,50 ,.F.}   )  
    aAdd( aPergs ,{1    ,"Filial ..: "  ,cFIL   ,"@!"   ,'.T.'  ,'' ,'.T.'  ,50 ,.F.}   )  
    aAdd( aPergs ,{1    ,"Data de .: "  ,dDtIni ,"@!"   ,'.T.'  ,'' ,'.T.'  ,50 ,.F.}   )  
    aAdd( aPergs ,{1    ,"Data ate : "  ,dDtFim ,"@!"   ,'.T.'  ,'' ,'.T.'  ,50 ,.F.}   )  

    lRet = ParamBox(aPergs ,"Parametros ",aRet)

Return lRet 
/*/{Protheus.doc} GetStsZZR
			
@type 		static function
@author 	TOTVS
@since 		05/05/2025
@version 	12.1.2410
/*/
Static Function GetStsZZR(cEmp, cDiv, cFil, sDtCaix, cMod)
    Local cRet      := ""
    Local cQuery    := ""
    Local cAliasP46 := ""
    Local nTotReg   := 0
    Local nFchReg   := 0
    Local nPndReg   := 0
    Local nErrReg   := 0

    //---
    cQuery          := " SELECT     P46_STATUS                      "
    cQuery          += " FROM " +   RetSqlName("P46") + " P46       " 
    cQuery          += " WHERE      P46_FILIAL      =   ?           "
    cQuery          += "        AND P46_EMP         =   ?           "
    cQuery          += "        AND P46_DTCAIX      =   ?           "
    cQuery          += "        AND P46_DIVIS       =   ?           "
    cQuery          += "        AND P46_FIL         =   ?           "
    cQuery          += "        AND P46_MODALI      =   ?           " 
    cQuery          += "        AND P46_STAREC      =   '1'         " 
    cQuery          += "        AND P46_STATUS      <>  'A'         " 
    cQuery          += "        AND P46_TPDCCX      =   'LC'        " 
    cQuery          += "        AND P46.D_E_L_E_T_  =   ' '         "      
    cQuery          +=" GROUP BY    P46_STATUS                      "
    //---

    cQuery      := ChangeQuery( cQuery )

    oQryP46      := FWPreparedStatement():New( cQuery )

    oQryP46:SetString( 1	,cEmp	                        )
    oQryP46:SetString( 2	,cEmp	                        )
    oQryP46:SetString( 3	,sDtCaix	                    )
    oQryP46:SetString( 4	,cDiv	                        )
    oQryP46:SetString( 5	,cFil	                        )
    oQryP46:SetString( 6	,cMod	                        )

    cAliasP46    := MPSYSOpenQuery( oQryP46:GetFixQuery()   )

    While (cAliasP46)->( !EoF() )

        nTotReg++

        if (cAliasP46)->P46_STATUS == "1"           //Não processado
            //cRet := "N"
            nPndReg++
        
        
        ElseIf (cAliasP46)->P46_STATUS == "F"               //Fechado com sucesso
            //cRet := "F"
            nFchReg++
        Elseif (cAliasP46)->P46_STATUS == "E"           //Erro
            //cRet := "E"
            nErrReg++
        Endif

        (cAliasP46)->( DbSkip() )
    ENDDO

    (cAliasP46)->( DbCloseArea() )
    FreeObj( oQryP46 )

    if nErrReg == 0

        if nTotReg == nPndReg
            cRet    := "N"     //Todos Pendentes 

        Elseif nTotReg == nFchReg
            cRet    := "F"     //Todos Fechados
        Else
            cRet    := "X"
        Endif

    Else
         cRet    := "E"
    Endif

Return cRet
/*/{Protheus.doc} FecharCx
			
@type 		static function
@author 	TOTVS
@since 		05/05/2025
@version 	12.1.2410
/*/
Static Function FecharCx()

    Local nX        := 0
    Local nRegProc  := 0
    Local lReturn   := .f.
    Local n_Rec     := 0
    Local aTotal    := aTail(aDados)
    Local dDataBkp  := dDataBase

    Private aRecTb    := {}  
    Private cMsRet    := ""
    Private aTransf   := {}

    If !MsgYesNo("Deseja fechar o caixa?","Fechamento")
        Return
    Endif

    dDataBase := aTotal[4] //Data base dos registros gerados deve ser a data do caixa

    If !Empty(aTail(aTotal))

        dDataBase := dDataBkp //Restaura a data base

        MsgInfo("O Valor de fechamento não bate com os recebimentos do dia, equalize os lançamentos e tente novamente !","ATENÇÃO")
        Return
    Endif

    Begin Transaction
            
        For nX := 1 to Len(aDados)

            If aDados[nX][Len(aDados[nX])- 1] $ 'N/E' //Processa pendente e com erro

                nRegProc++

                MsgRun( "Aguarde! Fechamento de Caixa [LINHA " + Strzero(nX    ,3  ,0) + "]"   ,;
                        "Fechamento"                                                           ,;
                        {||lReturn := GeraZ07Neg(aDados[nX],"FECHA") }              ;
                    )

                If !lReturn           

                    Disarmtransaction()

                    MsgInfo("Atenção! Ocorrência de erro durante o processo de fechamento, favor analisar e proceder com as correções, após processe novamente o fechamento - PROCESSO ABORTADO"    ,"Fechar Caixa")

                    aDados[nX][Len(aDados[nX])- 1] := 'E'
                    exit
                Endif
            Endif
        Next

    End Transaction
    
    if !lReturn
        
        //Atualização dos registros que deram erro
        For n_Rec   := 1 to Len( aRecTb ) 

            P46->( dbGoTo( aRecTb[n_Rec][1] ) )
                       
            RecLock("P46",.F.)
                P46->P46_STATUS     := "E"      //F=Fechado / E=Erro
                P46->P46_DATPRC		:= date()
                P46->P46_HORPRC		:= time()
                P46->P46_MSGPRC		:= F01DealE( ""	,""	,"xVisZZR"	,""	,.f.) + aRecTb[n_Rec][2]                
            P46->( MsUnlock() )
        Next
    else
        //Somente altero os status para 'F' se o processo rodou sem nenhum erro
        For nX := 1 to Len(aDados)
            aDados[nX][Len(aDados[nX])- 1] := 'F'
        Next

        MsAguarde({|| fEnvRet(aDados,.F.) }, "Aguarde...", "Processando Retorno...")
    Endif

    dDataBase := dDataBkp //Restaura a data base

Return
/*/{Protheus.doc} GeraZ07Neg
			
@type 		static function
@author 	TOTVS
@since 		05/05/2025
@version 	12.1.2410
/*/
Static Function GeraZ07Neg(aLinha, cTipo)

    Local lRet          := .F.
    Local cEmp          := aLinha[1] 
    Local sDtCaix       := dtos(aLinha[4])
    Local cDiv          := aLinha[2]
    Local cFil          := aLinha[3]
    Local cMod          := aLinha[5]
    Local aTpCx         := {"LC","CX"}
    Local cAliasP46     := ""
    Local cEol          := Chr(13)+Chr(10)
    Local cFS_CntCC     := SuperGetMV( "FS_DLRNETD"   ,.f.    ,'1120101015')
    Local cFS_CntTR     := SuperGetMV( "FS_DLRNETE"   ,.f.    ,'1110102998')
    Local cFS_CntCX     := SuperGetMV( "FS_DLRNETF"   ,.f.    ,'1110101002')
    Local cRetCodUsr    := SuperGetMV( "FS_DLRNETU"   ,.F.    ,"000000"    )
    Local cCntModal     := ""
    Local oQryP46
    Local nLin          := 0
    Local nx            := 0
    Local cKey          := ""
    Local cProcess      := ""
	Local cTproces      := ""
    Local cChaveP18     := ""
    Local cDocAnt       := ""
    Local cIDRetorno    := ""
    
    Private cLoteCTB      := ""

    //Sempre processar primeiro os LC=Lancamentos de caixa depois o CX=Fechamento de caixa
    //Não alterar o ORDER BY desta consulta, o ordenamento afeta a o processamento

    For nx := 1 To Len(aTpCx) 
    
        cQuery              := " SELECT     P46_EMP ,P46_DIVIS  ,P46_FIL    ,P46_DTCAIX ,P46_TPDCCX ,P46_MODALI ,P46_NUMDOC ,   "+cEol
        cQuery              += "            P46_CGC ,P46_HIST   ,P46_NUMATR ,P46_VLRDOC ,P46_DTVENC ,P46_DATA   ,P46_CCTRAN ,   "+cEol
        cQuery              += "            P46_NSU ,R_E_C_N_O_ AS RECP46   ,P46_ID     ,P46_PARCEL ,P46_DTVENC ,P46_IDRET  ,   "+cEol
        cQuery              += "            P46_VALPAR, P46_IDLOTE                                                              "+cEol
        cQuery              += " FROM " +   RetSqlName("P46") + " P46                                                           "+cEol 
        cQuery              += " WHERE      P46_FILIAL      = ?                                                                 "+cEol
        cQuery              += "        AND P46_EMP         = ?                                                                 "+cEol
        cQuery              += "        AND P46_DTCAIX      = ?                                                                 "+cEol
        cQuery              += "        AND P46_DIVIS       = ?                                                                 "+cEol
        cQuery              += "        AND P46_FIL         = ?                                                                 "+cEol
        cQuery              += "        AND P46_MODALI      = ? 
        cQuery              += "        AND P46_TPDCCX      = ?                                                                 "+cEol           
        cQuery              += "        AND P46_STAREC      = '1'                                                               "+cEol   //PROCESSAR TODAS A LINHAS RECEBIDAS COM SUCESSO
        cQuery              += "        AND P46_STATUS      IN ('1','E')                                                        "+cEol   //PROCESSO REGISTROS PENDENTE E REPROCESSO OS REGISTROS COM ERRO          
        cQuery              += " AND P46.D_E_L_E_T_  = ' '                                                                      "+cEol
        cQuery              += " ORDER BY   P46_EMP, P46_DIVIS, P46_NUMDOC, P46_PARCEL                                          "+cEol
        
        cQuery              := ChangeQuery( cQuery )
        
        oQryP46             := FWPreparedStatement():New( cQuery )

        oQryP46:SetString( 1	,cEmp	  )
        oQryP46:SetString( 2	,cEmp	  )
        oQryP46:SetString( 3	,sDtCaix  )
        oQryP46:SetString( 4	,cDiv	  )
        oQryP46:SetString( 5	,cFil	  )
        oQryP46:SetString( 6	,cMod	  )
        oQryP46:SetString( 7	,aTpCx[nx])

        cAliasP46       := MPSYSOpenQuery( oQryP46:GetFixQuery()    )
        
        Do While (cAliasP46)->( !EoF() )

            If cKey <> (cAliasP46)->(P46_EMP+P46_DIVIS+P46_FIL+P46_DTCAIX+P46_TPDCCX+P46_MODALI+P46_NUMDOC+P46_PARCEL+P46_ID)

                cKey := (cAliasP46)->(P46_EMP+P46_DIVIS+P46_FIL+P46_DTCAIX+P46_TPDCCX+P46_MODALI+P46_NUMDOC+P46_PARCEL+P46_ID)

                nLin++

                P46->( dbGoTo( (cAliasP46)->RECP46) ) 

                If Alltrim((cAliasP46)->P46_NUMDOC) <> Alltrim(cDocAnt)
                    cIDRetorno := U_fGetCodRet("I")
                Endif

                /* 
                Nao processar valores parcelados sempre pegar a linha do registro  
                com o valor total do documento -> P46_VLRDOC  
                */
                IF !Empty((cAliasP46)->P46_PARCEL)

                    IF Val((cAliasP46)->P46_PARCEL) > 1 

                        lRet   := .T.
                        cMsRet := "Parcela aglutinada" 

                        P46->( dbGoTo( (cAliasP46)->RECP46 ) )
                
                        RecLock("P46",.F.)
                            P46->P46_STATUS     := "F"      //F=Fechado
                            P46->P46_STARET     := "P"      //P=Pendente de retorno
                            P46->P46_DATPRC		:= date()
                            P46->P46_HORPRC		:= time()
                            P46->P46_MSGPRC		:= P46->P46_MSGPRC + F01DealE( ""	,""	,"xVisZZR"	,""	,.f.) + cMsRet
                            P46->P46_IDRET      := cIDRetorno //U_fGetCodRet("I") //"Inclusão"                
                        P46->( MsUnlock() )
                        
                        cDocAnt := (cAliasP46)->P46_NUMDOC                   
                        Loop
                    Endif
                Endif

                // 03=LANCAMENTO CAIXA 04=FECHAMENTO CAIXA
                IF Alltrim(P46->P46_TPDCCX) == "LC"
                    cProcess  := "03"
                    cTproces  := "1"
                elseif Alltrim(P46->P46_TPDCCX) == "CX"
                    cProcess  := "04"
                    cTproces  := "1"
                Endif
                                
                cChaveP18 := FWxFilial("P18") + cRetCodUsr + cProcess + cTproces

                P18->( dbSetOrder(2))   //P18_FILIAL+P18_USUARIO+P18_TIPO
                if P18->( msSeek( cChaveP18 ) ) 

                    cLoteCTB    := P18->P18_LOTE
                    cMsRet      := "[Linha - " + Strzero( nLin    ,3  ,0) + "/ recno P46  - " + cValtoChar( (cAliasP46)->RECP46 ) + "]" + CRLF           
                    cCntModal   :=  Alltrim( (cAliasP46)->P46_CCTRAN )

                    If Alltrim(cCntModal)     $  cFS_CntCC //Cartão de Crédito FS_DLRNETD

                        cMsRet  += "SE5 / Conta - " + cCntModal   + CRLF 

                        if lRet
                            //Gera transf. bancaria    
                            lRet    := INCSE5B( 'CC'    ,cAliasP46   ,@cMsRet, aTransf ) 
                        Endif
                        
                    Elseif Alltrim(cCntModal) $ cFS_CntTR //Transferência FS_DLRNETE

                        cMsRet  += "SE5 / Conta - " + cCntModal   + CRLF 
                        
                        If lRet
                            //Gera transf. bancaria 
                            lRet    := INCSE5B( 'TR'    ,cAliasP46   ,@cMsRet, aTransf )
                        Endif
                                        
                    Elseif Alltrim(cCntModal) $ cFS_CntCX //Caixinha FS_DLRNETF      
                        
                        cMsRet  += "SE5 / Conta - " + cCntModal   + CRLF 
                        
                        If lRet
                            //Gera transf. bancaria
                            lRet    := INCSE5B( 'CX'    ,cAliasP46   ,@cMsRet, aTransf )
                        Endif

                    Else               
                        
                        //Inclui a NCC
                        cMsRet  += "SE1 "  + CRLF 
                        lRet    := IncNCC( cAliasP46   ,@cMsRet, cIDRetorno )

                        //Gera mov. bancario
                        IF lRet
                            lRet    := INCSE5A( 'FC'    ,cAliasP46   ,@cMsRet, @aTransf )                          
                        Endif
                                                                        
                    Endif
                Else
                    lRet   := .F.
                    cMsRet := "Nao foi possivel definir o lote contabil, verifique o cadastro Lote Contabil x Usuario [F0162910]"
                Endif

                cMsRet  += CRLF + "//----------" + CRLF + CRLF
                
                if !lRet    
                    aAdd( aRecTb    ,{P46->( recno() ), cMsRet})                             
                    Exit
                else

                    P46->( dbGoTo( (cAliasP46)->RECP46 ) )
                
                    RecLock("P46",.F.)
                        P46->P46_STATUS     := "F"      //F=Fechado
                        P46->P46_STARET     := "P"      //P=Pendente de retorno
                        P46->P46_DATPRC		:= date()
                        P46->P46_HORPRC		:= time()
                        P46->P46_MSGPRC		:= P46->P46_MSGPRC + F01DealE( ""	,""	,"xVisZZR"	,""	,.f.) + cMsRet
                        P46->P46_IDRET      := cIDRetorno                
                    P46->( MsUnlock() )
                    
                    cDocAnt := (cAliasP46)->P46_NUMDOC

                Endif 
            Endif

            (cAliasP46)->( dbSkip() )
        Enddo

        (cAliasP46)->( dbCloseArea() )
        FreeObj( oQryP46 )

        if !lRet 
            Exit //Se tenho inconsistencia aborto o processamento e sai do laço
        Endif
    Next

Return( lRet )

//-------------------------------------------------------------------
/*/{Protheus.doc} xPrcP46
Reprocessa o grupo de caixa da P46 posicionada via GeraZ07Neg.

@type function
@author Pedro Oliveira
@since 25/08/2026
@version 1.0.0
@param nRecP46, numeric, RecNo da P46
@return array, {lOk, cMsg}
/*/
//-------------------------------------------------------------------
User Function xPrcP46(nRecP46)
    Local aLinha := {}
    Local aRet := {.F., ""}
    Local dDataBkp := dDataBase
    Local lOk := .F.
    Local nI := 0

    Private aRecTb := {}
    Private cMsRet := ""
    Private aTransf := {}
    Private aRetCTB := {}
    Private aItensCTB := {}
    Private aRetCt := {}
    Private aErros := {}

    Default nRecP46 := 0

    DbSelectArea("P46")
    P46->(DbGoTo(nRecP46))

    If P46->(Eof()) .Or. P46->(RecNo()) <> nRecP46
        aRet[2] := "RecNo " + cValToChar(nRecP46) + " nao localizado."
        Return aRet
    EndIf

    aLinha := {P46->P46_EMP, P46->P46_DIVIS, P46->P46_FIL, P46->P46_DTCAIX, P46->P46_MODALI, 0, 0, 0, AllTrim(P46->P46_STATUS), ""}

    dDataBase := P46->P46_DTCAIX
    lOk := GeraZ07Neg(aLinha, "FECHA")

    If lOk
        aRet := {.T., "Processado com sucesso"}
    Else
        For nI := 1 To Len(aRecTb)
            P46->(DbGoTo(aRecTb[nI][1]))
            RecLock("P46", .F.)
                P46->P46_STATUS := "E"
                P46->P46_DATPRC := Date()
                P46->P46_HORPRC := Time()
                P46->P46_MSGPRC := F01DealE("", "", "xVisZZR", "", .F.) + aRecTb[nI][2]
            P46->(MsUnlock())
        Next
        If Len(aRecTb) > 0
            aRet[2] := aRecTb[1][2]
        ElseIf !Empty(cMsRet)
            aRet[2] := cMsRet
        Else
            aRet[2] := "Falha no reprocessamento do caixa."
        EndIf
    EndIf

    dDataBase := dDataBkp

Return aRet

//-------------------------------------------------------------------
/*/{Protheus.doc} xEnvP46
Reenvia o retorno SOAP Dealernet de um registro P46.

@type function
@author Pedro Oliveira
@since 25/08/2026
@version 1.0.0
@param nRecP46, numeric, RecNo da P46
@param lMsg, logical, .T. exibe alerta em tela
@return array, {lOk, cMsg}
/*/
//-------------------------------------------------------------------
User Function xEnvP46(nRecP46, lMsg)
    Local aConect := {}
    Local aRet := {.F., ""}
    Local cMsgErro := ""
    Local cMsgExec := ""
    Local cMsgREC := ""
    Local cRetMsg := ""
    Local cRetStat := ""
    Local cSOAPRet := ""
    Local cSOAPXML := ""
    Local cTitMsg := ""
    Local oTWSDLMngr := Nil

    Default nRecP46 := 0
    Default lMsg := .T.

    DbSelectArea("P46")
    P46->(DbGoTo(nRecP46))

    If P46->(Eof()) .Or. P46->(RecNo()) <> nRecP46
        aRet[2] := "RecNo " + cValToChar(nRecP46) + " nao localizado."
        If lMsg
            MsgAlert(aRet[2], "Monitor de Integracoes")
        EndIf
        Return aRet
    EndIf

    aConect := AbreConect("CXA", @oTWSDLMngr, @cMsgExec)
    If !aConect[1]
        aRet[2] := IIf(Empty(cMsgExec), "Nao foi possivel se conectar ao Web Service.", cMsgExec)
        If lMsg
            MsgInfo("Nao foi possivel se conectar ao Web Service para realizar o retorno !")
        EndIf
        Return aRet
    EndIf

    cTitMsg := "Retorno integracao do processamento do Caixa - "
    cSOAPXML := GeraXML("CXA", P46->P46_EMP, P46->P46_FIL, P46->P46_DIVIS, P46->P46_CGC, P46->P46_DOCPAR, P46->P46_IDRET)

    If !(oTWSDLMngr:SendSoapMsg(cSOAPXML))
        cMsgErro += "Erro ao enviar requisicao ao servidor " + oTWSDLMngr:cError + CRLF
    Else
        cSOAPRet := oTWSDLMngr:GetSoapResponse()
        cRetStat := GetSimples(cSOAPRet, "<Status>", "</Status>")
        If cRetStat <> "1"
            cRetMsg := DecodeUTF8(GetSimples(cSOAPRet, "<Mensagem>", "</Mensagem>"))
            If Empty(cRetMsg)
                cMsgErro += "Erro ao enviar requisicao ao servidor | Retorno WS - " + cSOAPRet
            Else
                cMsgErro += cRetMsg
            EndIf
        EndIf
    EndIf

    cMsgREC := FWTimeStamp(2) + " " + cTitMsg + IIf(Empty(cMsgErro), "Enviado Sucesso", "Falha de Envio") + CRLF + CRLF
    If !Empty(cMsgErro)
        cMsgREC += "Falha ao retornar o registro para o Dealernet, segue o XML abaixo: " + CRLF + CRLF + cMsgErro + CRLF + CRLF + cSOAPXML + CRLF
    EndIf

    RecLock("P46", .F.)
        P46->P46_STARET := IIf(Empty(cMsgErro), "S", "E")
        P46->P46_DATRET := Date()
        P46->P46_HORRET := Time()
        P46->P46_MSGPRC := P46->P46_MSGPRC + CRLF + cMsgREC
    P46->(MsUnlock())

    If Empty(cMsgErro)
        aRet := {.T., "Enviado com sucesso"}
    Else
        aRet[2] := cMsgErro
    EndIf

    If lMsg
        MsgInfo(IIf(aRet[1], "Processamento de retorno finalizado !", aRet[2]), "RETORNO")
    EndIf

    If ValType(oTWSDLMngr) == "O"
        FreeObj(oTWSDLMngr)
    EndIf

Return aRet

/*/{Protheus.doc} IncNCC
			
@type 		static function
@author 	TOTVS
@since 		05/05/2025
@version 	12.1.2410
/*/
Static Function IncNCC( cAliasP46   as character    ,;
                        cMsRet      as character    ,;
                        cIDRetorno  as character ;
                      )
    Local aArray                    := {}
    Local lRet                      := .T.
    Local cCliCod                   := ""
    Local cCliLj                    := ""
    Local aArea                     := FwGetArea()
    Local aAreaSA1                  := SA1->( FWGetArea() )
    Local n_Lin                     := 0
    Local aErro                     := {}
    Local cErro                     := ""
    Local cNumDoc                   := ""
    Local cPrefix                   := ""
    Local cChaveSE1                 := ""
    Local cCGC                      := ""
    Local cTpSAP                    := ""
    Local cForma                    := ""
    Local aItensCTB		            := {}
    Local aNumDoc                   := {}
    Local aNumPar                   := {}
    Local cNumpar                   := ""
    Local cContaCTBD                := ""
    Local nX                        := 0
    Local cCntCredit                := ""
    Local cCntDebit                 := ""
    Local aCXTPCAO                  := &(SuperGetMV( "ES_CXTPCAO" ,.T. , ""))
    Local nZ
    
    Private lMsErroAuto             := .F.      //Determina se houve alguma inconsistência na execução da rotina em relação aos parâmetros informados 
	Private lMsHelpAuto	            := .T.      //Determina se as mensagens de help devem ser direcionadas para o arq. de log
	Private lAutoErrNoFile          := .T.      //Essa variável controle que o Log deve ser armazenado em memória e não em um arquivo

    Default cMsRet                  := ""

    aNumPar := StrTokArr(Alltrim(P46->P46_NUMATR), '-')
    aNumDoc := StrTokArr(Alltrim(P46->P46_NUMDOC), '/')

    If Len(aNumPar) >= 2
        cNumpar := aNumPar[2]
    Else
        cNumpar := (cAliasP46)->P46_PARCEL 
    Endif

    If Len(aNumDoc) >= 2
        cNumDoc := aNumDoc[1]
        cPrefix := aNumDoc[2]
    Else
        lRet    := .F.
        cMsRet  +=  "Problema ao gerar o Numero/Prefixo do titulo - " + Alltrim(P46->P46_NUMDOC) + CRLF +;
                    "O campo deve estar no formato TITULO/PREFIXO " + CRLF +;
                    "Movimentação não realizada"
    Endif

    SA1->(DbSetOrder(3))
    If SA1->(DbSeek(xFilial("SA1")+(cAliasP46)->P46_CGC))

        cCliCod := SA1->A1_COD
        cCliLj  := SA1->A1_LOJA
        cCGC    := SA1->A1_CGC

    ELSE

        lRet    := .f.
        cMsRet  +=  "Cliente não localizado - " + (cAliasP46)->P46_CGC + CRLF    +;
                    "Movimentação não realizada"

    Endif

    cChaveSE1   :=  PadR( (cAliasP46)->P46_EMP      ,GetSX3Cache( "E1_FILIAL"     ,"X3_TAMANHO") ) +;
                    PadR( "NCC"                     ,GetSX3Cache( "E1_PREFIXO"    ,"X3_TAMANHO") ) +;
                    PadR( cNumDoc                   ,GetSX3Cache( "E1_NUM"        ,"X3_TAMANHO") ) +;
                    PadR( cNumpar                   ,GetSX3Cache( "E1_PARCELA"    ,"X3_TAMANHO") ) +;
                    PadR( "NCC"                     ,GetSX3Cache( "E1_TIPO"       ,"X3_TAMANHO") ) 
                

    SE1->( dbSetOrder(1) )  //E1_FILIAL+E1_PREFIXO+E1_NUM+E1_PARCELA+E1_TIPO 
    if SE1->( msSeek( cChaveSE1 ) )
        lRet    := .f.

        cMsRet  +=  "Título já existe na base de dados "                                                + CRLF +;
                    "Filial - " + (cAliasP46)->P46_EMP  + " | Prefixo - NCC"                            + CRLF +;
                    "Número - " + cNumDoc               + " | Parcela - " + cNumpar
    endif
        
    if lRet

        if Substr( (cAliasP46)->P46_NUMATR ,1,2) == "AD"

            cFS_Naturz := SuperGetMV( "FS_NUMATAD" , .T. ,"10209") 
            cTpSAP     := Posicione("SED", 1, xFilial("SED") + cFS_Naturz,"ED_XTIPO")//"AU"

        ElseIf Substr( (cAliasP46)->P46_NUMATR , 1,2) == "PR"

            cFS_Naturz := SuperGetMV( "FS_NUMATPR" , .T. ,"10108") 
            cTpSAP     := Posicione("SED", 1, xFilial("SED") + cFS_Naturz,"ED_XTIPO") //"AC"

        Endif

        For nZ := 1 To Len(aCXTPCAO)

            IF Alltrim((cAliasP46)->P46_MODALI) == aCXTPCAO[nZ][1]

                cForma   := aCXTPCAO[nZ][2]
                Exit
            Endif

        Next

        fGetCnt(P46->P46_TPDCCX,@cCntDebit,@cCntCredit)

        If Empty(STOD((cAliasP46)->P46_DTVENC)) .AND. (cAliasP46)->P46_MODALI $ "D29/D139"
            dDtvenc := STOD((cAliasP46)->P46_DATA)
        Else
            dDtvenc := STOD((cAliasP46)->P46_DTVENC)
        Endif

        // Monta os campos obrigatórios da SE1 para inclusão de NCC
        AAdd(aArray, {"E1_FILIAL"   ,(cAliasP46)->P46_EMP               ,NIL }  )
        AAdd(aArray, {"E1_XEMP"     ,(cAliasP46)->P46_EMP               ,NIL }  ) 
        AAdd(aArray, {"E1_XDIVIS"   ,(cAliasP46)->P46_DIVIS             ,NIL }  )   
        AAdd(aArray, {"E1_XFIL"     ,(cAliasP46)->P46_FIL               ,NIL }  )  
        AAdd(aArray, {"E1_XNUMATR"  ,(cAliasP46)->P46_NUMATR            ,NIL }  )  
        AAdd(aArray, {"E1_XREFER"   ,(cAliasP46)->P46_NUMDOC            ,NIL }  )  
        AAdd(aArray, {"E1_XNUM"     ,(cAliasP46)->P46_MODALI            ,NIL }  )              
        AAdd(aArray, {"E1_PREFIXO"  ,cPrefix                            ,NIL }  )
        AAdd(aArray, {"E1_NUM"      ,cNumDoc                            ,NIL }  )        
        AAdd(aArray, {"E1_PARCELA"  ,cNumpar                            ,NIL }  )
        AAdd(aArray, {"E1_TIPO"     ,"NCC"                              ,NIL }  )
        AAdd(aArray, {"E1_CLIENTE"  ,cCliCod                            ,NIL }  )
        AAdd(aArray, {"E1_LOJA"     ,cCliLj                             ,NIL }  )
        AAdd(aArray, {"E1_EMISSAO"  ,STOD((cAliasP46)->P46_DATA)        ,NIL }  )  
        AAdd(aArray, {"E1_VENCTO"   ,dDtvenc                            ,NIL }  )        
        AAdd(aArray, {"E1_XCODRAZ"  ,"A"                                ,NIL }  )
        AAdd(aArray, {"E1_VALOR"    ,(cAliasP46)->P46_VLRDOC            ,NIL }  )  
        AAdd(aArray, {"E1_HIST"     ,Alltrim((cAliasP46)->P46_HIST)     ,NIL }  )
        AAdd(aArray, {"E1_NATUREZ"  ,cFS_Naturz                         ,NIL }  )       
        AAdd(aArray, {"E1_NSUTEF"   ,(cAliasP46)->P46_NSU               ,NIL }  )  
        AAdd(aArray, {"E1_ORIGEM"   ,"LNCCXP46"                         ,NIL }  )
        AAdd(aArray, {"E1_CREDIT"   ,cCntCredit                         ,NIL }  )   //ACSJ CHAMADO 346  
        AAdd(aArray, {"E1_XIDP46"   ,(cAliasP46)->P46_ID                ,NIL }  )
        AAdd(aArray, {"E1_XCNPJ"    ,cCGC                               ,NIL }  )   //ACSJ CHAMADO 347
        AAdd(aArray, {"E1_XTPSAP"   ,cTpSAP                             ,NIL }  )   //ACSJ CHAMADO 346
        AAdd(aArray, {"E1_XCODSAP"  ,(cAliasP46)->P46_MODALI            ,NIL }  )        
        AAdd(aArray, {"E1_XFORMA "  ,cForma                             ,NIL }  )   //ACSJ CHAMADO 346
        AAdd(aArray, {"E1_LA"	    ,"S"                                ,NIL }  )   
        AAdd(aArray, {"E1_XINTEG "  ,cIDRetorno                         ,NIL }  ) 
        
        //Valida duplicidades
        DbSelectArea("SE1")
		DbSetOrder(1)
        If DbSeek(AvKey((cAliasP46)->P46_EMP ,"E1_FILIAL")  +;
                  AvKey(cPrefix              ,"E1_PREFIXO") +;
                  AvKey(cNumDoc              ,"E1_NUM")     +;
                  AvKey(cNumpar              ,"E1_PARCELA") +;
                  AvKey("NCC"                ,"E1_TIPO"))

            cMsRet  +=  "Duplicidades na geração de titulo"                          + CRLF + CRLF +;
                        "Filial - "  + (cAliasP46)->P46_EMP                          +        CRLF +;
                        "Prefixo - " + cPrefix                                       +        CRLF +;
                        "Numero - "  + cNumDoc                                       +        CRLF +;
                        "Parcela - " + cNumpar                                       +        CRLF +;            
                        "Tipo - "    + "NCC"                                         + CRLF + CRLF +;
                        "Verifique os dados da tabela muro (P46) e financeiro (SE1)" + CRLF + CRLF +;
                        "PROCESSO ABORTADO"

            MsgInfo(cMsRet,"ATENÇÃO")
            lRet    := .F. 

        Else 
        
            aArray   := FWVetByDic(aArray, "SE1")

            // Executa a inclusão via ExecAuto da rotina FINA040 (Contas a Receber)
            MsExecAuto( {|x,y| FINA040(x,y)}, aArray, 3 )

            If lMsErroAuto

                lRet    := .f.
                aErro   := GetAutoGRLog()
                cErro   := ""

                For n_Lin := 1 To Len(aErro)
                    cErro += aErro[n_Lin] + CRLF
                Next n_Lin
            
                fErase( NomeAutoLog() )

                cMsRet  += cErro
            
            Else
                
                cContaCTBD  := P46->P46_CODRAZ

                //Lancamentos contabeis do caixa 

                aItensCTB := {}	
                For nX := 1 To 2									
                    aRetCTB	  := U_F0162920( 2 ,aItensCTB , cContaCTBD , P46->P46_TPDCCX, nX, .F.  )
                Next 
                                        
                if	aRetCTB[1]
                    aRetCTB	:= U_F0162921( 2 ,aItensCTB	,cLoteCTB, P46->P46_DATA )		//Executa msExecAuto CTBA102
                Endif

                IF !aRetCTB[1]

                    cMsRet  +=  "Falha ao gerar lançamento contabil"+ CRLF + aRetCTB[2]
                    lRet    := .F.                                                                             
                                
                Else

                    cNomCli := Posicione( "SA1" ,1  ,FWxFilial("SA1") + SE1->E1_CLIENTE + SE1->E1_LOJA  ,"A1_NREDUZ"  )

                    cMsRet  +=  "Geração do Título SE1 realizada com sucesso!"                                                              + CRLF  +;
                                "Título - "     + SE1->E1_NUM       + " |Prefixo - "    + SE1->E1_PREFIXO   + " |Tipo - "  + SE1->E1_TIPO   + CRLF  +;
                                "Cliente - "    + SE1->E1_CLIENTE   + " |Loja - "       + SE1->E1_LOJA      + " |Nome - "  + cNomCli        + CRLF  +;            
                                "Valor - "      + cValtoChar( SE1->E1_VALOR )     

                Endif
            EndIf 
        Endif  
    Endif

    FwRestArea( aArea    )
    FwRestArea( aAreaSA1 )

Return( lRet )

/*/{Protheus.doc} INCSE5A

    Inclui movimento bancario da SE5
			
@type 		static function
@author 	TOTVS
@since 		05/05/2025
@version 	12.1.2410
/*/

Static Function INCSE5A( cTipo       as character   ,;
                         cAliasP46   as character   ,;
                         cMsRet      as character   ,;
                         aTransf     as array        ;                        
                      )
    Local lRet                      := .T.
    Local aArea                     := FwGetArea()
    Local aBancos                   := {}
    Local n_Lin                     := 0
    Local aErro                     := {}
    Local cErro                     := ""
    Local cTpNomMV                  := ""
    Local cFS_Naturz                := PadR( SuperGetMV( "FS_DLRNETG" ,.f.    ,"99999") ,GetSX3Cache( "E5_NATUREZ"   ,"X3_TAMANHO" ) )
    //Local nX                        := 0
    //Local cContaCTBD                := P46->P46_CODRAZ
    Local cCntDebit                 := ""
    Local cCntCredit                := ""
    
    Private lMsErroAuto             := .F.      //Determina se houve alguma inconsistência na execução da rotina em relação aos parâmetros informados 
	Private lMsHelpAuto	            := .T.      //Determina se as mensagens de help devem ser direcionadas para o arq. de log
	Private lAutoErrNoFile          := .T.      //Essa variável controle que o Log deve ser armazenado em memória e não em um arquivo

    Default cMsRet                  := ""

   if cTipo = "FC" //Mov. bancario do valor de fechamento de caixa por modalidade

        aBancos  := Separa(SuperGetMv("ES_BCOFC",.F.,"TRD;00000;1110101001;"),';') //CRIAR O PARAMETRO ES_BCOMC
        cTpNomMV := "ES_BCOFC"

    Endif

    If Empty(aBancos) .OR. Len(aBancos) < 3

        cMsRet +=   "Dados bancários não encontrados"                                                                   + CRLF +;
                    "Movimentação não realizada"                                                                        + CRLF +;
                    "Data - "       + DtoC( dDataBase )     + " |Valor - "  + cValtoChar( (cAliasP46)->P46_VLRDOC )     + CRLF +;
                    "CPF/CNPJ - "   + (cAliasP46)->P46_CGC  + " |Tipo - "   + cTipo                                     + CRLF +;
                    "Inconsistência no parâmetro SX6 - "    + cTpNomMV                                                  + CRLF                        
        lRet    := .f.
    Endif

    fGetCnt("FC",@cCntDebit,@cCntCredit)

    if lRet

        aFINA100 := {   {"E5_DATA"        ,STOD((cAliasP46)->P46_DATA)                  ,Nil}   ,; //01 
                        {"E5_MOEDA"       ,"M1"                                         ,Nil}   ,; //02 
                        {"E5_VALOR"       ,(cAliasP46)->P46_VLRDOC                      ,Nil}   ,; //03
                        {"E5_NATUREZ"     ,cFS_Naturz                                   ,Nil}   ,; //04 
                        {"E5_BANCO"       ,PADR(aBancos[1],TamSX3("E5_BANCO")[1])       ,Nil}   ,; //05 
                        {"E5_AGENCIA"     ,PADR(aBancos[2],TamSX3("E5_AGENCIA")[1])     ,Nil}   ,; //06 
                        {"E5_CONTA"       ,PADR(aBancos[3],TamSX3("E5_CONTA")[1])       ,Nil}   ,; //07 
                        {"E5_VENCTO"      ,STOD((cAliasP46)->P46_DATA)                  ,Nil}   ,; //08 
                        {"E5_BENEF"       ,(cAliasP46)->P46_CGC                         ,Nil}   ,; //09 
                        {"E5_HISTOR"      ,Alltrim((cAliasP46)->P46_HIST)               ,Nil}   ,; //10 
                        {"E5_ORIGEM"      ,"LNCCXP46"                                   ,Nil}   ,; //11 
                        {"E5_XIDP46"      ,(cAliasP46)->P46_ID                          ,Nil}   ,; //12
                        {"E5_DEBITO"      ,cCntDebit                                    ,Nil}   ,; //13 
                        {"E5_CREDITO"     ,cCntCredit                                   ,Nil}   ,; //14 
                        {"E5_CREDITO"     ,cCntCredit                                   ,Nil}   ,; //15 
                        {"E5_DTDIGIT"     ,STOD((cAliasP46)->P46_DATA)                  ,Nil}   ,; //16 
                        {"E5_DTDISPO"     ,STOD((cAliasP46)->P46_DATA)                  ,Nil}    ; //17 
                    }
        
        aFINA100   := FWVetByDic(aFINA100, "SE5")

        //https://tdn.totvs.com/pages/releaseview.action?pageId=516631673
        //Movimentação a RECEBER - nOpc=4
        MSExecAuto( {|x,y,z| Fina100(x,y,z)},0,aFINA100,4 )

        If lMsErroAuto

            lRet    := .f.
            aErro   := GetAutoGRLog()
            cErro   := ""

            For n_Lin := 1 To Len(aErro)
                cErro += aErro[n_Lin] + CRLF
            Next n_Lin
        
            fErase( NomeAutoLog() )

            cMsRet  += cErro

        Else
            
            //Array com os dados de origem para trasnferencia
            aTransf := {}
            AADD(aTransf,PADR(aBancos[1],TamSX3("E5_BANCO")[1]))
            AADD(aTransf,PADR(aBancos[2],TamSX3("E5_AGENCIA")[1]))
            AADD(aTransf,PADR(aBancos[3],TamSX3("E5_CONTA")[1]))
            AADD(aTransf,cFS_Naturz)
            
            /* 
            //Lancamentos contabeis do caixa = LC 	
            aItensCTB := {}            													
			For nX := 1 To 2
			    aRetCTB	  := U_F0162920( 2 ,aItensCTB , cContaCTBD , P46->P46_TPDCCX, nX, .F.  )
            Next 
                                    
            if	aRetCTB[1]
                aRetCTB	:= U_F0162921( 2 ,aItensCTB	,cLoteCTB, P46->P46_DATA )		//Executa msExecAuto CTBA102
            Endif

            IF !aRetCTB[1]

                cMsRet  +=  "Falha ao gerar lançamento contabil"+ CRLF + aRetCTB[2]                                                                             
                               
            Else

                cMsRet  +=  "Movimentação SE5 e lancamentos contabeis realizados com sucesso!"                                                                               + CRLF +;
                            "Data - "   + DtoC( SE5->E5_DATA )  + " |Tipo - "       + SE5->E5_TIPO      + " |Valor - "  + cValtoChar(SE5->E5_VALOR) + CRLF +;
                            "Banco - "  + SE5->E5_BANCO         + " |Agência - "    + SE5->E5_AGENCIA   + " |Conta - "  + SE5->E5_CONTA             + CRLF             

            Endif     
            */       
          
        EndIf      

    Endif

    FwRestArea(aArea)

Return(lRet)

/*/{Protheus.doc} INCSE5B

    Realiza a transferencia entre contas
			
@type 		static function
@author 	TOTVS
@since 		05/05/2025
@version 	12.1.2410
/*/
Static Function INCSE5B( cTipo, cAliasP46, cMsRet , aTransf)

    Local aArea            := FwGetArea()
    Local lRet             := .T.
    Local aBancos          := {}
    Local n_Lin            := 0
    Local aErro            := {}
    Local cErro            := ""
    Local cTpNomMV         := ""
    Local cFS_Naturz       := PadR( SuperGetMV( "FS_DLRNETG" ,.f.    ,"99999") ,GetSX3Cache( "E5_NATUREZ"   ,"X3_TAMANHO" ) )
    Local nX               := 0
    //Local cContaCTBD       := P46->P46_CODRAZ
    Local cCntDebit        := ""
    Local cCntCredit       := ""
    
    Private lMsErroAuto    := .F.      
	Private lMsHelpAuto	   := .T.      
	Private lAutoErrNoFile := .T.      

    Default cMsRet         := ""

    If cTipo = "CC"

        aBancos     := Separa(SuperGetMv("ES_BCOCC",.F.,""),';')
        cTpNomMV    := "ES_BCOCC"
        cTipoTran   := "CC"

    Elseif cTipo = "TR"

        aBancos     := Separa(SuperGetMv("ES_BCOTR",.F.,""),';')
        cTpNomMV    := "ES_BCOTR"
        cTipoTran   := "R$"

    Elseif cTipo = "CX"

        aBancos     := Separa(SuperGetMv("ES_BCOCX",.F.,"TRD;00000;1110101002;"),';')
        cTpNomMV    := "ES_BCOCX"
        cTipoTran   := "R$"

    Endif

    dbSelectArea("SA6")
    SA6->(dbSetOrder(1))
    If !SA6->( msSeek( FWxFilial("SA6") + PADR(aBancos[1],TamSX3("E5_BANCO")[1]) + PADR(aBancos[2],TamSX3("E5_AGENCIA")[1]) + PADR(aBancos[3],TamSX3("E5_CONTA")[1]) ) )

        cMsRet +=   "Cadastro de banco não encontrado"     + CRLF +;
                    "Movimentação não realizada"           + CRLF +;
                    "Banco - "   + Alltrim(aBancos[1])     + CRLF +;
                    "Agencia - " + Alltrim(aBancos[2])     + CRLF +;
                    "Conta - "   + Alltrim(aBancos[3])     + CRLF +;
                    "Verifique o cadastro de banco - SA6 " + CRLF    
        lRet    := .F.
    Endif

    if lRet

       fGetCnt(P46->P46_TPDCCX,@cCntDebit,@cCntCredit)

       aFINA100 := {    {"CBCOORIG"          ,aTransf[1]                                  ,Nil},; // BANCO ORIGEM
                        {"CAGENORIG"         ,aTransf[2]                                  ,Nil},; // AGENCIA ORIGEM
                        {"CCTAORIG"          ,aTransf[3]                                  ,Nil},; // CONTA ORIGEM
                        {"CNATURORI"         ,aTransf[4]                                  ,Nil},; // NATUREZA ORIGEM
                        {"CBCODEST"          ,PADR(aBancos[1],TamSX3("E5_BANCO")[1])      ,Nil},; // BANCO DESTINO
                        {"CAGENDEST"         ,PADR(aBancos[2],TamSX3("E5_AGENCIA")[1])    ,Nil},; // AGENCIA DESTINO
                        {"CCTADEST"          ,PADR(aBancos[3],TamSX3("E5_CONTA")[1])      ,Nil},; // CONTA DESTINO
                        {"CNATURDES"         ,cFS_Naturz                                  ,Nil},; // NATUREZA DESTINO
                        {"CTIPOTRAN"         ,cTipoTran                                   ,Nil},; // TIPO DA TRASNFERENCIA
                        {"CDOCTRAN"          ,(cAliasP46)->P46_IDLOTE                     ,Nil},; // DOCUMENTO DA TRASNFERENCIA
                        {"NVALORTRAN"        ,(cAliasP46)->P46_VLRDOC                     ,Nil},; // VALOR TRANSFERENCIA
                        {"CHIST100"          ,"TRANSF. P/ CONTA: "+Alltrim(aBancos[3])    ,Nil},; // HISTORICO
                        {"CBENEF100"         ,"TRANSF. P/ CONTA: "+Alltrim(aBancos[3])    ,Nil},; // BENEFICIARIO
                        {"NAGLUTINA"         ,2                                           ,Nil},; // 1=Sim;2=Não
                        {"NCTBONLINE"        ,2                                           ,Nil},; // 1=Sim;2=Não
                        {"DDATACRED"         ,DataValida(STOD((cAliasP46)->P46_DATA),.T.) ,Nil};  // DATA DO CREDITO                         
                    }
     
        aFINA100   := FWVetByDic(aFINA100, "SE5")

        MSExecAuto({|x,y,z| FinA100(x,y,z)},0,aFINA100,7) // 7=Transferencia entre contas

        If lMsErroAuto

            lRet    := .f.
            aErro   := GetAutoGRLog()
            cErro   := ""

            For n_Lin := 1 To Len(aErro)
                cErro += aErro[n_Lin] + CRLF
            Next n_Lin
        
            fErase( NomeAutoLog() )

            cMsRet  += cErro
        
        Else

            // Lancamentos contabeis
            aItensCTB := {}            													
			For nX := 1 To 2
			    aRetCTB	  := U_F0162920( 2 ,aItensCTB , aTransf[3] , P46->P46_TPDCCX, nX, .F.  )
            Next 
                                    
            if	aRetCTB[1]
                aRetCTB	:= U_F0162921( 2 ,aItensCTB	,cLoteCTB, P46->P46_DATA )		//Executa msExecAuto CTBA102
            Endif

            IF !aRetCTB[1]

                cMsRet  +=  "Falha ao gerar lançamento contabil"+ CRLF + aRetCTB[2]                                                                             
                               
            Else

                cMsRet  +=  "Movimentação SE5 e lancamentos contabeis realizados com sucesso!"                                                                               + CRLF +;
                            "Data - "   + DtoC( SE5->E5_DATA )  + " |Tipo - "       + SE5->E5_TIPO      + " |Valor - "  + cValtoChar(SE5->E5_VALOR) + CRLF +;
                            "Banco - "  + SE5->E5_BANCO         + " |Agência - "    + SE5->E5_AGENCIA   + " |Conta - "  + SE5->E5_CONTA             + CRLF             

            Endif 
            */           
        EndIf      
    Endif

    FwRestArea(aArea)

Return(lRet)
/*/{Protheus.doc} AnulaReg
            Mostra lançamentos referente a modalidade (Linha) posicionada
            Somente linhas válidas [ Fechamento e Lançamentos ] e não processadas
            Anula linhas marcadas [Markbrowse] após confirmação 

            Linhas ja processadas não podem ser anuladas

            Esta ação implica em novo envio de dados via Dealernet

@type 		static function
@author 	TOTVS
@since 		11/10/2025
@version 	12.1.2410
/*/
Static Function AnulaReg()
    Local aFields       as array  
    Local aCoors        as array  
    Local aColPedido    as array    
    Local cAliasMrk     as character
    Local cMarca        as character
    Local cQuery        as character
    Local cAliasCX      as character
    Local oTempTable    as object         
    Local oQryRCS       as object     
    Local oQryCX        as object     
    Local oDlgDet       as object         
    Local oFwLayerDet   as object         
    Local oBodyDet	    as object         
    Local oBrowse       as object 
    Local lcontinua     := .T. 
    Local aTotal        := aTail(aDados)
    Local dDataBkp      := dDataBase
    
    Private lprocess    := .F.  

    aCoors              := FwGetDialogSize()
    dDataBase           := aTotal[4] //Data base deve ser a data do caixa

    If Len(aDados) == 1 .AND. aDados[1][5] == "Total"
        Return(.T.)
    EndiF 
    
    if aDados[oFwBrwMaster:nAt  ,9] $ 'E/F'

        lprocess := .T.

        IF !(MsgYesNo("Se processado anteriormente, serão estornados os registros financeiro/contábil referentes a estes lançamentos, deseja continuar?"))
            lcontinua := .F.
        Endif

    Endif
        
    If lcontinua

        cAliasMrk       := GetNextAlias()

        oTempTable      := FWTemporaryTable():New(cAliasMrk)
        
        //Adiciona no array das colunas as que serão incluidas (Nome do Campo, Tipo do Campo, Tamanho, Decimais)
        aFields := {}
        aAdd(aFields, {"MRK_OK"     ,"C"                                        ,2                                              ,0                                              ,"Mark"                                     ,""                                          } )
        aAdd(aFields, {"MRK_EMP"    ,GetSX3Cache("P46_EMP"      ,"X3_TIPO" )    ,GetSX3Cache("P46_EMP"       ,"X3_TAMANHO" )    ,GetSX3Cache("P46_EMP"        ,"X3_DECIMAL" )   ,GetSX3Cache("P46_EMP"      ,"X3_TITULO" )  ,GetSX3Cache("P46_EMP"      ,"X3_PICTURE" )  } )
        aAdd(aFields, {"MRK_DIVIS"  ,GetSX3Cache("P46_DIVIS"    ,"X3_TIPO" )    ,GetSX3Cache("P46_DIVIS"     ,"X3_TAMANHO" )    ,GetSX3Cache("P46_DIVIS"      ,"X3_DECIMAL" )   ,GetSX3Cache("P46_DIVIS"    ,"X3_TITULO" )  ,GetSX3Cache("P46_DIVIS"    ,"X3_PICTURE" )  } )
        aAdd(aFields, {"MRK_FIL"    ,GetSX3Cache("P46_FIL"      ,"X3_TIPO" )    ,GetSX3Cache("P46_FIL"       ,"X3_TAMANHO" )    ,GetSX3Cache("P46_FIL"        ,"X3_DECIMAL" )   ,GetSX3Cache("P46_FIL"      ,"X3_TITULO" )  ,GetSX3Cache("P46_FIL"      ,"X3_PICTURE" )  } )
        aAdd(aFields, {"MRK_DATA"   ,GetSX3Cache("P46_DATA"     ,"X3_TIPO" )    ,GetSX3Cache("P46_DATA"      ,"X3_TAMANHO" )    ,GetSX3Cache("P46_DATA"       ,"X3_DECIMAL" )   ,GetSX3Cache("P46_DATA"     ,"X3_TITULO" )  ,GetSX3Cache("P46_DATA"     ,"X3_PICTURE" )  } )
        aAdd(aFields, {"MRK_CGC"    ,GetSX3Cache("P46_CGC"      ,"X3_TIPO" )    ,GetSX3Cache("P46_CGC"       ,"X3_TAMANHO" )    ,GetSX3Cache("P46_CGC"        ,"X3_DECIMAL" )   ,GetSX3Cache("P46_CGC"      ,"X3_TITULO" )  ,""  } )
        aAdd(aFields, {"MRK_CCTRAN" ,GetSX3Cache("P46_CCTRAN"   ,"X3_TIPO" )    ,GetSX3Cache("P46_CCTRAN"    ,"X3_TAMANHO" )    ,GetSX3Cache("P46_CCTRAN"     ,"X3_DECIMAL" )   ,GetSX3Cache("P46_CCTRAN"   ,"X3_TITULO" )  ,GetSX3Cache("P46_CCTRAN"   ,"X3_PICTURE" )  } )
        aAdd(aFields, {"MRK_NUMDOC" ,GetSX3Cache("P46_NUMDOC"   ,"X3_TIPO" )    ,GetSX3Cache("P46_NUMDOC"    ,"X3_TAMANHO" )    ,GetSX3Cache("P46_NUMDOC"     ,"X3_DECIMAL" )   ,GetSX3Cache("P46_NUMDOC"   ,"X3_TITULO" )  ,GetSX3Cache("P46_NUMDOC"   ,"X3_PICTURE" )  } )
        aAdd(aFields, {"MRK_VLRDOC" ,GetSX3Cache("P46_VLRDOC"   ,"X3_TIPO" )    ,GetSX3Cache("P46_VLRDOC"    ,"X3_TAMANHO" )    ,GetSX3Cache("P46_VLRDOC"     ,"X3_DECIMAL" )   ,GetSX3Cache("P46_VLRDOC"   ,"X3_TITULO" )  ,GetSX3Cache("P46_VLRDOC"   ,"X3_PICTURE" )  } )
        aAdd(aFields, {"MRK_NUMATR" ,GetSX3Cache("P46_NUMATR"   ,"X3_TIPO" )    ,GetSX3Cache("P46_NUMATR"    ,"X3_TAMANHO" )    ,GetSX3Cache("P46_NUMATR"     ,"X3_DECIMAL" )   ,GetSX3Cache("P46_NUMATR"   ,"X3_TITULO" )  ,GetSX3Cache("P46_NUMATR"   ,"X3_PICTURE" )  } )
        aAdd(aFields, {"MRK_MODALI" ,GetSX3Cache("P46_MODALI"   ,"X3_TIPO" )    ,GetSX3Cache("P46_MODALI"    ,"X3_TAMANHO" )    ,GetSX3Cache("P46_MODALI"     ,"X3_DECIMAL" )   ,GetSX3Cache("P46_MODALI"   ,"X3_TITULO" )  ,GetSX3Cache("P46_MODALI"   ,"X3_PICTURE" )  } )
        aAdd(aFields, {"MRK_PARCEL" ,GetSX3Cache("P46_PARCEL"   ,"X3_TIPO" )    ,GetSX3Cache("P46_PARCEL"    ,"X3_TAMANHO" )    ,GetSX3Cache("P46_PARCEL"     ,"X3_DECIMAL" )   ,GetSX3Cache("P46_PARCEL"   ,"X3_TITULO" )  ,GetSX3Cache("P46_PARCEL"   ,"X3_PICTURE" )  } )
        aAdd(aFields, {"MRK_VALPAR" ,GetSX3Cache("P46_VALPAR"   ,"X3_TIPO" )    ,GetSX3Cache("P46_VALPAR"    ,"X3_TAMANHO" )    ,GetSX3Cache("P46_VALPAR"     ,"X3_DECIMAL" )   ,GetSX3Cache("P46_VALPAR"   ,"X3_TITULO" )  ,GetSX3Cache("P46_VALPAR"   ,"X3_PICTURE" )  } )
        aAdd(aFields, {"MRK_HIST"   ,GetSX3Cache("P46_HIST"     ,"X3_TIPO" )    ,GetSX3Cache("P46_HIST"      ,"X3_TAMANHO" )    ,GetSX3Cache("P46_HIST"       ,"X3_DECIMAL" )   ,GetSX3Cache("P46_HIST"     ,"X3_TITULO" )  ,GetSX3Cache("P46_HIST"     ,"X3_PICTURE" )  } )
        aAdd(aFields, {"MRK_IDRET"  ,GetSX3Cache("P46_IDRET"    ,"X3_TIPO" )    ,GetSX3Cache("P46_IDRET"     ,"X3_TAMANHO" )    ,GetSX3Cache("P46_IDRET"      ,"X3_DECIMAL" )   ,GetSX3Cache("P46_IDRET"    ,"X3_TITULO" )  ,GetSX3Cache("P46_IDRET"    ,"X3_PICTURE" )  } )
        aAdd(aFields, {"MRK_RECP46" ,"N"                                        ,10                                             ,0                                              ,"RECNO"                                    ,"9999999999"                                } )

        //Define as colunas usadas
        oTempTable:SetFields( aFields )
        
        //Cria índice com colunas setadas anteriormente
        oTempTable:AddIndex("1", {"MRK_EMP" ,"MRK_DIVIS"  ,"MRK_FIL"    ,"MRK_DATA" ,"MRK_MODALI" ,"MRK_NUMDOC" ,"MRK_PARCEL"} )

        //Efetua a criação da tabela
        oTempTable:Create()
        
        //Dados Fechamento
        cQuery      := " SELECT     P46_EMP     ,P46_DIVIS  ,P46_FIL    ,P46_DTCAIX ,P46_CGC   ,P46_NUMDOC  ,P46_VLRDOC     ,   "
        cQuery      += "            P46_NUMATR  ,P46_MODALI ,P46_PARCEL ,P46_VALPAR ,P46_HIST  ,P46_CCTRAN  ,P46_IDRET      ,   "
        cQuery      += "            P46.R_E_C_N_O_ AS RECP46                                                                    "

        cQuery      += " FROM " +   RetSqlName("P46") + " P46                                                                   "

        cQuery      += " WHERE      P46_FILIAL      =   ?                                                                       "
        cQuery      += "        AND P46_EMP         =   ?                                                                       "
        cQuery      += "        AND P46_DIVIS       =   ?                                                                       "
        cQuery      += "        AND P46_TPDCCX      =   ?                                                                       "
        cQuery      += "        AND P46_FIL         =   ?                                                                       "
        cQuery      += "        AND P46_DTCAIX      =   ?                                                                       "
        cQuery      += "        AND P46_MODALI      =   ?                                                                       "
        cQuery      += "        AND P46_STAREC      =   '1'                                                                     "
        cQuery      += "        AND P46_STATUS      <>  'A'                                                                     "
        cQuery      += "        AND P46_TPDCCX      =   'LC'                                                                    "
        cQuery      += "        AND P46.D_E_L_E_T_  =   ' '                                                                     "

        cQuery      += " ORDER BY   P46_EMP ,P46_DIVIS  ,P46_FIL    ,P46_DTCAIX  ,P46_MODALI ,P46_NUMDOC ,P46_PARCEL            "

        cQuery 	    := ChangeQuery( cQuery )

	    oQryRCS 	:= FWPreparedStatement():New( cQuery )

        oQryRCS:SetString( 1	,aDados[oFwBrwMaster:nAt][1]        )
	    oQryRCS:SetString( 2	,aDados[oFwBrwMaster:nAt][1]	    )
        oQryRCS:SetString( 3	,aDados[oFwBrwMaster:nAt][2]	    )
        oQryRCS:SetString( 4	,"LC"	                            )
        oQryRCS:SetString( 5	,aDados[oFwBrwMaster:nAt][3]	    )
        oQryRCS:SetString( 6	,DTOS(aDados[oFwBrwMaster:nAt][4])	)
        oQryRCS:SetString( 7	,aDados[oFwBrwMaster:nAt][5]        )

	    cAliasRCS   := MPSYSOpenQuery( oQryRCS:GetFixQuery()        )
      
        While (cAliasRCS)->(!EOF())

            RecLock( cAliasMrk  ,.t.)
                (cAliasMrk)->MRK_EMP     := (cAliasRCS)->P46_EMP              
                (cAliasMrk)->MRK_DIVIS   := (cAliasRCS)->P46_DIVIS              
                (cAliasMrk)->MRK_FIL     := (cAliasRCS)->P46_FIL              
                (cAliasMrk)->MRK_DATA    := StoD( (cAliasRCS)->P46_DTCAIX )      
                (cAliasMrk)->MRK_CGC     := (cAliasRCS)->P46_CGC              
                (cAliasMrk)->MRK_CCTRAN  := (cAliasRCS)->P46_CCTRAN 
                (cAliasMrk)->MRK_NUMDOC  := (cAliasRCS)->P46_NUMDOC          
                (cAliasMrk)->MRK_VLRDOC  := (cAliasRCS)->P46_VLRDOC            
                (cAliasMrk)->MRK_NUMATR  := (cAliasRCS)->P46_NUMATR            
                (cAliasMrk)->MRK_MODALI  := (cAliasRCS)->P46_MODALI            
                (cAliasMrk)->MRK_PARCEL  := (cAliasRCS)->P46_PARCEL            
                (cAliasMrk)->MRK_VALPAR  := (cAliasRCS)->P46_VALPAR            
                (cAliasMrk)->MRK_HIST    := (cAliasRCS)->P46_HIST 
                (cAliasMrk)->MRK_IDRET   := (cAliasRCS)->P46_IDRET    
                (cAliasMrk)->MRK_RECP46  := (cAliasRCS)->RECP46
            (cAliasMrk)->( msUnLock() )

            (cAliasRCS)->(DbSkip())
        EndDo

        (cAliasRCS)->(DbCloseArea())
        FreeObj( oQryRCS )

        //FECHAMENTO
        cQuery      := " SELECT     P46_EMP     ,P46_DIVIS  ,P46_FIL    ,P46_DTCAIX ,P46_CGC    ,P46_NUMDOC ,P46_NUMATR     ,   "
        cQuery      += "            P46_MODALI  ,P46_VALPAR ,P46_IDLOTE ,P46_TXTCXC ,P46_HIST   ,P46_VLRDOC ,P46_PARCEL     ,   "   
        cQuery      += "            P46.R_E_C_N_O_ AS RECP46,P46_CCTRAN ,P46_IDRET                                              "

        cQuery      += " FROM " +   RetSqlName("P46") + " P46                                                                   "

        cQuery      += " WHERE       P46_FILIAL      =  ?                                                                       "
        cQuery      += "         AND P46_EMP         =  ?                                                                       "
        cQuery      += "         AND P46_DIVIS       =  ?                                                                       "
        cQuery      += "         AND P46_TPDCCX      =  ?                                                                       "
        cQuery      += "         AND P46_FIL         =  ?                                                                       "
        cQuery      += "         AND P46_DTCAIX      =  ?                                                                       "
        cQuery      += "         AND P46_MODALI      =  ?                                                                       "
        cQuery      += "         AND P46_STAREC      =  '1'                                                                     "
        cQuery      += "        AND P46_STATUS      <>  'A'                                                                     "
        cQuery      += "         AND P46_TPDCCX      =  'CX'                                                                    "
        cQuery      += "         AND P46.D_E_L_E_T_  =  ' '                                                                     "

        cQuery      += " ORDER BY    P46_EMP ,P46_DIVIS  ,P46_FIL    ,P46_DTCAIX    ,P46_MODALI                                 "

        cQuery      := ChangeQuery( cQuery )

	    oQryCX      := FWPreparedStatement():New( cQuery )

        oQryCX:SetString( 1	,aDados[oFwBrwMaster:nAt][1]	    )
	    oQryCX:SetString( 2	,aDados[oFwBrwMaster:nAt][1]	    )
        oQryCX:SetString( 3	,aDados[oFwBrwMaster:nAt][2]	    )
        oQryCX:SetString( 4	,"CX"	                            )
        oQryCX:SetString( 5	,aDados[oFwBrwMaster:nAt][3]	    )
        oQryCX:SetString( 6	,DTOS(aDados[oFwBrwMaster:nAt][4])	)
        oQryCX:SetString( 7	,aDados[oFwBrwMaster:nAt][5]	    )

	    cAliasCX    := MPSYSOpenQuery( oQryCX:GetFixQuery()     )

        While (cAliasCX)->(!EOF())

            RecLock( cAliasMrk  ,.t.)
                (cAliasMrk)->MRK_EMP     := (cAliasCX)->P46_EMP              
                (cAliasMrk)->MRK_DIVIS   := (cAliasCX)->P46_DIVIS              
                (cAliasMrk)->MRK_FIL     := (cAliasCX)->P46_FIL              
                (cAliasMrk)->MRK_DATA    := StoD( (cAliasCX)->P46_DTCAIX )      
                (cAliasMrk)->MRK_CGC     := (cAliasCX)->P46_CGC  
                (cAliasMrk)->MRK_CCTRAN  := (cAliasCX)->P46_CCTRAN                              
                (cAliasMrk)->MRK_NUMDOC  := (cAliasCX)->P46_NUMDOC          
                (cAliasMrk)->MRK_VLRDOC  := (cAliasCX)->P46_VLRDOC            
                (cAliasMrk)->MRK_NUMATR  := (cAliasCX)->P46_NUMATR            
                (cAliasMrk)->MRK_MODALI  := (cAliasCX)->P46_MODALI            
                (cAliasMrk)->MRK_PARCEL  := (cAliasCX)->P46_PARCEL            
                (cAliasMrk)->MRK_VALPAR  := (cAliasCX)->P46_VALPAR            
                (cAliasMrk)->MRK_HIST    := (cAliasCX)->P46_HIST
                (cAliasMrk)->MRK_IDRET   := (cAliasCX)->P46_IDRET   
                (cAliasMrk)->MRK_RECP46  := (cAliasCX)->RECP46             
            (cAliasMrk)->( msUnLock() )

            (cAliasCX)->(DbSkip())
        EndDo

        (cAliasCX)->( DbCloseArea() )
        FreeObj( oQryCX )
        //---

        oDlgDet := TDialog():New(aCoors[1],aCoors[2],aCoors[3]/1.3,aCoors[4]/1.3,"Anulação de Dados - Integração Dealernet",,,,,,,,,.T.)

        oFwLayerDet := FwLayer():New()
        oFwLayerDet:init(oDlgDet,.F.)

        oFwLayerDet:addLine("BODY", 100, .F.)
        oFwLayerDet:addCollumn("FULL", 100, .T., "BODY")

        oFwLayerDet:addWindow("FULL", "WINB", "Dados Válidos - [Recebidos com Sucesso]", 100, .F., .T., {||},"BODY",)
        oBodyDet := oFwLayerDet:getWinPanel("FULL", "WINB", "BODY")

        aColPedido 	:= TTPedCols(aFields)

        //Cria Markbrowser
        oBrowse := FWMarkBrowse():New()
		oBrowse:SetDescription("Seleção de Dados - Anulação da Integração Dealernet")       

		oBrowse:SetTemporary(.T.)
		oBrowse:SetAlias(cAliasMrk)		
		oBrowse:SetFieldMark("MRK_OK")
		oBrowse:SetMark(cMarca)
		oBrowse:SetColumns(aColPedido)
		oBrowse:SetOnlyFields({})		
		oBrowse:oBrowse:SetUseFilter()
		oBrowse:DisableDetails()

        cMarca  := oBrowse:Mark()

		oBrowse:AddButton("Anular Marcados"		,{|| AnulaCnf( cAliasMrk ,cMarca ) ,;
                                                     oDlgDet:End() }                    ,0, 2 ) 

		oBrowse:AddButton("Sair"		        ,{|| oDlgDet:End()                  }   ,0, 2 ) 

		oBrowse:Activate(oBodyDet)
        oDlgDet:Activate(,,,.T.)
        oTempTable:Delete()

    Endif

    dDataBase := dDataBkp //Restaura a data base

Return(.t.)
/*/{Protheus.doc} AnulaCnf
            Executa anulação dos registros marcados e atualiza array aDados

@type 		static function
@author 	TOTVS
@since 		11/10/2025
@version 	12.1.2410
/*/
Static Function AnulaCnf( cAliasMrk     as character    ,;
                          cMarca        as character     ;
                        )
    Local cMsgAnul    as character 
    Local lcontinua   as logical
            
    Private cMsgRet   as character
    Private dDataCx   as date                       

    If MsgYesNo( "Esta ação irá anular os registros marcados e não poderá ser defeita!" + CRLF +;
                  "Executar a anulação?"    ,"Atenção")

        Begin Transaction

            cMsgAnul    := "Registro Anulado por ação do Usuário - " + RetCodUsr()  + CRLF
            dDataCx     := (cAliasMrk)->MRK_DATA
            cMsgRet     := ""

            (cAliasMrk)->( dbGoTop() )
            Do While (cAliasMrk)->( !EoF() )

                if (cAliasMrk)->MRK_OK == cMarca

                    IF lprocess
                        MsgRun("Estornando financeiro e contábil...", "Aguarde", {|| lcontinua := fExcFinCtb((cAliasMrk)->MRK_RECP46,@cMsgRet) })
                    Else
                        lcontinua := .T.
                    Endif

                    If lcontinua

                        P46->( dbGoTo( (cAliasMrk)->MRK_RECP46 ) )
                        RecLock( "P46"  ,.F.)
                            P46->P46_STATUS     := "A"
                            P46->P46_DATPRC		:= date()
                            P46->P46_HORPRC		:= time()
                            P46->P46_MSGPRC		:= P46->P46_MSGPRC + F01DealE( ""	,""	,"xVisZZR"	,""	,.f.) + cMsgAnul                                                
                        P46->( msUnLock() )

                    Else
                        MsgInfo(cMsgRet,"NÃO FOI POSSÍVEL ANULAR OS REGISTROS")
                        Disarmtransaction()
                        Exit
                    EndIf           
                Endif
                (cAliasMrk)->( dbSkip() )
            Enddo

        End Transaction

        If lcontinua
            MsgInfo( "Anulação de registros realizado !" ,"Sucesso")  
        Endif

        //Atualizar dados da tela
        MsAguarde({|| aDados := MontaDados(aPergs)}, "Atualizando dados", "Aguarde...") 
        oFwBrwMaster:SetArray(aDados)
        
    Else
        MsgInfo("Ação Abortada pelo usuário","Atenção")
    Endif

Return(.t.)
/*/{Protheus.doc} AnalizEnv
             Mostra lançamentos referente a modalidade (Linha) posicionada    
             Exibe todas as linhas enviadas 

             Sem ação somente exibição e análise [Browser]

@type 		static function
@author 	TOTVS
@since 		11/10/2025
@version 	12.1.2410
/*/                         
Static Function AnalizEnv()   
    Local aCoors            as array 
    Local aColunas          as array
    Local aAux              as array 
    Local cQuery            as character     
    Local cAliasRCS         as character        
    Local oQryRCS           as object 
    Local oFWLayer          as object 
    Local oHeader_R         as object 
    Local oButton1          as object  
    Local oButton2          as object      
    Local oRodaPe_C         as object 
    Local oRodaPe_D         as object 
    Local oBody             as object 
    Local aTotal            := aTail(aDados)
    Local dDataBkp          := dDataBase

    Private oFwBrwHist
    Private aHistReg
    Private cMemoREC        as character
    Private cMemoPRC        as character    
    Private oDlgHst         as object 
    Private oMemo_REC       as object      
    Private oMemo_PRC       as object 

    dDataBase := aTotal[4] //Data base deve ser a data do caixa

    If Len(aDados) == 1 .AND. aDados[1][5] == "Total"
        Return(.T.)
    EndiF     

    aCoors        := FwGetDialogSize()
    
    //Dados Fechamento
    cQuery      := " SELECT     P46_EMP     ,P46_DIVIS  ,P46_FIL    ,P46_DTCAIX ,P46_CGC    ,P46_NUMDOC  ,P46_VLRDOC    ,   "
    cQuery      += "            P46_NUMATR  ,P46_MODALI ,P46_PARCEL ,P46_VALPAR ,P46_HIST   ,P46_TPDCCX  ,P46_CCTRAN    ,   "
    cQuery      += "            P46.R_E_C_N_O_ AS RECP46,P46_IDRET                                                          "

    cQuery      += " FROM " +   RetSqlName("P46") + " P46                                                                   "

    cQuery      += " WHERE      P46_FILIAL      =   ?                                                                       "
    cQuery      += "        AND P46_EMP         =   ?                                                                       "
    cQuery      += "        AND P46_DIVIS       =   ?                                                                       "
    cQuery      += "        AND P46_FIL         =   ?                                                                       "
    cQuery      += "        AND P46_DTCAIX      =   ?                                                                       "
    cQuery      += "        AND P46_MODALI      =   ?                                                                       "    
    cQuery      += "        AND P46.D_E_L_E_T_  =   ' '                                                                     "

    cQuery      += " ORDER BY   P46_EMP ,P46_DIVIS  ,P46_FIL    ,P46_DTCAIX  ,P46_MODALI ,P46_NUMDOC ,P46_PARCEL            "

    cQuery 	    := ChangeQuery( cQuery )

    oQryRCS 	:= FWPreparedStatement():New( cQuery )

    oQryRCS:SetString( 1	,aDados[oFwBrwMaster:nAt][1]	    )
    oQryRCS:SetString( 2	,aDados[oFwBrwMaster:nAt][1]	    )
    oQryRCS:SetString( 3	,aDados[oFwBrwMaster:nAt][2]	    )
    oQryRCS:SetString( 4	,aDados[oFwBrwMaster:nAt][3]	    )
    oQryRCS:SetString( 5	,DtoS(aDados[oFwBrwMaster:nAt][4])  )
    oQryRCS:SetString( 6	,aDados[oFwBrwMaster:nAt][5]        )

    cAliasRCS   := MPSYSOpenQuery( oQryRCS:GetFixQuery()        )

    aHistReg    := {}
    
    
    While (cAliasRCS)->(!EOF())

        P46->( dbGoTo(  (cAliasRCS)->RECP46 ) )
        aAux    := {}
               
        aAdd( aAux  ,(cAliasRCS)->P46_TPDCCX         )  //01 
        aAdd( aAux  ,(cAliasRCS)->P46_EMP            )  //02
        aAdd( aAux  ,(cAliasRCS)->P46_DIVIS          )  //03            
        aAdd( aAux  ,(cAliasRCS)->P46_FIL            )  //04                  
        aAdd( aAux  ,StoD( (cAliasRCS)->P46_DTCAIX ) )  //05               
        aAdd( aAux  ,(cAliasRCS)->P46_CGC            )  //06 
        aAdd( aAux  ,(cAliasRCS)->P46_CCTRAN         )  //07              
        aAdd( aAux  ,(cAliasRCS)->P46_NUMDOC         )  //08                          
        aAdd( aAux  ,(cAliasRCS)->P46_VLRDOC         )  //09                  
        aAdd( aAux  ,(cAliasRCS)->P46_NUMATR         )  //10                   
        aAdd( aAux  ,(cAliasRCS)->P46_MODALI         )  //11               
        aAdd( aAux  ,(cAliasRCS)->P46_PARCEL         )  //12                   
        aAdd( aAux  ,(cAliasRCS)->P46_VALPAR         )  //13               
        aAdd( aAux  ,(cAliasRCS)->P46_HIST           )  //14            
        aAdd( aAux  ,(cAliasRCS)->RECP46             )  //15
        aAdd( aAux  ,(cAliasRCS)->P46_IDRET          )  //16   
        aAdd( aAux  ,P46->P46_STAREC                 )  //17 
        aAdd( aAux  ,P46->P46_STATUS                 )  //18 
        aAdd( aAux  ,P46->P46_MSGREC                 )  //19   
        aAdd( aAux  ,P46->P46_MSGPRC                 )  //20            
            

        aAdd( aHistReg  ,aAux )

        (cAliasRCS)->(DbSkip())
    EndDo

    (cAliasRCS)->(DbCloseArea())
    FreeObj( oQryRCS )
    //---

    if Len( aHistReg ) > 0 
        oDlgHst := TDialog():New(aCoors[1],aCoors[2],aCoors[3]/1.1,aCoors[4]/1.1,"Análise de Dados - Integração Dealernet",,,,,,,,,.T.)

        oFwLayer := FwLayer():New()
        oFwLayer:init(oDlgHst,.F.)

        //----HEADER----------------------------------------------------------------
        oFWLayer:addLine("HEADER", 17, .F.)
        oFWLayer:addCollumn("RIGHT", 100, .T., "HEADER")

        oFWLayer:addWindow("RIGHT", "WINH_R", "Ações", 100, .F., .T., {||},"HEADER",)

        oHeader_R   := oFWLayer:getWinPanel("RIGHT", "WINH_R", "HEADER")

        //---
        oButton1    := TButton():New( 002, 002, "Anular Posicionado"    ,oHeader_R,{|| AnulaPos(aHistReg[oFwBrwHist:nAt,15]) ,oDlgHst:End() }   ,65,10,,,.F.,.T.,.F.,,.F.,,,.F.  )   
        oButton2    := TButton():New( 002, 077, "Sair"                  ,oHeader_R,{|| oDlgHst:end()}                                           ,65,10,,,.F.,.T.,.F.,,.F.,,,.F.  )   
        //--------------------------------------------------------------------------

        //----BODY------------------------------------------------------------------
        oFWLayer:addLine("BODY", 50, .F.)
        oFWLayer:addCollumn("FULL", 100, .T., "BODY")

        oFWLayer:addWindow("FULL", "WINB", "Grid", 100, .F., .T., {||},"BODY",)
        oBody := oFWLayer:getWinPanel("FULL", "WINB", "BODY")
        //--------------------------------------------------------------------------

        //----RODAPE------------------------------------------------------------------
        oFWLayer:addLine("RODAPE", 40, .F.)
        oFWLayer:addCollumn("REC", 50, .T., "RODAPE")
        oFWLayer:addCollumn("PRC", 50, .T., "RODAPE")

        oFWLayer:addWindow("REC", "WINC", "Log - Recebimento"   , 100, .F., .T., {||},"RODAPE",)
        oFWLayer:addWindow("PRC", "WIND", "Log - Processamento" , 100, .F., .T., {||},"RODAPE",)
        oRodaPe_C := oFWLayer:getWinPanel("REC", "WINC", "RODAPE")
        oRodaPe_D := oFWLayer:getWinPanel("PRC", "WIND", "RODAPE")

        cMemoREC    := ""
        cMemoPRC    := ""

        @ 02,02 GET oMemo_REC VAR cMemoREC MEMO SIZE 350,85 OF oRodaPe_C PIXEL  READONLY 
        @ 02,02 GET oMemo_PRC VAR cMemoPRC MEMO SIZE 350,85 OF oRodaPe_D PIXEL  READONLY
        //--------------------------------------------------------------------------
    
        oFwBrwHist := FWBrowse():New(oBody)
        oFwBrwHist:DisableFilter()
        oFwBrwHist:DisableConfig()
        oFwBrwHist:DisableReport()
        oFwBrwHist:DisableSeek()
        oFwBrwHist:DisableSaveConfig()

        oFwBrwHist:SetDataArrayoBrowse()  //Define utilização de array

        oFwBrwHist:SetArray(aHistReg)

        //LEGENDA
        /*Recebimento
        //Regra 
        //  [P46_STAREC = "1"] -- OK                - VERDE
        //  [P46_STAREC = "9"] -- FALHA RECEBIMENTO - VERMELHO
        */

        oFwBrwHist:AddLegend( "aHistReg[oFwBrwHist:nAt,17] == '1'"  ,"GREEN"    ,"Recebido Sucesso  "           ,"001" ) 
        oFwBrwHist:AddLegend( "aHistReg[oFwBrwHist:nAt,17] == '9'"  ,"RED"      ,"Falha Recebimento "           ,"001" ) 
        //Coluna
        oFwBrwHist:aColumns[1]:cTitle := "Recebimento"

        /*Processamento
        //Regra
        //  [P46_STATUS = "1"]          -- OK (Não Processado)       --  AMARELO 
        //  [P46_STATUS = "F" ou "1" ]  -- OK (Processado Sucesso)   --  VERDE 
        //  [P46_STATUS = "9"]          -- Erro (Recebimento)        --  ROSA
        //  [P46_STATUS = "E"]          -- Erro (Processamento)      --  VERMELHO
        //  [P46_STATUS = "A"]          -- Anulado                   --  ROXO
        */

        oFwBrwHist:AddLegend( "aHistReg[oFwBrwHist:nAt,18] == '1'"          ,"YELLOW"       ,"OK (Não Processado)"      ,"002" ) 
        oFwBrwHist:AddLegend( "aHistReg[oFwBrwHist:nAt,18] == 'F'"          ,"GREEN"        ,"OK (Processado Sucesso)"  ,"002" )  
        oFwBrwHist:AddLegend( "aHistReg[oFwBrwHist:nAt,18] == '9'"          ,"BLACK"        ,"Erro (Recebimento)"       ,"002" ) 
        oFwBrwHist:AddLegend( "aHistReg[oFwBrwHist:nAt,18] == 'E'"          ,"RED"          ,"Erro (Processamento)"     ,"002" ) 
        oFwBrwHist:AddLegend( "aHistReg[oFwBrwHist:nAt,18] == 'A'"          ,"BR_VIOLETA"   ,"Anulado"                  ,"002" ) 

        //Coluna
        oFwBrwHist:aColumns[2]:cTitle := "Processamento"
        //------

        oFwBrwHist:SetChange( {|| nLineHst := oFwBrwHist:nAt,AtuErrMstr("HIST") } )

        aColunas := fMontaHead("HIST")

        oFwBrwHist:Activate()
        oDlgHst:Activate(,,,.T.)

    Else

        MsgInfo( "Não existe dados para análises"   ,"Atenção" )

    Endif

    dDataBase := dDataBkp //Restaura a data base

Return(.t.)
/*/{Protheus.doc} AnulaPos
            
    Executa anulação dos registros marcados e atualiza array aDados

@type 		static function
@author 	TOTVS
@since 		11/10/2025
@version 	12.1.2410
/*/
Static Function AnulaPos( nRecP46   as numeric )
    
    Local cMsgAnul    as character
    Local lprocess    as logical
    Local lcontinua   := .T.
        
    Private dDataCx   as date 
    Private cMsgRet   as character
    
    P46->( dbGoTo( nRecP46 ) )   

    if Alltrim(P46->P46_STATUS) == "F"

        lprocess := .T.

        IF !(MsgYesNo("Este caixa ja foi processado e gerou registros financeiro/contábil, deseja continuar?"))
            lcontinua := .F.
        Endif

    Endif

    If lcontinua

        If MsgYesNo( "Esta ação irá anular o registro posicionado e não poderá ser defeita!" + CRLF +;
                    "Executar a anulação?"    ,"Atenção")

            Begin Transaction

                cMsgAnul    := "Registro anulado por ação do Usuário - " + RetCodUsr() + CRLF
                dDataCx     := P46->P46_DATA
                cMsgRet     := ""

                IF lprocess
                    MsgRun("Estornando financeiro e contábil...", "Aguarde", {|| lcontinua := fExcFinCtb(nRecP46,@cMsgRet) })
                Else
                    lcontinua := .T.
                Endif

                If lcontinua

                    RecLock( "P46"  ,.F.)
                        P46->P46_STATUS     := "A"
                        P46->P46_DATPRC		:= date()
                        P46->P46_HORPRC		:= time()
                        P46->P46_MSGPRC		:= P46->P46_MSGPRC + F01DealE( ""	,""	,"xVisZZR"	,""	,.f.) + cMsgAnul                                          
                    P46->( msUnLock() )            

                    //Atualiza os dados da tela
                    MsAguarde({|| aDados := MontaDados(aPergs)}, "Atualizando dados", "Aguarde...") 
                
                    MsgInfo( "Anulação de registro realizado !" ,"Sucesso")

                Else
                    MsgInfo(cMsgRet,"NÃO FOI POSSÍVEL ANULAR OS REGISTROS")
                    Disarmtransaction()
                EndIf     
            End Transaction                       
        Else
            MsgInfo( "Ação Abortada pelo usuário","Atenção")
        Endif
    Else
        MsgInfo( "Não é possível anular dados processados" + CRLF +;
                 "Dados gerados no módulo Financeiro" ,"Atenção")
    Endif

Return(.t.)
/*/{Protheus.doc} TTPedCols
            Colunas Markbrowse

@type 		static function
@author 	TOTVS
@since 		11/10/2025
@version 	12.1.2410
/*/
Static Function TTPedCols(aStrPedid)
	Local nCol 			:= 0
	Local nX 			:= 0
	Local aColPed 		:= {}
	Local cRemovCpo 	:=  "MRK_OK;MRK_RECP46;MRK_MSGREC;MRK_MSGPRC"

	nCol := 1
	For nx := 1 to Len(aStrPedid)
		If !(aStrPedid[nX,1] $ cRemovCpo)
			AAdd(aColPed,FWBrwColumn():New())
			aColPed[nCol]:SetData(&("{||"+aStrPedid[nX,1]+"}"))
			aColPed[nCol]:SetTitle(aStrPedid[nX,5])
			aColPed[nCol]:SetPicture(aStrPedid[nX,6])
			aColPed[nCol]:SetType(aStrPedid[nX,2])
			aColPed[nCol]:SetSize(aStrPedid[nX,3])
			aColPed[nCol]:SetReadVar(aStrPedid[nX,1])
			nCol++
		Endif
	Next nX

Return aColPed
/*/{Protheus.doc} AtuErrMstr
            Atualiza mensagens

@type 		static function
@author 	TOTVS
@since 		11/10/2025
@version 	12.1.2410
/*/
Static Function AtuErrMstr( cTipo   as character )

    if cTipo    == "MASTER"

        oSay:cCaption   := aDados[nLinePos][Len(aDados[nLinePos])]
        oDlgFch:Refresh()

    Elseif cTipo    == "HIST"

        cMemoREC    := aHistReg[nLineHst][19]
        cMemoPRC    := aHistReg[nLineHst][20]

        oMemo_REC:Refresh()
        oMemo_PRC:Refresh()

        oDlgHst:Refresh()

    Endif

Return(.t.)
/*/{Protheus.doc} F01DealE
			Imprime mensagem no console
			
@type       Static Function 
@author     TOTVS
@since      19/10/2025
@version 	12.1.2410
@project	CAOA
/*/
Static Function F01DealE(   cMsgHlp		as character		,;
						    cMsgSol		as character		,;
						    cRotina		as character		,;
						    cTipo		as character		,;
						    lPrtConsole	as logical			 ;
					    )
	Local cStampFSW		as character
	Local xQuebra		

	Default cMsgHlp		:= ""
	Default cMsgSol		:= ""
	Default cRotina		:= ""
	Default cTipo 		:= ""
	Default lPrtConsole	:= .f.

	if cTipo	== "T"
		xQuebra	:= " "	
	Else
		xQuebra	:= CRLF
	Endif
	
	cStampFSW			:=  xQuebra + "[" + cRotina + "] - " + DtoC( date() ) + " | " + time() + xQuebra			

	if lPrtConsole
		Conout( cStampFSW + cMsgHlp + CRLF + CRLF + cMsgSol)
	Endif

Return( cStampFSW )					  

/*/{Protheus.doc} fGetCnt
			
@type       Static Function 
@author     TOTVS
@since      17/04/2026
@version 	12.1.2410
@project	CAOA
/*/

Static Function fGetCnt(cTpMov,cCntDebit,cCntCredit)

    IF Alltrim(cTpMov) == "CX" .or. Alltrim(cTpMov) == "FC" //Fechamento de caixa

        cCntCredit := P46->P46_CCTRAN 
        cCntDebit  := P46->P46_CODRAZ
        
    Endif

    IF Alltrim(cTpMov) == "LC" //Fechamento de caixa

        cCntCredit := P46->P46_CODRAZ
        cCntDebit := Posicione("SED", 1, xFilial("SED") + "10108","ED_CONTA") 
            
    Endif

Return Nil 

/*/{Protheus.doc} fExcFinCtb

Esta funcao estorna os titulos e lanc. contabeis na anulacao do registro P46

@type       Static Function 
@author     Gilvan Reis
@since      23/04/2026
@version 	12.1.2410
@project	CAOA
/*/
Static Function fExcFinCtb(_nRECP46,cMsgRet)

    Local nAux
    Local lRet      := .T. 
    Local n_Lin     
    Local cErro     := "" 
    Local cSe1Area  := SE1->(FwGetArea())   
    Local cSe5Area  := SE5->(FwGetArea())
    
    Private aRetCTB         := {}
    Private aErro           := {}
    Private lMsHelpAuto 	:= .T.
	Private lAutoErrNoFile 	:= .T.
	Private lMsErroAuto 	:= .F.
    	
    P46->(dbGoTo(_nRECP46))

    /* 
       Registros de parcelamento não sao processados no fechamento de caixa
       O fechamento sempre ocorre pelo valor total do documento
    */
    IF !Empty(P46->P46_PARCEL)

        IF Val(P46->P46_PARCEL) > 1 
            lRet   := .T.
          Return lRet
        Endif
    Endif
    
    dbSelectArea("SE1")
    SE1->(DbOrderNickName("ID230SE1A"))
    If SE1->( msSeek( FWxFilial("SE1") + P46->P46_ID ) )

        If !Empty( SE1->E1_NUMBOR )	//Título em borderô - Realizar a transferência antes da exclusão
                        
            cBanco      := ""
            cAgencia    := ""
            cConta      := ""
            cNumBco     := ""
            aTitSE1  	:= {}
            lBordero	:= .t.            
            cBordero	:= SE1->E1_NUMBOR
            cPortado	:= SE1->E1_PORTADO

            AAdd( aTitSE1   ,{ "E1_PREFIXO" ,SE1->E1_PREFIXO                           		,NIL } )
            AAdd( aTitSE1   ,{ "E1_NUM"     ,SE1->E1_NUM                               		,NIL } )
            AAdd( aTitSE1   ,{ "E1_PARCELA" ,SE1->E1_PARCELA                           		,NIL } )
            AAdd( aTitSE1   ,{ "E1_TIPO"   	,SE1->E1_TIPO                              		,NIL } )
            AAdd( aTitSE1	,{ "AUTDATAMOV"	,dDataBase                                   	,Nil } )
            AAdd( aTitSE1	,{ "AUTBANCO"	,PadR( cBanco   ,TamSX3("A6_COD")[1]		)   ,Nil } )
            AAdd( aTitSE1	,{ "AUTAGENCIA"	,PadR( cAgencia	,TamSX3("A6_AGENCIA")[1]	)   ,Nil } )
            AAdd( aTitSE1	,{ "AUTCONTA"	,PadR( cConta   ,TamSX3("A6_NUMCON")[1]		)   ,Nil } )
            AAdd( aTitSE1	,{ "AUTSITUACA"	,PadR( "0"      ,TamSX3("E1_SITUACA")[1]	)   ,Nil } )
            AAdd( aTitSE1	,{ "AUTNUMBCO"	,PadR( cNumBco  ,TamSX3("E1_NUMBCO")[1]		)   ,Nil } )
            AAdd( aTitSE1	,{ "AUTGRVFI2"	,.T.											,Nil } )			
                        
            MsExecAuto({|operacao, titulo| FINA060(operacao,titulo)}, 2, aTitSE1)

            If lMsErroAuto

                lRet  	    := .F.
                aLogAuto 	:= GetAutoGRLog()
                cLogTxt  	:= "Falha na execução da Rotina Automática - FINA060 " + CRLF + CRLF
                        
                For nAux := 1 To Len(aLogAuto)
                    cLogTxt += aLogAuto[nAux] + CRLF
                Next

                cLogTxt	+= CRLF + CRLF + "PROCESSO ABORTADO!"

                fErase(NomeAutoLog())  

                cMsgRet	:= cLogTxt
            Else

                if Empty( SE1->E1_IDCNAB ) 						

                    aTitSE1  	:= {}
                    nOpc		:= 5
                            
                    AAdd( aTitSE1   	,{ "E1_PREFIXO" ,SE1->E1_PREFIXO		,NIL } )
                    AAdd( aTitSE1   	,{ "E1_NUM"     ,SE1->E1_NUM    		,NIL } )
                    AAdd( aTitSE1   	,{ "E1_PARCELA" ,SE1->E1_PARCELA		,NIL } )
                    AAdd( aTitSE1   	,{ "E1_TIPO"   	,SE1->E1_TIPO   		,NIL } )
                    AAdd( aTitSE1   	,{ "E1_NATUREZ"	,SE1->E1_NATUREZ   		,NIL } )
                    AAdd( aTitSE1   	,{ "E1_CLIENTE" ,SE1->E1_CLIENTE 	 	,NIL } )
                    AAdd( aTitSE1   	,{ "E1_LOJA"   	,SE1->E1_LOJA   		,NIL } )
                           
                    MsExecAuto( { |x,y| FINA040(x,y)}	,aTitSE1	,nOpc )  

                    If lMsErroAuto	

                        lRet  	    := .F.
                        aLogAuto 	:= GetAutoGRLog()
                        cLogTxt  	:= "Falha na execução da Rotina Automática - FINA040 " + CRLF + CRLF
                                                            
                        For nAux := 1 To Len(aLogAuto)
                            cLogTxt += aLogAuto[nAux] + CRLF
                        Next

                        cLogTxt	+= CRLF + CRLF + "PROCESSO ABORTADO!"				

                        fErase(NomeAutoLog())     

                        cMsgRet	:= cLogTxt

                    Endif			                                
                Endif					
            Endif
        Else
                        
            aTitSE1  	:= {}
            nOpc		:= 5

            AAdd( aTitSE1   	,{ "E1_PREFIXO" ,SE1->E1_PREFIXO		,NIL } )
            AAdd( aTitSE1   	,{ "E1_NUM"     ,SE1->E1_NUM    		,NIL } )
            AAdd( aTitSE1   	,{ "E1_PARCELA" ,SE1->E1_PARCELA		,NIL } )
            AAdd( aTitSE1   	,{ "E1_TIPO"   	,SE1->E1_TIPO   		,NIL } )
            AAdd( aTitSE1   	,{ "E1_NATUREZ"	,SE1->E1_NATUREZ   		,NIL } )
            AAdd( aTitSE1   	,{ "E1_CLIENTE" ,SE1->E1_CLIENTE 	 	,NIL } )
            AAdd( aTitSE1   	,{ "E1_LOJA"   	,SE1->E1_LOJA   		,NIL } )
                    
            MsExecAuto( { |x,y| FINA040(x,y)}	,aTitSE1	,nOpc )  //5 - Exclusao

            If lMsErroAuto

                lRet        := .F.
                aLogAuto 	:= GetAutoGRLog()
                cLogTxt  	:= "Falha na execução da Rotina Automática - FINA040 " + CRLF + CRLF
                        
                For nAux := 1 To Len(aLogAuto)
                    cLogTxt += aLogAuto[nAux] + CRLF
                Next

                cLogTxt	+= CRLF + CRLF + "PROCESSO ABORTADO!"				

                fErase(NomeAutoLog())     

                cMsgRet	:= cLogTxt
                                  
            Endif
        Endif
        
        If lRet //Se excluiu o titulo gera movimento contabil de estorno

            aRetCTB := fGeraLCE()

            IF !aRetCTB[1]
                lRet    := .F.
                cMsgRet +=  "Falha ao gerar lançamento contabil de estorno."+ CRLF + aRetCTB[2]                                                                                                       
            Endif 
        Endif	
    		          
    Else
        //gera movimento contabil de estorno do lancamento de caixa
        If Alltrim(P46->P46_STATUS) == "F"

            if Alltrim(P46->P46_TPDCCX) == "CX"

                aRetCTB := fGeraLCE()

                IF !aRetCTB[1]
                    lRet    := .F.
                    cMsgRet +=  "Falha ao gerar lançamento contabil de estorno do fechamento de caixa."+ CRLF + aRetCTB[2]                                                                                                       
                Endif 

            Else
                lRet     :=  .F.
                cMsgRet  :=	"Titulo referente a este lançamento não foi localizado no financeiro ! "+ CRLF + CRLF+;
                            "PROCESSO ABORTADO!"
            Endif

        Endif

    Endif
    
    //Estorna os movimentos bancarios e transferencias
    if lRet
    
        dbSelectArea("SE5")
        SE5->(dbSetOrder(24))
        If SE5->( msSeek( FWxFilial("SE5") + P46->P46_ID ) )

            While !SE5->(Eof()) .AND. SE5->E5_XIDP46 == P46->P46_ID

                If Alltrim(E5_SITUACA) <> "C" // Verifica se ja não foi cancelado

                    IF !Empty(SE5->E5_PROCTRA) //transferencia

                        aFINA100 := {   {"AUTNRODOC"        ,SE5->E5_DOCUMEN        ,Nil},;
                                        {"AUTDTMOV"         ,SE5->E5_DATA           ,Nil},;
                                        {"AUTBANCO"         ,SE5->E5_BANCO          ,Nil},;
                                        {"AUTAGENCIA"       ,SE5->E5_AGENCIA        ,Nil},;
                                        {"AUTCONTA"         ,SE5->E5_CONTA          ,Nil} }
                                
                        
                        aFINA100   := FWVetByDic(aFINA100, "SE5")

                        MSExecAuto({|x,y,z| FinA100(x,y,z)},0,aFINA100,8) // 8=Estorna trasnferencia bancaria
                        
                        If lMsErroAuto

                            lRet    := .F.
                            aErro   := GetAutoGRLog()
                            
                            For n_Lin := 1 To Len(aErro)
                                cErro += aErro[n_Lin] + CRLF
                            Next n_Lin
                        
                            fErase( NomeAutoLog() )

                            cMsgRet  += cErro        
                        
                        EndIf

                    Else //mov. bancaria

                        aFINA100 := {   {"E5_DATA"          ,SE5->E5_DATA      ,Nil},;
                                        {"E5_MOEDA"         ,SE5->E5_MOEDA     ,Nil},;
                                        {"E5_VALOR"         ,SE5->E5_VALOR     ,Nil},;
                                        {"E5_NATUREZ"       ,SE5->E5_NATUREZ   ,Nil},;
                                        {"E5_BANCO"         ,SE5->E5_BANCO     ,Nil},;  
                                        {"E5_AGENCIA"       ,SE5->E5_AGENCIA   ,Nil},;  
                                        {"E5_CONTA"         ,SE5->E5_CONTA     ,Nil},; 
                                        {"E5_HISTOR"        ,SE5->E5_HISTOR    ,Nil},;
                                        {"E5_TIPOLAN"       ,SE5->E5_TIPOLAN   ,Nil},;
                                        {"E5_LA"            ,""                ,Nil} }
                            
                        aFINA100   := FWVetByDic(aFINA100, "SE5")

                        MSExecAuto( {|x,y,z| Fina100(x,y,z)},0,aFINA100,5 ) //5=Exclusao
                    
                        If lMsErroAuto

                            lRet    := .F.
                            aErro   := GetAutoGRLog()
                            
                            For n_Lin := 1 To Len(aErro)
                                cErro += aErro[n_Lin] + CRLF
                            Next n_Lin
                        
                            fErase( NomeAutoLog() )

                            cMsgRet  += cErro        
                        
                        EndIf     
                    Endif
                Else
                    lRet    := .T.
                Endif

                SE5->(dbSkip())
            EndDo     
        Endif 
    Endif
   
    FwRestArea(cSe1Area)
    FwRestArea(cSe5Area)
    
Return lRet

/*/{Protheus.doc} fGeraLCE
	
    Integrações Dealernet - gera movimento contabil de estorno
			
@type 		User Function
@author 	Gilvan Reis
@since 		04/05/2026
@version 	12.1.2410
@param 				
@return 	aRetECTB										
/*/
Static Function fGeraLCE()

    Local nX    
    Local cChaveP18  := ""
    Local cLoteCTB   := ""
    Local cProcess   := ""
    Local cTproces   := ""
    Local aRetECTB   := {}
    Local aItensCTB  := {}
    Local cRetCodUsr := SuperGetMV( "FS_DLRNETU"   ,.F.    ,"000000"    )

    For nX := 1 To 2												
        aRetECTB	:= U_F0162920( 2 ,aItensCTB , P46->P46_CODRAZ , P46->P46_TPDCCX, nX, .T.  )
    Next 
                                        
    if	aRetECTB[1]

        IF Alltrim(P46->P46_TPDCCX) == "LC"
            cProcess  := "03"
            cTproces  := "2"
        elseif Alltrim(P46->P46_TPDCCX) == "CX"
            cProcess  := "04"
            cTproces  := "2"
        Endif

        cChaveP18 := FWxFilial("P18") + cRetCodUsr + cProcess + cTproces

	    P18->( dbSetOrder(2))   //P18_FILIAL+P18_USUARIO+P18_TIPO
        if P18->( msSeek( cChaveP18 ) ) 

	        cLoteCTB := P18->P18_LOTE
            aRetECTB := U_F0162921( 2 ,aItensCTB	,cLoteCTB, P46->P46_DATA )		//Executa msExecAuto CTBA102

        else

            aAdd( aRetECTB	,.F.)	
            aAdd( aRetECTB	,"Usuario logado não tem permissão para gerar lançamentos contabeis do tipo estorno"+ CRLF+;
                             "Verifique o cadastro na rotina Cadastro Lote Contabil x Usuario [F0162910] "+ CRLF+;
                             "PROCESSO ABORTADO !" )  
        Endif            
    Endif

Return aRetECTB

/*/{Protheus.doc} fGetCodRet
        Integrações Dealernet
		Gera ID de retorno TOTVS para retorno Dealernet

@type 		User Function
@author 	Gilvan Reis
@since 		27/04/2026
@version 	12.1.2410
@param 				
@return 	cIDRet										
/*/
User Function fGetCodRet(cTpReg)

    Local cIDRet     as character
    Local cAliasAux  as character

    cAliasAux   := GetNextAlias()
    BeginSQL Alias cAliasAux

    SELECT  MAX( P46_IDRET ) AS MAXIDRET

    FROM    %table:P46% P46

    WHERE   P46_FILIAL = %xFilial:P46%
    AND SUBSTR( P46_IDRET  ,1  ,1 ) = %exp:cTpReg%
  
    EndSQL
                
    If Empty( (cAliasAux)->MAXIDRET )
        cIDRet  := cTpReg + "000000001"
    Else
        cIDRet  := cTpReg + Soma1( Substr( (cAliasAux)->MAXIDRET   ,2 ) )
    Endif

    (cAliasAux)->( dbCloseArea() )

Return(cIDRet)

/*/{Protheus.doc} fGetDtCred
			
	Valida se a data do credito é um dia util

@type 		User Function
@author 	Gilvan Reis
@since 		13/05/2026
@version 	12.1.2410
@param 				
@return 	lRet										
/*/
Static Function fGetDtCred(_dDtCred)

Local RetDtCred as date

    While .T.

        If DtValVcto(_dDtCred)
            RetDtCred := _dDtCred
            Exit
        Else
            _dDtCred := _dDtCred + 1
        EndIf

    EndDo

Return RetDtCred

/*/{Protheus.doc} fEnvRet
			
	Faz retorno dos dados do caixa para o Dealernet - Integração SOAP 

@type 		User Function
@author 	Gilvan Reis
@since 		13/05/2026
@version 	12.1.2410
@param 				
@return 	lRet										
/*/
Static Function fEnvRet( aDados, lmsg ) 
 
    Local aConect       := {} 
	Local cMetodo       := ""         
	Local cMsgErro      := "" 
    Local cRetStat      := "" 
    Local cRetMsg       := "" 
	Local cSOAPRet      := ""
    Local cMsgREC       := ""
    Local cMsgExec      := ""
	Local lEnvSucess    := .T.
    Local aTotal        := aTail(aDados)
    Local oTWSDLMngr    := Nil	               
    Local cAliasP46     := GetNextAlias()
    Local lprocret      := .T.

    If Len(aDados) == 1 .AND. aDados[1][5] == "Total"
        Return Nil
    EndiF 

    //Chamada manual
    If lmsg 
        If !MsgYesNo("Esta ação irá retornar para o Dealernet os registros de fechamento de caixa proecessados com sucesso "+;
                     "e que estejam pendente de retorno, deseja continuar","RETORNO INTEGRAÇÃO")
            lprocret := .F.
        Endif
    Endif

    If lprocret

        dDtCaixa := DTOS(aTotal[4])        
        aConect  := AbreConect( "CXA"    ,@oTWSDLMngr    ,@cMsgExec  )
        
        if aConect[1]
        
            BeginSQL Alias cAliasP46

                SELECT  P46.P46_FILIAL, 
                        P46.P46_EMP, 
                        P46.P46_DIVIS, 
                        P46.P46_CGC, 
                        P46.P46_DOCPAR, 
                        P46.P46_IDRET,
                        P46.P46_MSGPRC,
                        P46.P46_FIL,
                        P46.R_E_C_N_O_

                FROM    %table:P46% P46

                WHERE P46_FILIAL = %xFilial:P46%
                AND P46_DATA = %Exp:dDtCaixa%
                AND P46_STARET IN ('P','E')                 
                AND P46.%notdel%

                ORDER BY P46.P46_IDRET
        
            EndSQL

            Do While (cAliasP46)->( !EoF() )

                MsProcTxt("Processando Retorno ID: " + Alltrim((cAliasP46)->P46_IDRET))
                
                cMsgErro := ""

                cTitMsg     := "Retorno integração do processamento do Caixa - "
                cSoapXML    := GeraXML("CXA"                  ,;
                                    (cAliasP46)->P46_EMP   ,;
                                    (cAliasP46)->P46_FIL   ,;
                                    (cAliasP46)->P46_DIVIS ,;
                                    (cAliasP46)->P46_CGC   ,;
                                    (cAliasP46)->P46_DOCPAR,;
                                    (cAliasP46)->P46_IDRET )

                //Valida se a requisição foi montada e enviada com sucesso ao server
                If !(oTWSDLMngr:SendSoapMsg(cSOAPXML))
                    cMsgErro        += "Erro: " + cMetodo + " - Erro ao enviar requisição ao servidor " + oTWSDLMngr:cError + CRLF
                    lEnvSucess      := .F.           
                Else

                    cSOAPRet        := oTWSDLMngr:GetSoapResponse()
                    cRetStat        := GetSimples( cSOAPRet , "<Status>", "</Status>" )

                    if cRetStat <> "1"
                    
                        cRetMsg     := DecodeUTF8( GetSimples( cSOAPRet , "<Mensagem>", "</Mensagem>" ) )

                        if Empty(cRetMsg)
                            cMsgErro    += "Erro: " + cMetodo + " - Erro ao enviar requisição ao servidor | Retorno WS - " + cSOAPRet
                        Else
                            cMsgErro    += cRetMsg
                        Endif

                    Endif   
                EndIf  

                //Atualiza Status
                cMsgREC :=  FWTimeStamp(2) + " " + cTitMsg + iif( Empty( cMsgErro ) ,"Enviado Sucesso"  ,"Falha de Envio")  + CRLF + CRLF +;
                            iif( Empty( cMsgErro ) ,""   ,"Falha ao retornar o registro para o Dealernet, segue o XML abaixo: "+ CRLF + CRLF+; 
                            cMsgErro  + CRLF + CRLF +;
                            cSOAPXML) + CRLF
                
                P46->(dbGoTo((cAliasP46)->R_E_C_N_O_))
                        
                RecLock( "P46" ,.f. )
                    P46->P46_STARET := iif(Empty( cMsgErro ),"S","E") //S=Sucesso E=Erro
                    P46->P46_DATRET := date()
                    P46->P46_HORRET := time()   
                    P46->P46_MSGPRC := P46->P46_MSGPRC + CRLF + cMsgREC
                P46->( msUnLock() )

                (cAliasP46)->( dbSkip() ) 

            Enddo

            If lmsg
                MsgInfo("Processamento de retorno finalizado !","RETORNO")
            Endif
        Else
            MsgInfo("Não foi possivel se conectar ao Web Service para realizar o retorno !")
        Endif
    Endif
  
Return Nil

/*/{Protheus.doc} AbreConect
			
	Abre a conexão para consumo do WS

@type 		User Function
@author 	Gilvan Reis
@since 		16/06/2026
@version 	12.1.2410
@param 				
@return 	lRet										
/*/

Static Function AbreConect( cTipo       as character    ,;
                            oTWSDLMngr  as object       ,;
                            cMsgExec    as character     ;
                          )
    Local aRet                  as array
    Local cMetodo               as character
    Local cURL                  as character
    Local lEnvSucess            as logical
    
    Default cTipo               := ""

    lEnvSucess                  := .T.
    aRet                        := {.T. ,cTipo}
    cURL                        := SuperGetMV("FS_DLRNETQ", .F., "http://172.22.9.40/caoa_emergencial/AWS_CAOAProtheus.aspx?wsdl") 
                                                                
    if cTipo == "CXA"
        cMetodo                 := "RETORNOCONTASRECEBER"
    Endif

    if lEnvSucess
        oTWSDLMngr              := TWSDLManager():New()
        oTWSDLMngr:lProcResp    := .F.

        If !(oTWSDLMngr:ParseURL(cURL))
            cMsgExec            := FWTimeStamp(2) + " - Erro: Arquivo WSDL informado invalido." + CRLF + Alltrim(oTWSDLMngr:cError) + CRLF
            aRet                := {.F. ,cTipo}
        Else

            // Define a operação
            If !(oTWSDLMngr:SetOperation(cMetodo))
                cMsgExec        := FWTimeStamp(2) + " - Erro: Não foi possível estabelecer a chamada do método " + cMetodo + CRLF
                aRet            := {.F. ,cTipo}
            EndIf

        Endif
    Endif

Return(aRet)

/*/{Protheus.doc} GeraXML
			
	Gera XML CR

@type 		User Function
@author 	Gilvan Reis
@since 		16/06/2026
@version 	12.1.2410
@param 				
@return 	lRet										
/*/
Static Function GeraXML( _cTipo, _EMP, _FIL, _DIVIS, _CGC, _IDEXTE, _IDRET  )

    Local cMsDealern    as character    
    Local cPassDealer   as character    
    Local cRetXML       as character
    Local cRetXMLMT     as character
    Local cStDealern    as character  
    Local cUserDealer   as character       
     
    cUserDealer         := SuperGetMV( "FS_DLRNETO" ,.F.    ,"INTEGRACAO_TOTVS" )
    cPassDealer         := SuperGetMV( "FS_DLRNETP" ,.F.    ,"Caoa2025**"       )
    cRetXMLMT           := "<WS_CAOAProtheus.RETORNOCONTASRECEBER>"   
    cRetXML             := ""   

    cMsDealern          := "Caixa processado com sucesso"
    cStDealern          := "1"

    //Criação do XML 
    cRetXML             +=  '<soapenv:Envelope xmlns:soapenv="http://schemas.xmlsoap.org/soap/envelope/" xmlns="DealerNet">'   
    cRetXML             +=  "<soapenv:Header/>"
    cRetXML             +=  "<soapenv:Body>"  
    cRetXML             +=  cRetXMLMT
    cRetXML             +=   putTag( "Usuario"            ,cUserDealer                )
    cRetXML             +=   putTag( "Senha"              ,cPassDealer                ) 
    cRetXML             +=      "<Sdt_protheusretorno>"                               
    cRetXML             +=          "<SDT_ProtheusRetorno.SDT_ProtheusRetornoItem>"
    cRetXML             +=              putTag( "Empresa"                ,_EMP        )     
    cRetXML             +=              putTag( "Filial"                 ,_FIL        )     
    cRetXML             +=              putTag( "Divisao"                ,_DIVIS      )     
    cRetXML             +=              putTag( "DocumentoIdentificador" ,_CGC        )     
    cRetXML             +=              putTag( "CodigoParceiro"         ,_IDEXTE     )               
    cRetXML             +=              putTag( "CodigoERP"              ,_IDRET      )     
    cRetXML             +=              putTag( "Status"                 ,cStDealern  )               
    cRetXML             +=              putTag( "Mensagem"               ,cMsDealern  ) 
    
    cRetXML             +=          "</SDT_ProtheusRetorno.SDT_ProtheusRetornoItem>"
    cRetXML             +=      "</Sdt_protheusretorno>"

    if _cTipo == "CXA"
        cRetXML         +=  "</WS_CAOAProtheus.RETORNOCONTASRECEBER>"
    Endif
    
    cRetXML             +=  "</soapenv:Body>"
	cRetXML             +=  "</soapenv:Envelope>"

    //Retira caracteres especiais
    cRetXML             := FWNoAccent( cRetXML )

Return( cRetXML )

/*/{Protheus.doc} putTag
@type       Static function
@author     Alexandre Caetano/Plinio Ribeiro
@since      02/04/2026
@param      cTag	,Character  ,Nome da TAG
            xVal	,Undefined	,Conteudo da Tag
@return		cRet	,Character	,Retorno da Tag no formato XML
/*/
Static Function putTag(cTag, xVal, nDec)

	Local 	cRet	As Character
	Default nDec	:= 2

	If ValType(xVal) == "D"
		cRet := StrTran(DTOC(xVal),"/")
	ElseIf ValType(xVal) <> "C"
		cRet := StrTran(Transform(xVal, "@E 999999999"+IIf(nDec>0,"."+Replicate("9",nDec),"")),",",".")
	Else
		cRet := xVal
	EndIf

Return("<"+cTag+">"+AllTrim(cRet)+"</"+cTag+">")

/*/{Protheus.doc} 

    Altera a filial de acordo com necessidade

    #Virada-2510 

	- A partir do release 12.1.2510, a variavel publica cEmpAnt nao pode ser modificada em tempo de execucao. 
	  Esta funcao deve alterar somente a cFilAnt.

	  Documentacao: https://tdn.totvs.com.br/pages/releaseview.action?pageId=974812561

@type       Static function
@author     Gilvan Reis
@since      02/04/2026
@return		
/*/
Static Function fAltFil(cEmpNov, cFilNov, lVolta)
    
    Local aArea     := FWGetArea()

    Default cEmpNov := cEmpAnt
    Default cFilNov := cFilAnt
    Default lVolta  := .F.
  
    //voltar o backup
    If lVolta
       
        If ! Empty(cEmpBkp) .And. ! Empty(cFilBkp)

            cFilAnt := cFilBkp
              
            //Agora zera os backups
            cEmpBkp := ""
            cFilBkp := ""
        EndIf
    Else
        If Empty(cEmpBkp)
            cEmpBkp := cEmpAnt
        EndIf
  
        If Empty(cFilBkp)
            cFilBkp := cFilAnt
        EndIf
  
        If Empty(cEmpNov)
            cEmpNov := cEmpAnt
        EndIf
        If Empty(cFilNov)
            cFilNov := cFilAnt
        EndIf
  
        cFilAnt := cFilNov
        
    EndIf
    
    cNumEmp := cEmpAnt + cFilAnt

    OpenFile(cNumEmp)
  
    FWRestArea(aArea)

Return
