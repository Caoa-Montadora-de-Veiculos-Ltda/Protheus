#Include "TOTVS.ch"

Static __aAlcDBM    := {}
Static __aAlcSCR    := {}
Static __aColsOri   := {}
Static __aConApro   := {}
Static __aCposPos   := Nil
Static __aCposSCR   := Nil
Static __aCposDBM   := Nil
Static __aVarCabc   := {}
Static __cGrupo     := ""
Static __lReseta    := Nil

/*/{Protheus.doc} F0116701
Realiza a cópia do aCols da rotina MATA121 (Pedido de Compra para posterior uso).

@type       User Function
@author     Rafael Riego
@since      16/09/2025
/*/
User Function F0116701()
    If Altera
        __aColsOri := AClone(aCols)
        SalvaCabec()
        SalvaAprov()
        SalvaAlcad()
    EndIf
Return Nil

/*/{Protheus.doc} F0116702
Realiza a deleção dos arrays contendo valores originais.

@type   User Function
@author Rafael Riego
@since  16/09/2025
/*/
User Function F0116702()
    FwFreeArray(__aAlcDBM)
    FwFreeArray(__aAlcSCR)
    FwFreeArray(__aColsOri)
    FwFreeArray(__aConApro)
    FwFreeArray(__aVarCabc)
    __aAlcDBM   := {}
    __aAlcSCR   := {}
    __aColsOri  := {}
    __aConApro  := {}
    __aVarCabc  := {}
    __cGrupo    := ""
Return Nil

/*/{Protheus.doc} F0116703
Realiza a verificação se há necessidade de resetar a alçada ou não.

@type   User Function
@author Rafael Riego
@since  16/09/2025
@param  nOperacao, numeric, operaçao sendo realizada (1-Inclusão; 2-Transf. Superior; 3-Exclusão; 4-Aprovação; 5-Estorno; 6-Bloqueio)
@return logical, retorna se deve resetar ou não a alçada
@story 03/11/2026;Wanderley M Silva;Verifica necessidade de reset da alcada dinamicamente entre Grid e Cabecalho Chamado 000936
/*/
User Function F0116703(nOperacao As Numeric) As Logical

    Local aCpsParam   As Array
    Local nCabecalho  As Numeric
    Local nCampo      As Numeric
    Local nDeletado   As Numeric
    Local nLinha      As Numeric
    Local nPosCampo   As Numeric
    Local cCampoParam As Character

    __lReseta := .F.

    // Alteracao de linhas (Exclusao/Inclusao de item) reseta direto
    If Len(aCols) != Len(__aColsOri)
        Return __lReseta := .T.
    EndIf

    // 1. Valida campos de CABECALHO mapeados dinamicamente
    If !Empty(__aVarCabc)
        For nCabecalho := 1 To Len(__aVarCabc)
            // Consulta o valor vigente no Dicionario De-Para e cruza com valor original (SalvaCabec)
            If RetM120Var(__aVarCabc[nCabecalho][1]) != __aVarCabc[nCabecalho][2]
                Return __lReseta := .T.
            EndIf
        Next nCabecalho
    EndIf

    // 2. Valida campos de GRID mapeados
    If __aCposPos == Nil
        __aCposPos := {}
        aCpsParam  := StrTokArr2(SuperGetMV("FS_C011671", .F., "C7_QUANT|C7_PRECO|C7_TOTAL"), "|")

        For nCampo := 1 To Len(aCpsParam)
            cCampoParam := Upper(AllTrim(aCpsParam[nCampo]))

            If Empty(cCampoParam)
                Loop
            EndIf
            
            // Se achar o campo do parâmetro no Grid, joga pro monitoramento de array
            If (nPosCampo := AScan(aHeader, {|header| Upper(AllTrim(header[2])) == cCampoParam})) > 0
                If Type("SC7->" + cCampoParam) != "U" .And. X3USO(GetSX3Cache(cCampoParam, "X3_USADO"))
                    AAdd(__aCposPos, {cCampoParam, nPosCampo})
                EndIf
            EndIf
        Next nCampo

        //Id 542 - Sempre que for alterado o status em elaboração (C7_XSTATU2) a alçada deve ser criada/resetada
        If SC7->(FieldPos("C7_XSTATU2")) > 0 .And. AScan(__aCposPos, {|cpos| cpos[1] == "C7_XSTATU2"}) == 0
            If (nPosCampo := AScan(aHeader, {|header| Upper(AllTrim(header[2])) == "C7_XSTATU2"})) > 0
                AAdd(__aCposPos, {"C7_XSTATU2", nPosCampo})
            EndIf
        EndIf

        FwFreeArray(aCpsParam)

        // Se o parametro for só cabecalho, __aCposPos fica vazio e segue vida (não aborta)
        If Empty(__aCposPos) .And. Empty(__aVarCabc)
            __aCposPos := Nil
            Return __lReseta := .T.
        EndIf
    EndIf

    // Monitora alterações fisicas no aCols para os campos mapeados
    If !Empty(__aCposPos)
        nDeletado := Len(aHeader) + 1

        For nLinha := 1 To Len(aCols)
            For nCampo := 1 To Len(__aCposPos)
                If aCols[nLinha][nDeletado] .Or. ;
                   aCols[nLinha][__aCposPos[nCampo][2]] != __aColsOri[nLinha][__aCposPos[nCampo][2]]
                    __lReseta := .T.
                    Exit
                EndIf
            Next nCampo
            If __lReseta
                Exit
            EndIf
        Next nLinha
    EndIf

