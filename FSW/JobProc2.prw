#include "totvs.ch"

/*/{Protheus.doc} JobProc2
Schedule utilizado para processar o MSExecAuto do cadastro de fornecedores.
@type userfunction
@author TOTVS
@since 25/03/2024
@version 12.1.2410
/*/
User Function JobProc2(aParam)

    // Seta job para nao consumir licenças.
    //RpcSetType(3) ==> PCCRFO - 13/11/2026 - Chamado 000963

    // Seta job para empresa e filial desejada.
    RpcSetEnv(aParam[1], aParam[2],,, 'FIN')

    Fornecedores()

    RpcClearEnv()

Return
/*/{Protheus.doc} Fornecedores
Processa o cadastro de Fornecedores.
@type staticfunction
@author TOTVS
@since 25/03/2024
@version 12.1.2410
/*/
Static Function Fornecedores()
    Local cQuery    as Character
    Local oQry      as Object
    Local nParam    as Numeric
    Local cAliasQry as Character
    Local aPendente as Array

    cAliasQry := GetNextAlias()
    nParam    := 1
    aPendente := {"P", " "} // Status para pendente de processamento.

    cQuery := "SELECT ZZX.R_E_C_N_O_ RECZZX "
    cQuery += "FROM " + RetSQLName("ZZX") + " ZZX "
    cQuery += "WHERE ZZX.ZZX_FILIAL = ? "
    cQuery += "AND ZZX.ZZX_STATUS IN (?) "
    cQuery += "AND ZZX.D_E_L_E_T_ = ' ' "

    cQuery := ChangeQuery(cQuery)
    oQry := FWPreparedStatement():New(cQuery)

    oQry:SetString(nParam++, FWxFilial("ZZX"))
    oQry:SetIn(nParam++, aPendente)

    cAliasQry := MPSYSOpenQuery(oQry:GetFixQuery(), cAliasQry)

    If (cAliasQry)->(!EOF())
        While (cAliasQry)->(!EOF())
            ZZX->(DbGoTo((cAliasQry)->RECZZX))
            
            U_FSJbPrc2()

            (cAliasQry)->(DBSkip())
        EndDo
    EndIf

    (cAliasQry)->(DBCloseArea())

    FwFreeObj(oQry)

Return

