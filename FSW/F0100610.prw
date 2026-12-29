#Include "TOTVS.ch"


/*/{Protheus.doc} F0100610()
ID 006 - Bloqueio Administrativo CAOA
@type function
@version  
@author Plinio Ribeiro
@since  14/09/2026
/*/
User Function F0100610()

    Local aAreas    As Array
    Local aDados    As Array
    Local lBlock    As Logical
    Local lRet      As Logical

    Local oDialog   As Object
    Local oPainel   As Object
    Local oFonte    As Object
    Local oDados    As Object
    Local oSay      As Object

    aAreas  := {SA2->(FwGetArea()),SE2->(FwGetArea()),FwGetArea()}

    lBlock  := SA2->A2_XMSBLOQ == "1"

    FWMsgRun(,{|oSay|aDados:=Verifica(lBlock)},"Aguarde","Verificando os titulos do Fornecedor...")

    oFonte  := TFont():New('Arial',,-12,,.F.)
    oDialog := FWDialogModal():New()

    oDialog:SetTitle("Bloqueio Administrativo")

    If lBlock    
        oDialog:SetSubTitle("Bloqueado em: "+DTOC(SA2->A2_XDTBLOQ)+" - Usuário: "+AllTrim(SA2->A2_XUSBLOQ))
    Else
        oDialog:SetSubTitle("Fornecedor desbloqueado.")
    EndIf

    oDialog:SetSize(160,350)
    oDialog:SetCloseBlock({||lReemb:=.F.,oDialog:DeActivate()})
    oDialog:CreateDialog()

    oDialog:addButtons({{,IIf(lBlock,"Desb","B")+"loquear"  ,{||lRet:=.T.,oDialog:DeActivate()},,,.T.,.T.}})
    oDialog:addButtons({{,"Cancelar"                        ,{||lRet:=.F.,oDialog:DeActivate()},,,.T.,.T.}})

    oPainel:=oDialog:GetPanelMain()

    @ 000, 010 LISTBOX oDados   FIELDS HEADER "Codigo","Loja","Fornecedor","CPF/CNPJ","Titulos","Valor Total" ;
                                SIZE 330, 100 OF oPainel PIXEL COLSIZES 10,10,10,07,05,80

    oDados:SetArray(aDados)
    oDados:bLine := {|| {aDados[oDados:nAt,01],aDados[oDados:nAt,02],aDados[oDados:nAt,03],aDados[oDados:nAt,04],aDados[oDados:nAt,05],aDados[oDados:nAt,06]}}
    oDados:Refresh()

    oDialog:Activate()

    If lRet .And. MsgYesNo("Confirma "+IIf(lBlock,"des","")+"bloqueio do(s) Fornecedor(es)?")
        FWMsgRun(,{|oSay|Processa(oSay,aDados,lBlock)},"Aguarde","Realizando o "+IIf(lBlock,"des","")+"bloqueio dos titulos...")
    EndIf
    
    aEval(aAreas, {|x| FwRestArea(x)})

Return


/*/{Protheus.doc} Verifica
Função para verificar os titulos em aberto do Fornecedor
@type   Static Function
@author Plinio Ribeiro
@since  14/09/2026
@param  lBlock  ,Logical
@return aDados  ,Array  ,Fornecedor
/*/
Static Function Verifica(lBlock)

    Local aParam    As Array
    Local aDados    As Array
    Local cAlias    As Character
    Local cQuery    As Character

    aParam  := {' ',xFilial("SE2"),' ','0',IIf(lBlock,'B',' '),' ',SA2->A2_TIPO}

    cQuery  := "SELECT SA2.A2_COD, SA2.A2_LOJA, SA2.A2_NOME, SA2.A2_CGC, "
    cQuery  += "COUNT(SE2.E2_VALOR) E2_QTDE, SUM(SE2.E2_VALOR) E2_TOTAL "
    cQuery  += "FROM " + RetSQLName("SA2") + " SA2 "
    cQuery  += "LEFT JOIN " + RetSQLName("SE2") + " SE2 "
    cQuery  += "ON  SE2.D_E_L_E_T_ = ? "
    cQuery  += "AND SE2.E2_FILIAL  = ? "
    cQuery  += "AND SE2.E2_FORNECE = SA2.A2_COD "
    cQuery  += "AND SE2.E2_LOJA    = SA2.A2_LOJA "
    cQuery  += "AND SE2.E2_NUMBOR  = ? "
    cQuery  += "AND SE2.E2_SALDO   > ? "
    cQuery  += "AND SE2.E2_XBLOCKP = ? "

    cQuery  += "WHERE SA2.D_E_L_E_T_ = ? AND SA2.A2_TIPO = ? " 
    If SA2->A2_TIPO == "J" .And. Left(SA2->A2_CGC,8) <> '00000000'
        cQuery  += "AND SUBSTRING(SA2.A2_CGC,1,8) = ? "
        aAdd(aParam, Left(SA2->A2_CGC,8))
    Else
        cQuery  += "AND SA2.A2_COD = ? "
        aAdd(aParam, SA2->A2_COD)
    EndIf

    cQuery  += "GROUP BY SA2.A2_COD, SA2.A2_LOJA, SA2.A2_NOME, SA2.A2_CGC "
    cQuery  += "ORDER BY 1, 2"

    cAlias  := MPSysOpenQuery(ChangeQuery(cQuery),,,,aParam)

    aDados  := {}

    While (cAlias)->(!Eof())
        aAdd(aDados,{   (cAlias)->A2_COD                                        ,   ;
                        (cAlias)->A2_LOJA                                       ,   ;
                        (cAlias)->A2_NOME                                       ,   ;
                        TransForm((cAlias)->A2_CGC,"@R! NN.NNN.NNN/NNNN-99")    ,   ;
                        cValToChar((cAlias)->E2_QTDE)                           ,   ;
                        TransForm((cAlias)->E2_TOTAL,"@E 99,999,999,999.99")    }   )
        (cAlias)->(DbSkip())
    End

    (cAlias)->(DbCloseArea())

    If Empty(aDados)
        aAdd(aDados,{"","","","","",""})
    EndIf