Return __lReseta

/*/{Protheus.doc} F0116704
Restaura o campo C7_CONAPRO quando não há reset na alçada e o campo C7_APROV quando a mesma é resetada.

@type   User Function
@author Rafael Riego
@since  16/09/2025
/*/
User Function F0116704()

    Local aArea     As Array
    Local nItem     As Numeric
    Local lGravaGrp As Logical

    aArea := {SC7->(GetArea()), GetArea()}

    lGravaGrp := !(Empty(__cGrupo))

    For nItem := 1 To Len(__aConApro)
        SC7->(DbGoTo(__aConApro[nItem][1]))
        If SC7->(RecNo()) == __aConApro[nItem][1]
            RecLock("SC7", .F.)
            //Caso não a alçada não seja resetada restaura o campo C7_CONAPRO como estava antes
            If !__lReseta
                SC7->C7_CONAPRO := __aConApro[nItem][2]
            EndIf

            If lGravaGrp
                SC7->C7_APROV   := __cGrupo
            EndIf
            SC7->(MsUnlock())
        EndIf
    Next nItem

    If !__lReseta
        //caso não seja para resetar a alçada, deleta e restaura a alçada anterior
        RestAlcada()
    EndIf

    AEval(aArea, {|area| RestArea(area)})

Return Nil

/*/{Protheus.doc} F0116705
Força o retorno como falso para que a alçada não entre como liberada.

@type   User Function
@author Rafael Riego
@since  30/10/2025
@param  aDocumento, array, array contendo informações do item da alçada (paramixb[1] do PE MTALCFIM)
@return logical, retorno que definirá se reseta o campo C7_CONAPRO ou nao
/*/
User Function F0116705(aDocumento As Array) As Logical

    Local lRetorno As Logical

    lRetorno := .T.

    If FwIsInCallStack("A120GRAVA") .And. FwIsInCallStack("MAENTCTB") .And. FwIsInCallStack("MAALCDOC") .And. Altera
        lRetorno := .F.
        __cGrupo   := If(aDocumento[6] == Nil, "", aDocumento[6])
    EndIf

Return lRetorno

/*/{Protheus.doc} SalvaCabec
Salva as variáveis de cabeçalho (private e public) para posterior verificação. 
As variáveis devem ser adicionadas conforme necessidade seguindo o formato correto.

@type   Static Function
@author Rafael Riego
@since  16/09/2025
/*/
Static Function SalvaCabec()

    Local aCpsParam := StrTokArr2(SuperGetMV("FS_C011671", .F., "C7_QUANT|C7_PRECO|C7_TOTAL"), "|")
    Local nCampo    := 0
    Local cCampo    := ""
    Local uValor    := Nil

    __aVarCabc := {} // Reseta a variavel estatica
    
    For nCampo := 1 To Len(aCpsParam)
        cCampo := Upper(AllTrim(aCpsParam[nCampo]))
        If !Empty(cCampo)
            uValor := RetM120Var(cCampo)
            // Se encontrou no Dicionario De-Para, salva na memoria
            If uValor != Nil
                AAdd(__aVarCabc, {cCampo, uValor})
            EndIf
        EndIf
    Next nCampo