/*/{Protheus.doc} FSJbPrc2
Executa a inclusão/alteração do Fornecedor
@type staticfunction
@author TOTVS
@since 25/03/2024
@history 06/03/2026 ,Plinio Ribeiro ,Chamado 655 + Ajustes Codigo/Loja na Inclusao de Pessoa Juridica
@history 13/04/2026 ,Plinio Ribeiro ,Chamado 134 - Ajustes no Codigo Inclusao de Fornecedores
@version 12.1.2410
/*/
User Function FSJbPrc2( cMsRet   as character )

    Local aAreas            as Array
    Local aDados            as Array
    Local cTipo             as Character
    Local cCGC              as Character
    Local aErro             as Array
    Local cErro             as Character
    Local nX                as Numeric
    Local cCodFor           as Character
    Local cCodLoj           as Character
    Local cNomFant          as Character
    Local cDDD              as Character
    Local cTel              as Character
    Local cCodMun           as Character
    Local cContrib          as Character
    Local cNaturez          as Character
    Local cConta            as Character
    Local cPais             as Character
    Local cCodPais          as Character
    Local nOpc              as numeric

    Private lMsErroAuto     := .F.
    Private lAutoErrNoFile  := .T.

    Default cMsRet          := ""

    aAreas                  := {SA2->(FwGetArea()),CC2->(FwGetArea()),FwGetArea()}
    aErro                   := {}
    cErro                   := ""
    cTipo                   := ""
    cCGC                    := ""
    cNomFant                := AllTrim(ZZX->ZZX_NOM1)
    cNomFant                := SubStr(cNomFant, 1, At(" ", cNomFant) - 1) // Nome fantasia será o primeiro nome da Razão Social.
    cDDD                    := SubStr(ZZX->ZZX_TEL1, 1, 2) // Dois primeiros caracteres serão o DDD.
    cTel                    := SubStr(ZZX->ZZX_TEL1, 4) // Do quarto caractere adiante será o número do telefone.
    cCodMun                 := ""
    cContrib                := "2"
    cNaturez                := SuperGetMV("ZZ_NATFORN",, "")
    cConta                  := SuperGetMV("ZZ_CONFORN",, "")

    If PadR(ZZX->ZZX_EST, 2) # "EX"
        cPais    := "105" // Brasil.
        cCodPais := "01058" // Brasil.
    Else
        cPais    := "999" // Diversos.
        cCodPais := ""
    EndIf

    If !Empty(ZZX->ZZX_CNPJ) .And. Len(AllTrim(ZZX->ZZX_CNPJ)) == 14
        cTipo := "J"
        cCGC  := AllTrim(ZZX->ZZX_CNPJ)
    ElseIf !Empty(ZZX->ZZX_CNPJ) .And. Len(AllTrim(ZZX->ZZX_CNPJ)) # 14
        cTipo := "F"
        cCGC  := AllTrim(ZZX->ZZX_CNPJ)
    EndIf

    cCGC := PadR(Caractere(cCGC),GetSX3Cache("A2_CGC","X3_TAMANHO"))

    CC2->(DBSetOrder(4)) // Indice 4 - CC2_FILIAL+CC2_EST+CC2_MUN
    If CC2->(DBSeek(FWxFilial("CC2")+PadR(ZZX->ZZX_EST, 2)+ZZX->ZZX_CIDADE))
        cCodMun := CC2->CC2_CODMUN
    EndIf

    cContrib := ContribICMS(Caractere(ZZX->ZZX_INSCRE), cTipo)

    aDados := {}

    SA2->(DbSetOrder(3)) //A2_FILIAL+A2_CGC
    If SA2->(DbSeek(FWxFilial("SA2")+cCGC))
        nOpc := 4
        cCodFor := SA2->A2_COD
        cCodLoj := SA2->A2_LOJA
    Else
        nOpc := 3
        If cTipo == "J" .And. SA2->(DbSeek(FWxFilial("SA2")+Left(cCGC,8)))
            cCodFor := SA2->A2_COD
            SA2->(DbSetOrder(1)) //A2_FILIAL+A2_COD+A2_LOJA
            SA2->(DbSeek(FWxFilial("SA2")+cCodFor))
            While SA2->(!Eof()) .And. SA2->(A2_FILIAL+A2_COD) == FWxFilial("SA2")+cCodFor
                cCodLoj := SA2->A2_LOJA
                SA2->(DbSkip())
            End
            cCodLoj := Soma1(cCodLoj)
        Else
            cCodFor := U_F0113410("SA2")
            cCodLoj := "01"
        EndIf
    EndIf

    aAdd(aDados ,{"A2_COD"      ,cCodFor                                                    ,Nil})
    aAdd(aDados ,{"A2_LOJA"     ,cCodLoj                                                    ,Nil})
    aAdd(aDados ,{"A2_TIPO"     ,cTipo                                                      ,Nil})
    aAdd(aDados ,{"A2_CGC"      ,cCGC                                                       ,Nil})
    aAdd(aDados ,{"A2_NOME"	    ,AllTrim(ZZX->ZZX_NOM1)                                     ,Nil})
    aAdd(aDados ,{"A2_NREDUZ"   ,cNomFant                                                   ,Nil})
    aAdd(aDados ,{"A2_DDD"	    ,cDDD                                                       ,Nil})
    aAdd(aDados ,{"A2_TEL"	    ,cTel                                                       ,Nil})
    aAdd(aDados ,{"A2_END"	    ,AllTrim(ZZX->ZZX_END) + ", " + AllTrim(ZZX->ZZX_NUMERO)    ,Nil})
    aAdd(aDados ,{"A2_BAIRRO"   ,AllTrim(ZZX->ZZX_BAIRRO)                                   ,Nil})
    aAdd(aDados ,{"A2_EST"	    ,AllTrim(ZZX->ZZX_EST)                                      ,Nil})
    aAdd(aDados ,{"A2_COD_MUN"  ,cCodMun                                                    ,Nil})
    aAdd(aDados ,{"A2_MUN"	    ,AllTrim(ZZX->ZZX_CIDADE)                                   ,Nil})
    aAdd(aDados ,{"A2_CEP"	    ,Caractere(ZZX->ZZX_CEP)                                    ,Nil})
    aAdd(aDados ,{"A2_EMAIL"    ,AllTrim(ZZX->ZZX_EMAIL)                                    ,Nil})
    aAdd(aDados ,{"A2_INSCR"    ,AllTrim(Caractere(ZZX->ZZX_INSCRE))                        ,Nil})
    aAdd(aDados ,{"A2_NATUREZ"  ,AllTrim(cNaturez)                                          ,Nil})
    aAdd(aDados ,{"A2_CONTA"    ,AllTrim(cConta)                                            ,Nil})
    aAdd(aDados ,{"A2_PAIS"	    ,cPais                                                      ,Nil})
    aAdd(aDados ,{"A2_CODPAIS"  ,cCodPais                                                   ,Nil})
    aAdd(aDados ,{"A2_CONTRIB"  ,cContrib                                                   ,Nil})
    aAdd(aDados ,{"A2_INSCRM"   ,AllTrim(Caractere(ZZX->ZZX_INSCRM))                        ,Nil})
    aAdd(aDados ,{"A2_XINTEG"   ,"S"                                                        ,Nil})

    aDados  := FWVetByDic(aDados,"SA2")

    MSExecAuto( {|v, x| MATA020(v, x)}  ,aDados ,nOpc)

    If lMsErroAuto
        aErro := GetAutoGRLog()
        cErro := ""

        For nX := 1 To Len(aErro)
            cErro += aErro[nX] + CRLF
        Next nX

        RecLock("ZZX", .F.)
            ZZX->ZZX_STATUS := "E" // Importado com erro.
            ZZX->ZZX_MOTIMP := cErro
        ZZX->(MSUnlock())

        cCodSA2 := ""
        cMsRet  += iif(nOpc == 3," - [INCLUSAO]"," - [ALTERACAO]")    + cErro

    Else

        RecLock("ZZX", .F.)
            ZZX->ZZX_STATUS := "I" // Importado com sucesso.
            ZZX->ZZX_A2COD  := SA2->A2_COD
            ZZX->ZZX_A2LOJ  := SA2->A2_LOJA
        ZZX->(MSUnlock())

        cCodSA2 := SA2->A2_COD + SA2->A2_LOJA
        cMsRet	+= "Fornecedor recebido e processado com sucesso - " + iif(nOpc == 3,"[INCLUSAO]","[ALTERACAO]")

    EndIf

    aEval(aAreas, {|x| FwRestArea(x)})

