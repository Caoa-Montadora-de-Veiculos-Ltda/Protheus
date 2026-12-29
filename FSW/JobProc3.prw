#include "totvs.ch"

/*/{Protheus.doc} JobProc3
Schedule utilizado para processar a contabilização da tabela P11.
@type userfunction
@author TOTVS
@since 01/05/2025
@version 12.1.2410
/*/
User Function JobProc3(aParam As Array, nRecno As Numeric)

    Default nRecno := 0

    // Seta job para nao consumir licenças.
    //RpcSetType(3) ==> PCCRFO - 13/11/2026 - Chamado 000963

    // Seta job para empresa e filial desejada.
    RpcSetEnv(aParam[1], aParam[2],,, 'FIN')

    If nRecno == 0
        Contabilizacao()
    Else
        P11->(DBGoTo(nRecno))

        Executa()
    EndIf

    RpcClearEnv()

Return

/*/{Protheus.doc} ImpProc3
Função utilizada para processar a contabilização da tabela P11.
@type userfunction
@author TOTVS
@since 01/05/2025
@version 12.1.2410
/*/
User Function ImpProc3()

    Local lWait As Logical

    lWait := .T.

    If Empty(P11->P11_STATUS) .Or. P11->P11_STATUS == "P"
        StartJob('U_JobProc3', GetEnvServer(), lWait, {cEmpAnt, cFilAnt}, P11->(Recno()))

        FWAlertSuccess("Processo finalizado.", "ATENÇÃO")
    Else
        FWAlertError("Este cadastro já foi processado.", "ATENÇÃO")
    EndIf

Return

/*/{Protheus.doc} Contabilizacao
Processa a contabilização da tabela P11.
@type staticfunction
@author TOTVS
@since 25/03/2024
@version 12.1.2410
/*/
Static Function Contabilizacao()

    Local cQuery    As Character
    Local __oQry    As Object
    Local nParam    As Numeric
    Local cAliasQry As Character
    Local aPendente As Array

    cAliasQry := GetNextAlias()
    nParam    := 1
    aPendente := {"P", " "} // Status para pendente de processamento.

    cQuery := "SELECT MIN(P11.R_E_C_N_O_) RECP11 "
    cQuery += "FROM " + RetSQLName("P11") + " P11 "
    cQuery += "WHERE P11.P11_FILIAL = ? "
    cQuery += "AND P11.P11_STATUS IN (?) "
    cQuery += "AND P11.D_E_L_E_T_ = ' ' "
    cQuery += "GROUP BY P11_FILIAL, P11_EMP, P11_DIVIS, P11_DATA, P11_NUMDOC "

    cQuery := ChangeQuery(cQuery)
    __oQry := FWPreparedStatement():New(cQuery)

    __oQry:SetString(nParam++, FWxFilial("P11"))
    __oQry:SetIn(nParam++, aPendente)

    cAliasQry := MPSYSOpenQuery(__oQry:GetFixQuery(), cAliasQry)

    If (cAliasQry)->(!EOF())
        While (cAliasQry)->(!EOF())
            P11->(DBGoTo((cAliasQry)->RECP11))
            
            Executa()

            (cAliasQry)->(DBSkip())
        EndDo
    EndIf

    (cAliasQry)->(DBCloseArea())

    FwFreeObj(__oQry)

Return

/*/{Protheus.doc} Executa
Executa a contabilização do registro.
@type staticfunction
@author TOTVS
@since 25/03/2024
@version 12.1.2410
/*/
Static Function Executa()

    Local aAreaP11      As Array
    Local aErro         As Array
    Local cErro         As Character
    Local cPadrao       As Character
    Local cLote         As Character
    Local nHdlPrv       As Numeric
    Local cArquivo      As Character
    Local nTotal        As Numeric
    Local lDigita       As Logical
    Local dData         As Date
    Local lErro         As Logical
    Local lAglut        As Logical
    Local cEmpP11       As Character
    Local cDivisP11     As Character
    Local cDataP11      As Character
    Local cNumDocP11    As Character
    Local aRecno        As Array
    Local nR            As Numeric
    Local cMensMov      As Character
    Local lOkMov        As Logical

    aAreaP11   := P11->(FWGetArea())
    aErro      := {}
    cErro      := ""
    cPadrao    := SuperGetMV("CA_LPCTP11",, "")
    cLote      := "000001"
    nHdlPrv    := 0
    cArquivo   := ""
    nTotal     := 0
    lDigita    := .F.
    lAglut     := .F.
    dData      := P11->P11_DTLANC // Data da contabilização.
    lErro      := .F.
    cEmpP11    := P11->P11_EMP
    cDivisP11  := P11->P11_DIVIS
    cDataP11   := DToS(P11->P11_DATA)
    cNumDocP11 := P11->P11_NUMDOC
    aRecno     := {}
    nR         := 0
    cMensMov   := ""
    lOkMov     := .T.

    Begin Transaction

        If VerPadrao(cPadrao)
            nHdlPrv := HeadProva(cLote, "CONTDEALER", AllTrim(cUserName), @cArquivo)
            
            If nHdlPrv > 0
                P11->(DBSetOrder(1)) // Indice 1 - P11_FILIAL+P11_EMP+P11_DIVIS+P11_DATA+P11_NUMDOC
                If P11->(DBSeek(FWxFilial("P11")+cEmpP11+cDivisP11+cDataP11+cNumDocP11)) // Posiciona no primeiro registro.
                    While P11->(!EOF()) .And. P11->P11_FILIAL == FWxFilial("P11") .And. P11->P11_EMP == cEmpP11 .And. P11->P11_DIVIS == cDivisP11 .And.;
                    DToS(P11->P11_DATA) == cDataP11 .And. P11->P11_NUMDOC == cNumDocP11
                        cMensMov := ""
                        lOkMov   := .T.

                        If AllTrim(P11->P11_TPDOC) == "CF" // Conta FORD.
                            lOkMov := Movimento(@cMensMov) // Gera movimento bancário.
                            If !lOkMov
                                cErro := cMensMov
                                lErro := .T. // Em caso de erro no ExecAuto do FINA100, desarma a transação.
                            EndIf
                        EndIf
                        
                        AAdd(aRecno, {P11->(Recno()), lOkMov, cMensMov})
                        
                        nTotal += DetProva(nHdlPrv, cPadrao, "CONTDEALER", cLote)

                        P11->(DBSkip())
                    EndDo

                    If nTotal > 0
                        RodaProva(nHdlPrv, nTotal)

                        cA100Incl(cArquivo, nHdlPrv, 3, cLote, lDigita, lAglut,, dData)
                    EndIf
                EndIf
            EndIf

            If nHdlPrv == 0 .Or. nTotal == 0 .And. !lErro
                cErro := "Registro não contabilizado, verifique as configurações do lançamento padrão."
                lErro := .T.
            EndIf
        Else
            cErro := "Lançamento padrão " + AllTrim(cPadrao) + " não encontrado."
            lErro := .T.
        EndIf

        If lErro
            DisarmTransaction() // Em caso de erro no FINA100, não grava nenhum processo no banco de dados.
        EndIf

    End Transaction

    If Len(aRecno) > 0
        For nR := 1 To Len(aRecno)
            P11->(DBGoTo(aRecno[nR][1]))
            
            If lErro
                If !aRecno[nR][2]
                    cErro := aRecno[nR][3] // O erro do ExecAuto tem prioridade sobre o erro da contabilização.
                EndIf

                RecLock("P11", .F.)
                    P11->P11_STATUS := "E" // Importado com erro.
                    P11->P11_MOTIMP := cErro
                P11->(MSUnlock())
            Else
                RecLock("P11", .F.)
                    P11->P11_STATUS := "I" // Importado com sucesso.
                P11->(MSUnlock())
            EndIf
        Next nR
    EndIf

    FWRestArea(aAreaP11)