Return Nil

/*/{Protheus.doc} SalvaAprov
Salva o campo C7_CONAPRO dos itens antes da alteração.

@type   Static Function
@author Rafael Riego
@since  16/09/2025
@param  cFilSC7, character, filial da SC7
@param  cPedCompra, character, número do pedido de compra
/*/
Static Function SalvaAprov(cFilSC7 As Character, cPedCompra As Character) 

    Local aArea     As Array
    Local cChaveSC7 As Character    
    
    aArea := {SC7->(GetArea()), GetArea()}

    Default cFilSC7     := SC7->C7_FILIAL
    Default cPedCompra  := SC7->C7_NUM

    cChaveSC7 := cFilSC7 + cPedCompra

    SC7->(DbSetOrder(1))
    If SC7->(MsSeek(cChaveSC7))
        While SC7->(!(EoF())) .And. cChaveSC7 == (SC7->C7_FILIAL + SC7->C7_NUM)
            AAdd(__aConApro, {SC7->(RecNo()), SC7->C7_CONAPRO})
            SC7->(DbSkip())
        End
    EndIf

    AEval(aArea, {|area| RestArea(area)})

Return Nil

/*/{Protheus.doc} SalvaAlcad
Salva a alçada completa (SCR e DBM) para restaurar posteriormente a alteração (quando não se deve resetar).

@type   Static Function
@author Rafael Riego
@since  31/10/2025
/*/
Static Function SalvaAlcad()

    Local aLinhaDBM     As Array
    Local aLinhaSCR     As Array
    Local cFilialDBM    As Character
    Local cFilialSCR    As Character
    Local nCampo        As Numeric
    Local nRecnoSCR     As Numeric

    aArea := {SC7->(GetArea()), SCR->(GetArea()), DBM->(GetArea()), GetArea()}

    __aCposDBM  := IIf(__aCposDBM == Nil, FwSX3Util():GetAllFields("DBM", .F.), __aCposDBM)
    __aCposSCR  := IIf(__aCposSCR == Nil, FwSX3Util():GetAllFields("SCR", .F.), __aCposSCR)

    aLinhaDBM   := {}
    aLinhaSCR   := {}
    cFilialSCR  := FwXFilial("SCR", FwXFilial("SC7"))
    cFilialDBM  := FwXFilial("DBM", FwXFilial("SC7"))

    SCR->(DbSetOrder(1))
    If SCR->(DbSeek(cFilialSCR + "IP" + SC7->C7_NUM))
        nRecnoSCR := SCR->(RecNo())
        While SCR->(!(EoF())) .And. SCR->CR_FILIAL == cFilialSCR .And. AllTrim(SCR->CR_NUM) = SC7->C7_NUM .And. SCR->CR_TIPO == "IP"
            aLinhaSCR := {}
            For nCampo := 1 To Len(__aCposSCR)
                AAdd(aLinhaSCR, &("SCR->" + __aCposSCR[nCampo]))
            Next nCampo
            AAdd(__aAlcSCR, AClone(aLinhaSCR))
            FwFreeArray(aLinhaSCR)
            SCR->(DbSkip())
        End
    
        SCR->(DbGoTo(nRecnoSCR))

        DBM->(DbSetOrder(1))
        If DBM->(DbSeek(cFilialDBM + SCR->CR_TIPO + SCR->CR_NUM))
            While DBM->(!(EoF())) .And. DBM->DBM_FILIAL == cFilialDBM .And. DBM->DBM_NUM = SCR->CR_NUM .And. DBM->DBM_TIPO == SCR->CR_TIPO
                aLinhaDBM := {}
                For nCampo := 1 To Len(__aCposDBM)
                    AAdd(aLinhaDBM, &("DBM->" + __aCposDBM[nCampo]))
                Next nCampo
                AAdd(__aAlcDBM, AClone(aLinhaDBM))
                FwFreeArray(aLinhaDBM)
                DBM->(DbSkip())
            End
        EndIf
    EndIf

    AEval(aArea, {|area| RestArea(area)})

