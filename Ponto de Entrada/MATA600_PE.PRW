#Include "PROTHEUS.CH"
#Include "FWMVCDEF.CH"
#Include "TOPCONN.CH"

//------------------------------------------------------------------------------
// Campos complementares do SD2 que o MATA600 (A600Commit) NAO repassa ao
// MaNfs2Nfs e que devem ser gravados apos a geracao da nota.
// Pode ser sobrescrito pelo parametro ZF_600CPO (separado por "|").
//------------------------------------------------------------------------------
#Define ZF600_CPOS_PADRAO "D2_CCUSTO|D2_CONTA|D2_ITEMCC|D2_CLVL|D2_LOCALIZ|D2_XIDEXT"

// Snapshot tirado no MODELPOS (antes do commit padrao)
Static __bA600Cmt   := Nil      // bloco de commit original do MATA600 (A600Commit)
Static __oMdlWrap   := Nil      // modelo que ja recebeu o "wrapper" de commit
Static __aSnap600   := Nil      // dados capturados do grid para gravacao posterior

//------------------------------------------------------------------------------
/*/{Protheus.doc} MATA600
Ponto de entrada MVC do MATA600.

Por que nao usar MODELCOMMITTTS / MODELCOMMITNTTS:
  O MATA600 define um bloco de commit proprio (A600Commit) no MPFormModel e
  NAO chama FWFormCommit. Esses IDs so sao disparados pelo FWFormCommit, por
  isso nunca chegam aqui. Alem disso o MaNfs2Nfs (MATA461) desliga todos os
  pontos de entrada quando FWIsInCallStack("MATA600") (variavel __lMATA600).

Solucao:
  No MODELPOS (que e disparado antes do commit) o modelo e "embrulhado":
  o bloco de commit original e guardado e substituido por U_ZF600Cmt, que
  executa o A600Commit original e, se a nota foi gerada, grava no SD2 os
  campos complementares lidos do grid ITENSDETAIL.
/*/
//------------------------------------------------------------------------------
User Function MATA600()
Local _aArea        := GetArea()                                As Array
Local _aParam       := PARAMIXB                                 As Array
Local _oObjeto      := Nil                                      As Object
Local _cIdPonto     := ""                                       As Character
Local _xRet         := .T.                                      As Variant

Begin Sequence

    If ValType(_aParam) <> "A" .Or. Len(_aParam) < 2
        Break
    EndIf

    _oObjeto  := _aParam[1]
    _cIdPonto := IIf(ValType(_aParam[2]) == "C", _aParam[2], "")

    Do Case
        Case _cIdPonto == "MODELPOS"
            // Ultimo ponto MVC antes do commit: captura dados e instala o wrapper
            /* Não sera utilizado pois pode existir contabilização esta forma somente atualiza os registros após a gravação e finalização do SD2 
                , não contabilizando (se estiver On Line) e não atuando nos outros pontos.
                Foi pensado assim pois o MVC não interage quando inicia a gravação e todos os pontos de Entrada foram inativados para o Mata600
            If ValType(_oObjeto) == "O" .And. _oObjeto:GetOperation() == MODEL_OPERATION_INSERT
                ZF600Snap(_oObjeto)
                ZF600Wrap(_oObjeto)
            EndIf
            */
            _xRet := .T.

        Case _cIdPonto == "BUTTONBAR"
            _xRet := {}
            Aadd(_xRet, { ;
                        "Importar itens", ;
                        "Importar itens arq CSV", ;
                        { || U_ZFISF011( IIf(ValType(_oObjeto) == "O" .And. _oObjeto:ClassName() == "FWFORMVIEW", _oObjeto, Nil) ) } ;
                        })            
            //Aadd(_xRet, {"Importar itens", "Importar itens arq CSV", {|| U_ZFISF011()}})
    End Case

End Sequence

RestArea(_aArea)
Return _xRet