Return(aDados)


/*/{Protheus.doc} Processa
Função para realizar o bloqueio dos titulos e do fornecedor posicionado 
@type   Static Function
@author Plinio Ribeiro
@since  14/09/2026
@param  aDados  ,Array  ,Fornecedor
        lBlock  ,Logical
@return Nil
/*/
Static Function Processa(oSay,aDados,lBlock)

    Local aParam    As Array
    Local cAlias    As Character
    Local cQuery    As Character
    Local cError    As Character
    Local cMensag   As Character
    Local cBlockP   As Character
    Local cMsBloq   As Character
    Local cUsBloq   As Character
    Local dDtBloq   As Date
    Local nI        As Numeric
    Local nX        As Numeric
    Local nY        As Numeric

    If lBlock //Bloqueado -> Desbloquear
        cMensag := "Desbloqueando"
        cMsBloq := "2"
        cUsBloq := ""
        dDtBloq := CTOD("")
        cBlockP := ""
    Else  //Desbloqueado -> Bloquear
        cMensag := "Bloqueando"
        cMsBloq := "1"
        cUsBloq := FwGetUserName(RetCodUsr())
        dDtBloq := dDataBase
        cBlockP := "B"
    EndIf

    aParam  := {' ',xFilial("SE1"),Nil,Nil,' ','0',IIf(lBlock,'B',' ')}

    cQuery  := "SELECT R_E_C_N_O_ FROM " + RetSQLName("SE2")
    cQuery  += " WHERE D_E_L_E_T_ = ? AND E2_FILIAL = ?"
    cQuery  += "   AND E2_FORNECE = ? AND E2_LOJA   = ?"
    cQuery  += "   AND E2_NUMBOR  = ? AND E2_SALDO  > ?"
    cQuery  += "   AND E2_XBLOCKP = ?"

    cQuery  := ChangeQuery(cQuery)

    nX := 0
    nY := 0

    For nI := 1 To Len(aDados)
        nY += Val(aDados[nI][05])
    Next

    SA2->(DbSetOrder(1)) //A2_FILIAL+A2_COD+A2_LOJA

    BEGIN TRANSACTION

        For nI := 1 To Len(aDados)

            If SA2->(DbSeek(xFilial("SA2")+aDados[nI][01]+aDados[nI][02]))
            
                If SA2->(SimpleLock())
                    SA2->A2_XMSBLOQ := cMsBloq
                    SA2->A2_XUSBLOQ := cUsBloq
                    SA2->A2_XDTBLOQ := dDtBloq
                    SA2->(MsUnlock())
                Else
                    cError  := "<b>Fornecedor:</b> "+SA2->(A2_COD+'/'+A2_LOJA+' '+Trim(A2_NOME))
                    Exit
                EndIf

                If Val(aDados[nI][05]) > 0

                    aParam[03]  := aDados[nI][01]
                    aParam[04]  := aDados[nI][02]

                    cAlias  := MPSysOpenQuery(cQuery,,,,aParam)

                    While (cAlias)->(!Eof())

                        oSay:cCaption := cMensag + " titulo :" + cValToChar(++nX) + "/" + cValToChar(nY)
                        ProcessMessages()

                        SE2->(DbGoTo((cAlias)->R_E_C_N_O_))
                        If SE2->(!Eof()) .And. SE2->(!Deleted())
                            If SE2->(SimpleLock())
                                SE2->E2_XBLOCKP := cBlockP
                                SE2->(MsUnlock())
                            Else
                                cError  := "<b>Titulo:</b> "+SE2->(E2_PREFIXO+'-'+E2_NUM+'/'+E2_PARCELA+' <b>Fornecedor:</b> '+E2_FORNECE+'/'+E2_LOJA)
                                Exit
                            EndIf
                        EndIf

                        (cAlias)->(DbSkip())

                    End

                    (cAlias)->(DbCloseArea())

                EndIf

            EndIf

            If !Empty(cError)
                Exit
            EndIf

        Next

        If !Empty(cError)
            DisarmTransaction()
        EndIf

    END TRANSACTION

    SA2->(MsRUnlock())
    SE2->(MsRUnlock())

    If Empty(cError)
        cMensag := IIf(lBlock,"Desb","B") + "loqueio finalizado!"
		FWAlertSuccess("Total de Fornecedor(es): "+cValToChar(Len(aDados))+CRLF+CRLF+"Total de Titulo(s): "+cValToChar(nY), cMensag)
    Else
        cMensag := "Falha no " + IIf(lBlock,"des","") + "bloqueio!"
        FWAlertError(cError + CRLF + CRLF + "Registro em uso, não foi possível realizar a alteração.", cMensag)
    EndIf

Return