Return Nil

/*/{Protheus.doc} RestAlcada
Restaura a alçada (SCR e DBM).

@type   Static Function
@author Rafael Riego
@since  31/10/2025
/*/
Static Function RestAlcada() 

    Local aArea         As Array
    Local cFilialSCR    As Character
    Local nAlcada       As Numeric
    Local nCampo        As Numeric
    
    If !(Empty(__aAlcSCR)) //não é necessário verificar a DBM
        aArea       := GetArea()
        cFilialSCR  := FwXFilial("SCR", FwXFilial("SC7"))
        cFilialDBM  := FwXFilial("DBM", FwXFilial("SC7"))

        SCR->(DbSetOrder(1))
        If SCR->(DbSeek(cFilialSCR + "IP" + SC7->C7_NUM))
            While SCR->(!(EoF())) .And. SCR->CR_FILIAL == cFilialSCR .And. AllTrim(SCR->CR_NUM) = SC7->C7_NUM .And. SCR->CR_TIPO == "IP"
                RecLock("SCR")
                SCR->(DbDelete())
                SCR->(MsUnlock())
                SCR->(DbSkip())
            End
        EndIf

        DBM->(DbSetOrder(1))
        If DBM->(DbSeek(cFilialDBM + "IP" + SC7->C7_NUM))
            While DBM->(!(EoF())) .And. DBM->DBM_FILIAL == cFilialDBM .And. AllTrim(DBM->DBM_NUM) = SC7->C7_NUM .And. DBM->DBM_TIPO == "IP"
                RecLock("DBM")
                DBM->(DbDelete())
                DBM->(MsUnlock())
                DBM->(DbSkip())
            End
        EndIf

        DbSelectArea("SCR")

        For nAlcada := 1 To Len(__aAlcSCR)
            RecLock("SCR", .T.)
            For nCampo := 1 To Len(__aCposSCR)
                &(__aCposSCR[nCampo]) := __aAlcSCR[nAlcada][nCampo]
            Next nCampo
            SCR->(MsUnlock())
        Next nAlcada

        //Caso seja por entidade contábil
        If !(Empty(__aAlcDBM))
            DbSelectArea("DBM")

            For nAlcada := 1 To Len(__aAlcDBM)
                RecLock("DBM", .T.)
                For nCampo := 1 To Len(__aCposDBM)
                    &(__aCposDBM[nCampo]) := __aAlcDBM[nAlcada][nCampo]
                Next nCampo
                DBM->(MsUnlock())
            Next nAlcada
        EndIf
        FwRestArea(aArea)
    EndIf

Return Nil

/*/{Protheus.doc} F0116706
Pedido de compra ao alterar campos fora do parâmetro FS_C011671.

@type   User Function
@author Rafael Riego
@since  21/11/2025
@param   cNumSC7, character, número do pedido
/*/
User Function F0116706(cNumSC7 As Character)

    Local cMensagem As Character
    Local cTitulo   As Character

    Default cNumSC7 := SC7->C7_NUM

    If AlcadaAprv(cNumSC7)
        cMensagem  :=   "Alterações realizadas não impactam na alçada de aprovação." + CRLF +;
                        "Deseja enviar nova cópia ao fornecedor e demais envolvidos?"
        cTitulo    :=   "Alteração de Pedido de Compra"

        If FwAlertYesNo(cMensagem, cTitulo)
            U_ZCOMR001()
        EndIf
    EndIf

Return Nil