//------------------------------------------------------------------------------
/*/{Protheus.doc} ZF600Wrap
Substitui o bloco de commit do modelo por U_ZF600Cmt, guardando o original.
Protegido contra dupla instalacao (MODELPOS pode rodar mais de uma vez).
/*/
//------------------------------------------------------------------------------
Static Function ZF600Wrap(oModel As Object)
Local lOk := .F. As Logical

    // Ja instalado neste mesmo objeto de modelo
    If ValType(__oMdlWrap) == "O" .And. __oMdlWrap == oModel .And. ValType(__bA600Cmt) == "B"
        Return .T.
    EndIf
    //If AttIsMemberOf(oModel, "bCommit") .And. ValType(oModel:bCommit) == "B"
    If ValType(oModel:bCommit) == "B"
        __bA600Cmt     := oModel:bCommit
        oModel:bCommit := {|oMdl| U_ZF600Cmt(oMdl) }
        __oMdlWrap     := oModel
        lOk            := .T.
    EndIf

    If .Not. lOk
        FwLogMsg("WARN",, "MATA600_PE", "ZF600Wrap", "", "01", ;
                 "Nao foi possivel instalar o commit complementar no MATA600 (bCommit inacessivel).")
    EndIf

Return lOk


//------------------------------------------------------------------------------
/*/{Protheus.doc} ZF600Cmt
Commit "embrulhado": executa o A600Commit padrao e depois grava os campos
complementares no SD2 recem gerado.
/*/
//------------------------------------------------------------------------------
User Function ZF600Cmt(oModel As Object) As Logical
Local lRet   := .F.        As Logical
Local bOrig  := __bA600Cmt As CodeBlock
Local aSnap  := __aSnap600 As Array

    // Limpa os statics antes de qualquer coisa (proxima inclusao comeca limpa)
    __bA600Cmt := Nil
    __oMdlWrap := Nil
    __aSnap600 := Nil

    If ValType(bOrig) <> "B"
        Return .F.
    EndIf

    // 1) Commit PADRAO (A600Commit -> MaNfs2Nfs)
    lRet := Eval(bOrig, oModel)

    // 2) Complemento customizado do SD2
    If lRet .And. ValType(aSnap) == "A" .And. Len(aSnap[5]) > 0
        ZF600GrvSD2(aSnap)
    EndIf

Return lRet


//------------------------------------------------------------------------------
/*/{Protheus.doc} ZF600Snap
Captura (antes do commit) cliente/loja, o ultimo RECNO do SD2 e, para cada
linha nao deletada do grid, os campos complementares preenchidos.

__aSnap600 := { cCliente, cLoja, dEmissao, nRecIni, aLinhas }
aLinhas    := { { cItemModelo, cCod, { {cCampo, xValor}, ... } }, ... }
/*/
//------------------------------------------------------------------------------
Static Function ZF600Snap(oModel As Object)
Local oCab      := oModel:GetModel("CABMASTER")                     As Object
Local oGrid     := oModel:GetModel("ITENSDETAIL")                   As Object
Local oStruct   := oGrid:GetStruct()                                As Object
Local jFld      := Nil                                              As Json
Local aCampos   := StrTokArr2(AllTrim(SuperGetMV("ZF_600CPO", .F., ZF600_CPOS_PADRAO)), "|", .F.) As Array
Local aCposOk   := {}                                               As Array
Local aLinhas   := {}                                               As Array
Local aVals     := {}                                               As Array
Local cCliente  := ""                                               As Character
Local cLoja     := ""                                               As Character
Local cCampo    := ""                                               As Character
Local xValor    := Nil                                              As Variant
Local nLin      := 0                                                As Numeric
Local nX        := 0                                                As Numeric
Local nLinAtu   := oGrid:GetLine()                                  As Numeric

    __aSnap600 := Nil

    // Cliente/Loja: mesmo dado que o A600Commit usa (jFld600), com fallback no cabecalho
    If FindFunction("GetJfld600")
        jFld := GetJfld600()
    EndIf
    If ValType(jFld) == "J" .And. jFld:HasProperty("A1_COD")
        cCliente := jFld["A1_COD"]
        cLoja    := jFld["A1_LOJA"]
    Else
        cCliente := oCab:GetValue("F2_CLIENTE")
        cLoja    := oCab:GetValue("F2_LOJA")
    EndIf

    // Somente campos reais do SD2, existentes no modelo e nao virtuais
    For nX := 1 To Len(aCampos)
        cCampo := PadR(Upper(AllTrim(aCampos[nX])), 10)
        If .Not. Empty(cCampo) .And. SD2->(FieldPos(cCampo)) > 0 .And. ;
           oStruct:HasField(AllTrim(cCampo)) .And. GetSX3Cache(cCampo, "X3_CONTEXT") <> "V"
            aAdd(aCposOk, AllTrim(cCampo))
        EndIf
    Next nX

    If Len(aCposOk) == 0
        Return Nil
    EndIf

    For nLin := 1 To oGrid:Length()
        If oGrid:IsDeleted(nLin) .Or. Empty(oGrid:GetValue("D2_COD", nLin))
            Loop
        EndIf
        aVals := {}
        For nX := 1 To Len(aCposOk)
            xValor := oGrid:GetValue(aCposOk[nX], nLin)
            If ZF600DeveGravar(xValor)
                aAdd(aVals, {aCposOk[nX], xValor})
            EndIf
        Next nX
        // Mesmo sem valores a linha entra, para manter o pareamento por posicao
        aAdd(aLinhas, {oGrid:GetValue("D2_ITEM", nLin), oGrid:GetValue("D2_COD", nLin), aVals})
    Next nLin

    If nLinAtu > 0 .And. nLinAtu <= oGrid:Length()
        oGrid:GoLine(nLinAtu)
    EndIf

    // MaNfs2Nfs ordena os itens pelo D2_ITEM original e grava na mesma ordem
    aSort(aLinhas,,, {|x,y| x[1] < y[1] })

    // So vale a pena se alguma linha tiver valor a gravar
    If aScan(aLinhas, {|x| Len(x[3]) > 0 }) == 0
        Return Nil
    EndIf

    __aSnap600 := { cCliente, cLoja, dDataBase, ZF600MaxRec(), aLinhas }