Return

/*/{Protheus.doc} Movimento
Inclusão de movimentação bancária.
@type staticfunction
@author TOTVS
@since 20/05/2025
@version 12.1.2410
@return character, cErroMov, mensagem de erro do ExecAuto
@return logical, .F. = erro no ExecAuto; .T. = sucesso
/*/
Static Function Movimento(cErroMov As Character) As Logical

    Local aFina100  As Array
    Local cMoeda    As Character
    Local cBanco    As Character
    Local cAgencia  As Character
    Local cConta    As Character
    Local aBanco    As Array
    Local cNatureza As Character
    Local nOper     As Numeric
    Local aErro     As Array
    Local cErro     As Character
    Local nX        As Numeric

    Private lMsErroAuto    := .F.
    Private lAutoErrNoFile := .T.

    aFina100  := {}
    cMoeda    := "M1"
    aBanco    := {}
    cBanco    := ""
    cAgencia  := ""
    cConta    := ""
    cNatureza := SuperGetMV("CA_NATURCF",, "")
    nOper     := 0
    aBanco    := StrTokArr(SuperGetMV("CA_BANCOCF",, ""), ";")
    aErro     := {}
    cErro     := ""
    nX        := 0

    If Len(aBanco) == 3
        cBanco     := PadR(aBanco[1], TamSX3("E5_BANCO")[1])
        cAgencia   := PadR(aBanco[2], TamSX3("E5_AGENCIA")[1])
        cConta     := PadR(aBanco[3], TamSX3("E5_CONTA")[1])
    EndIf

    AAdd(aFina100, {"E5_DATA"   , P11->P11_DATA     , Nil})
    AAdd(aFina100, {"E5_DTDIGIT", P11->P11_DATA     , Nil})
    AAdd(aFina100, {"E5_DTDISPO", P11->P11_DATA     , Nil})
    AAdd(aFina100, {"E5_VALOR"  , P11->P11_VLRPAG   , Nil})
    AAdd(aFina100, {"E5_MOEDA"  , cMoeda            , Nil})
    AAdd(aFina100, {"E5_BANCO"  , cBanco            , Nil})
    AAdd(aFina100, {"E5_AGENCIA", cAgencia          , Nil})
    AAdd(aFina100, {"E5_CONTA"  , cConta            , Nil})
    AAdd(aFina100, {"E5_DOCUMEN", P11->P11_NUMDOC   , Nil})
    AAdd(aFina100, {"E5_NATUREZ", cNatureza         , Nil})
    AAdd(aFina100, {"E5_HISTOR" , P11->P11_HIST     , Nil})
    AAdd(aFina100, {"E5_BENEF"  , P11->P11_NUMATR   , Nil})
    AAdd(aFina100, {"E5_CCUSTO" , P11->P11_CUSTO    , Nil})
    If !Empty(P11->P11_CONTAD)
        AAdd(aFina100, {"E5_DEBITO" , P11->P11_CONTAD, Nil})

        nOper := 4 // Receber.
    EndIf
    If !Empty(P11->P11_CONTAC)
        AAdd(aFina100, {"E5_CREDITO", P11->P11_CONTAC, Nil})

        nOper := 3 // Pagar.
    EndIf

    MsExecAuto({|w, x, y| FINA100(w, x, y)}, 0, aFina100, nOper)

    If lMsErroAuto
        aErro := GetAutoGRLog()
        cErro := ""

        For nX := 1 To Len(aErro)
            cErro += aErro[nX] + Chr(13)+Chr(10)
        Next nX

        cErroMov := cErro
    EndIf

Return !lMsErroAuto