Return(cCodSA2)
/*/{Protheus.doc} Caractere
Retira caracteres especiais de uma string.
@type staticfunction
@author TOTVS
@since 25/03/2024
@version 12.1.2410
@return character, string tratada
/*/
Static Function Caractere(cTexto)
    Local aRetirar  as Array
    Local nC        as Numeric

    aRetirar := {"-", ".", "/"}
    nC       := 0

    For nC := 1 To Len(aRetirar)
        cTexto := StrTran(cTexto, aRetirar[nC], "")
    Next nC

Return cTexto

/*/{Protheus.doc} Codigo
Busca o código disponível para o cadastro do fornecedor.
@type staticfunction
@author TOTVS
@since 25/03/2024
@version 12.1.2410
@return character, código disponivel
/*/
Static Function Codigo()
    Local cQuery    as Character
    Local oQry      as Object
    Local nParam    as Numeric
    Local cAliasQry as Character
    Local cRet      as Character

    cAliasQry       := GetNextAlias()
    nParam          := 1
    cRet            := ""

    cQuery          := "SELECT MAX(A2_COD) CODIGO "
    cQuery          += "FROM " + RetSQLName("SA2") + " SA2 "
    cQuery          += "WHERE SA2.A2_FILIAL = ? "
    cQuery          += "AND SA2.D_E_L_E_T_ = ' ' "

    cQuery          := ChangeQuery(cQuery)
    oQry            := FWPreparedStatement():New(cQuery)

    oQry:SetString(nParam++, FWxFilial("SA2"))

    cAliasQry       := MPSYSOpenQuery(oQry:GetFixQuery(), cAliasQry)

    If (cAliasQry)->(!EOF())
        cRet := Soma1((cAliasQry)->CODIGO)
    Else
        cRet := StrZero(1, TamSX3("A2_COD")[1])
    EndIf

    (cAliasQry)->(DBCloseArea())

    FwFreeObj(oQry)

Return cRet
/*/{Protheus.doc} ContribICMS
Define o contribuinte ICMS a partir da inscricao estadual e do tipo de pessoa.
Pessoa fisica permanece nao contribuinte. IE preenchida e diferente de isento indica contribuinte.

@type staticfunction
@author Pedro Oliveira
@since 14/10/2026
@version 12.1.2410
@param cInscr, character, Inscricao estadual
@param cTipoPes, character, Tipo de pessoa (F = fisica)
@return character, 1 = Sim ou 2 = Nao
/*/
Static Function ContribICMS(cInscr, cTipoPes)
    Local cContrib  as Character
    Local cIE       as Character

    cContrib    := "2"
    cIE         := Upper(AllTrim(cInscr))

    If !(cTipoPes == "F") .And. !Empty(cIE) .And. !("ISENT" $ cIE)
        cContrib := "1"
    EndIf

Return cContrib