Return Nil


//------------------------------------------------------------------------------
/*/{Protheus.doc} ZF600GrvSD2
Localiza os SD2 gerados pelo MaNfs2Nfs (RECNO > snapshot, mesmo cliente/loja/
emissao) e grava os campos complementares.

Pareamento: o MaNfs2Nfs renumera D2_ITEM (Soma1) e pode quebrar em mais de
uma nota (MV_NUMITEN), por isso o vinculo e feito pela ordem de gravacao
(R_E_C_N_O_) conferindo o D2_COD; se divergir, busca a 1a linha livre com
o mesmo produto.
/*/
//------------------------------------------------------------------------------
Static Function ZF600GrvSD2(aSnap As Array)
Local aAreaSD2  := SD2->(GetArea())             As Array
Local aArea     := GetArea()                    As Array
Local cAlias    := GetNextAlias()               As Character
Local aLinhas   := aSnap[5]                     As Array
Local aUsada    := Array(Len(aLinhas))          As Array
Local aVals     := {}                           As Array
Local nIdx      := 0                            As Numeric
Local nPos      := 0                            As Numeric
Local nX        := 0                            As Numeric
Local nPosCpo   := 0                            As Numeric
Local nGravados := 0                            As Numeric
Local cCliente  := aSnap[1]                     As Character
Local cLoja     := aSnap[2]                     As Character
Local cEmissao  := DToS(aSnap[3])               As Character
Local nRecIni   := aSnap[4]                     As Numeric

    aFill(aUsada, .F.)

    BeginSql Alias cAlias
        SELECT SD2.R_E_C_N_O_ AS RECSD2, SD2.D2_COD
        FROM   %Table:SD2% SD2
        WHERE  SD2.D2_FILIAL  = %xFilial:SD2%
          AND  SD2.D2_CLIENTE = %Exp:cCliente%
          AND  SD2.D2_LOJA    = %Exp:cLoja%
          AND  SD2.D2_EMISSAO = %Exp:cEmissao%
          AND  SD2.R_E_C_N_O_ > %Exp:nRecIni%
          AND  SD2.%NotDel%
        ORDER BY SD2.R_E_C_N_O_
    EndSql

    Begin Transaction

    While (cAlias)->(.Not. EoF())
        nIdx++

        // 1o: mesma posicao e mesmo produto | 2o: primeira linha livre do mesmo produto
        nPos := 0
        If nIdx <= Len(aLinhas) .And. .Not. aUsada[nIdx] .And. ;
           AllTrim(aLinhas[nIdx][2]) == AllTrim((cAlias)->D2_COD)
            nPos := nIdx
        Else
            nPos := aScan(aLinhas, {|x| AllTrim(x[2]) == AllTrim((cAlias)->D2_COD) })
            While nPos > 0 .And. aUsada[nPos]
                nPos := aScan(aLinhas, {|x| AllTrim(x[2]) == AllTrim((cAlias)->D2_COD) }, nPos + 1)
            EndDo
        EndIf

        If nPos > 0
            aUsada[nPos] := .T.
            aVals := aLinhas[nPos][3]
            If Len(aVals) > 0
                SD2->(DbGoTo((cAlias)->RECSD2))
                If SD2->(.Not. EoF()) .And. RecLock("SD2", .F.)
                    For nX := 1 To Len(aVals)
                        nPosCpo := SD2->(FieldPos(aVals[nX][1]))
                        If nPosCpo > 0
                            SD2->(FieldPut(nPosCpo, aVals[nX][2]))
                        EndIf
                    Next nX
                    SD2->(MsUnlock())
                    nGravados++
                EndIf
            EndIf
        EndIf

        (cAlias)->(DbSkip())
    EndDo

    End Transaction

    (cAlias)->(DbCloseArea())

    If nGravados == 0
        FwLogMsg("WARN",, "MATA600_PE", "ZF600GrvSD2", "", "02", ;
                 "Nenhum SD2 complementado. Cliente " + cCliente + "/" + cLoja + " RecIni " + cValToChar(nRecIni))
    EndIf

    RestArea(aArea)
    RestArea(aAreaSD2)