/*/{Protheus.doc} AlcadaAprv
Retorna se existem itens da alçada de aprovação que ainda nao foram aprovados.

@type   Static Function
@author Rafael Riego
@since  25/11/2025
@param  cNumSC7, character, número do pedido
@return logical, verdadeiro caso alçada não exista ou esteja 100% aprovada
/*/
Static Function AlcadaAprv(cNumSC7 As Character) As Logical

    Local cQuery    As Character

    cQuery := " SELECT COUNT(0) ALCAPROV " 
    cQuery += " FROM " + RetSQLName("SCR") + " SCR "
    cQuery += " WHERE SCR.D_E_L_E_T_ = ? "
    cQuery +=   " AND SCR.CR_FILIAL = ? "
    cQuery +=   " AND SCR.CR_NUM = ? "
    cQuery +=   " AND SCR.CR_TIPO IN (?, ?) "
    cQuery +=   " AND SCR.CR_STATUS <> ? "
    cQuery +=   " AND SCR.CR_STATUS <> ? "

Return MPSysExecScalar(ChangeQuery(cQuery), "ALCAPROV", {Space(1), FwXFilial("SCR"), cNumSC7, "IP", "PC", "03", "05"}) == 0


/*/{Protheus.doc} RetM120Var
Dicionario De-Para que mapeia campos da SC7 para as variaveis de memoria 
hardcoded (PRIVATEs) nativas da rotina MATA120. 

@type   Static Function
@author Refatorado
/*/
Static Function RetM120Var(cCampo)
    
    Local uRet      := Nil
    Local cUpperCmp := Upper(AllTrim(cCampo))

    // Validacao Type() aplicada para evitar crash (Variable Does Not Exist) 
    // caso a rotina seja executada via ExecAuto/Job (onde a UI não monta as vars)
    Do Case
        Case cUpperCmp == "C7_COND"    ; uRet := IIf(Type("cCondicao")  != "U", cCondicao, Nil)
        Case cUpperCmp == "C7_CONTATO" ; uRet := IIf(Type("cContato")   != "U", cContato, Nil)
        Case cUpperCmp == "C7_FILENT"  ; uRet := IIf(Type("cFilialEnt") != "U", cFilialEnt, Nil)
        Case cUpperCmp == "C7_MOEDA"   ; uRet := IIf(Type("nMoedaPed")  != "U", nMoedaPed, Nil)
        Case cUpperCmp == "C7_TXMOEDA" ; uRet := IIf(Type("nTxMoeda")   != "U", nTxMoeda, Nil)
        Case cUpperCmp == "C7_TPFRETE" ; uRet := IIf(Type("cTpFrete")   != "U", cTpFrete, Nil)
        Case cUpperCmp == "C7_FRETE" .Or. cUpperCmp == "C7_VALFRE" ; uRet := IIf(Type("aValores") == "A", aValores[3], Nil)
        Case cUpperCmp == "C7_DESPESA" ; uRet := IIf(Type("aValores") == "A", aValores[4], Nil)
        Case cUpperCmp == "C7_SEGURO"  ; uRet := IIf(Type("aValores") == "A", aValores[7], Nil)
        Case cUpperCmp == "C7_VLDESC"  ; uRet := IIf(Type("aValores") == "A", aValores[2], Nil)
        Case cUpperCmp == "C7_DESC1"   ; uRet := IIf(Type("nDesc1")     != "U", nDesc1, Nil)
        Case cUpperCmp == "C7_DESC2"   ; uRet := IIf(Type("nDesc2")     != "U", nDesc2, Nil)
        Case cUpperCmp == "C7_DESC3"   ; uRet := IIf(Type("nDesc3")     != "U", nDesc3, Nil)
        Case cUpperCmp == "C7_MSG"     ; uRet := IIf(Type("cMsg")       != "U", cMsg, Nil)
        Case cUpperCmp == "C7_REAJUST" ; uRet := IIf(Type("cReajuste")  != "U", cReajuste, Nil)
        Case cUpperCmp == "C7_FRETCON" ; uRet := IIf(Type("nFreteCon")  != "U", nFreteCon, Nil)
        Case cUpperCmp == "C7_TRANSP"  ; uRet := IIf(Type("cTransp")    != "U", cTransp, Nil)
        Case cUpperCmp == "C7_TRANSLJ" ; uRet := IIf(Type("cTransLj")   != "U", cTransLj, Nil)
    EndCase

Return uRet