Return nGravados > 0


//------------------------------------------------------------------------------
// Ultimo R_E_C_N_O_ do SD2 antes do commit (marco para achar os itens gerados)
//------------------------------------------------------------------------------
Static Function ZF600MaxRec() As Numeric
Local cAlias := GetNextAlias()  As Character
Local nRec   := 0               As Numeric

    BeginSql Alias cAlias
        SELECT COALESCE(MAX(SD2.R_E_C_N_O_), 0) AS MAXREC
        FROM   %Table:SD2% SD2
    EndSql
    If (cAlias)->(.Not. EoF())
        nRec := (cAlias)->MAXREC
    EndIf
    (cAlias)->(DbCloseArea())
Return nRec


Static Function ZF600DeveGravar(xValor As Variant) As Logical
Local cTipo := ValType(xValor) As Character
    If cTipo == "C"
        Return .Not. Empty(AllTrim(xValor))
    ElseIf cTipo == "N"
        Return xValor <> 0
    ElseIf cTipo == "D"
        Return .Not. Empty(xValor)
    ElseIf cTipo == "L"
        Return .T.
    EndIf
Return .F.


User Function ZF600SetGrid(cCcusto , cOper ) As Logical

    Local oModel     := FWModelActive()                  As Object
    Local oGrid      := Nil                              As Object
    Local oStruct    := Nil                              As Object
    Local nLin       := 0                                As Numeric
    Local nQtdLin    := 0                                As Numeric
    Local lOk        := .T.                              As Logical
    Local cMsgErro   := ""                               As Character

    If oModel == Nil .Or. .Not. oModel:IsActive()
        Return .F.
    EndIf

    // Ajuste o ID do submodelo conforme o MPFormModel real do MATA600 no seu RPO
    oGrid := oModel:GetModel("SD2DETAIL")
    If oGrid == Nil
        Return .F.
    EndIf

    oStruct := oGrid:GetStruct()
    nQtdLin := oGrid:Length()

    For nLin := 1 To nQtdLin
        oGrid:GoLine(nLin)

        If oGrid:IsDeleted()
            Loop
        EndIf

        If .Not. Empty(cCcusto) .And. oStruct:HasField("D2_CCUSTO")
            If .Not. oGrid:SetValue("D2_CCUSTO", cCcusto)
                cMsgErro := oModel:GetErrorMessage()[6]
                lOk := .F.
                Exit
            EndIf
        EndIf

        // D2_OPER raramente existe fisicamente no SD2; valide antes no oStruct
        If .Not. Empty(cOper) .And. oStruct:HasField("D2_OPER")
            If .Not. oGrid:SetValue("D2_OPER", cOper)
                cMsgErro := oModel:GetErrorMessage()[6]
                lOk := .F.
                Exit
            EndIf
        EndIf
    Next nLin

    If .Not. lOk .And. .Not. Empty(cMsgErro)
        Help(,, "ZF600SETGRID",, cMsgErro, 1, 0)
    EndIf

Return lOk
